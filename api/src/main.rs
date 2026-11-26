

use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    routing::{get, post},
    Json, Router,
};
use chrono::{Duration, Utc};
use sbsdesk_api::*;
use serde::{Deserialize, Serialize};
use std::{env, sync::Arc};
use tokio::sync::RwLock;
use tower_http::{cors::CorsLayer, trace::TraceLayer};
use uuid::Uuid;
type AppState = Arc<RwLock<Store>>;
// Header identity exists only for local integration tests. Production must place an
// OIDC/TOTP authentication middleware ahead of these routes and populate Principal.
fn principal(h: &HeaderMap) -> Result<Principal, StatusCode> {
    if env::var("SBS_DEMO_AUTH").ok().as_deref() != Some("true") {
        return Err(StatusCode::UNAUTHORIZED);
    }
    let role = match h.get("x-sbs-role").and_then(|v| v.to_str().ok()) {
        Some("admin") => Role::Admin,
        Some("supervisor") => Role::Supervisor,
        Some("technician") => Role::Technician,
        Some("auditor") => Role::Auditor,
        _ => return Err(StatusCode::UNAUTHORIZED),
    };
    let id = h
        .get("x-sbs-user")
        .and_then(|v| v.to_str().ok())
        .and_then(|v| Uuid::parse_str(v).ok())
        .ok_or(StatusCode::UNAUTHORIZED)?;
    let mfa = h.get("x-sbs-mfa").and_then(|v| v.to_str().ok()) == Some("verified");
    Ok(Principal {
        user_id: id,
        role,
        mfa_verified: mfa,
    })
}
#[derive(Deserialize)]
struct Enroll {
    relay_required: bool,
}
async fn enroll(
    State(s): State<AppState>,
    headers: HeaderMap,
    Json(b): Json<Enroll>,
) -> Result<Json<Device>, StatusCode> {
    let p = principal(&headers)?;
    if !matches!(p.role, Role::Admin | Role::Supervisor) {
        return Err(StatusCode::FORBIDDEN);
    }
    let d = Device {
        id: Uuid::new_v4(),
        rustdesk_id: None,
        status: DeviceStatus::Pending,
        relay_required: b.relay_required,
        password_hash: None,
        heartbeat_at: None,
    };
    let mut x = s.write().await;
    x.audit(Some(p.user_id), "device.enrolled", d.id.to_string());
    x.devices.insert(d.id, d.clone());
    Ok(Json(d))
}
async fn approve(
    Path(id): Path<Uuid>,
    State(s): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Device>, StatusCode> {
    let p = principal(&headers)?;
    if !matches!(p.role, Role::Admin | Role::Supervisor) {
        return Err(StatusCode::FORBIDDEN);
    }
    let mut x = s.write().await;
    let d = x.devices.get_mut(&id).ok_or(StatusCode::NOT_FOUND)?;
    d.status = DeviceStatus::Approved;
    d.rustdesk_id = Some(format!("SBS-{}", &id.simple().to_string()[..10]));
    let r = d.clone();
    x.audit(Some(p.user_id), "device.approved", id.to_string());
    Ok(Json(r))
}
#[derive(Deserialize)]
struct TicketRequest {
    device_id: Uuid,
    session_id: Uuid,
    unattended_password: Option<String>,
}
#[derive(Serialize)]
struct TicketResponse {
    ticket: String,
    expires_at: String,
}
async fn ticket(
    State(s): State<AppState>,
    headers: HeaderMap,
    Json(b): Json<TicketRequest>,
) -> Result<Json<TicketResponse>, (StatusCode, String)> {
    let p = principal(&headers).map_err(|x| (x, "identidade inválida".into()))?;
    let mut x = s.write().await;
    let d = x
        .devices
        .get(&b.device_id)
        .ok_or((StatusCode::NOT_FOUND, "dispositivo não encontrado".into()))?
        .clone();
    if let Some(pass) = b.unattended_password {
        if d.password_hash
            .as_deref()
            .map(|h| verify_device_password(&pass, h))
            .unwrap_or(false)
            == false
        {
            return Err((StatusCode::FORBIDDEN, "senha não confere".into()));
        }
    }
    let secret =
        env::var("SBS_TICKET_SECRET").unwrap_or_else(|_| "development-secret-change-me".into());
    let t = issue_ticket(&p, &d, b.session_id, secret.as_bytes())
        .map_err(|e| (StatusCode::FORBIDDEN, e.to_string()))?;
    x.sessions
        .insert(b.session_id, Utc::now() + Duration::minutes(2));
    x.audit(Some(p.user_id), "ticket.issued", b.session_id.to_string());
    Ok(Json(TicketResponse {
        ticket: t,
        expires_at: (Utc::now() + Duration::minutes(2)).to_rfc3339(),
    }))
}
async fn heartbeat(
    Path(id): Path<Uuid>,
    State(s): State<AppState>,
    headers: HeaderMap,
) -> Result<StatusCode, StatusCode> {
    let p = principal(&headers)?;
    let mut x = s.write().await;
    if !x.sessions.contains_key(&id) {
        return Err(StatusCode::GONE);
    }
    x.sessions.insert(id, Utc::now() + Duration::minutes(2));
    x.audit(Some(p.user_id), "session.heartbeat", id.to_string());
    Ok(StatusCode::NO_CONTENT)
}
async fn block(
    Path(id): Path<Uuid>,
    State(s): State<AppState>,
    headers: HeaderMap,
) -> Result<StatusCode, StatusCode> {
    let p = principal(&headers)?;
    if !matches!(p.role, Role::Admin | Role::Supervisor) {
        return Err(StatusCode::FORBIDDEN);
    }
    let mut x = s.write().await;
    let d = x.devices.get_mut(&id).ok_or(StatusCode::NOT_FOUND)?;
    d.status = DeviceStatus::Blocked;
    x.sessions.clear();
    x.audit(Some(p.user_id), "device.blocked", id.to_string());
    Ok(StatusCode::NO_CONTENT)
}
async fn audits(
    State(s): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<Vec<AuditEvent>>, StatusCode> {
    let p = principal(&headers)?;
    if !matches!(p.role, Role::Admin | Role::Auditor) {
        return Err(StatusCode::FORBIDDEN);
    }
    Ok(Json(s.read().await.audits.clone()))
}
#[tokio::main]
async fn main() {
    let state = Arc::new(RwLock::new(Store::default()));
    let app = Router::new()
        .route("/health", get(|| async { "ok" }))
        .route("/v1/devices/enroll", post(enroll))
        .route("/v1/devices/:id/approve", post(approve))
        .route("/v1/devices/:id/block", post(block))
        .route("/v1/tickets", post(ticket))
        .route("/v1/sessions/:id/heartbeat", post(heartbeat))
        .route("/v1/audit", get(audits))
        .with_state(state)
        .layer(CorsLayer::permissive())
        .layer(TraceLayer::new_for_http());
    let l = tokio::net::TcpListener::bind("0.0.0.0:8080").await.unwrap();
    axum::serve(l, app).await.unwrap()
}
