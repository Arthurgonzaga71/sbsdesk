use argon2::{
    password_hash::{PasswordHash, PasswordHasher, PasswordVerifier, SaltString},
    Argon2,
};
use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine};
use chrono::{DateTime, Duration, Utc};
use hmac::{Hmac, Mac};
use rand::rngs::OsRng;
use serde::{Deserialize, Serialize};
use sha2::Sha256;
use std::collections::HashMap;
use uuid::Uuid;

pub type HmacSha256 = Hmac<Sha256>;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum Role {
    Admin,
    Supervisor,
    Technician,
    Auditor,
}
impl Role {
    pub fn can_connect(self) -> bool {
        matches!(self, Self::Admin | Self::Supervisor | Self::Technician)
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum DeviceStatus {
    Pending,
    Approved,
    Blocked,
    Revoked,
}
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Device {
    pub id: Uuid,
    pub rustdesk_id: Option<String>,
    pub status: DeviceStatus,
    pub relay_required: bool,
    pub password_hash: Option<String>,
    pub heartbeat_at: Option<DateTime<Utc>>,
}
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Principal {
    pub user_id: Uuid,
    pub role: Role,
    pub mfa_verified: bool,
}
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Ticket {
    pub id: Uuid,
    pub device_id: Uuid,
    pub technician_id: Uuid,
    pub session_id: Uuid,
    pub exp: DateTime<Utc>,
    pub relay_required: bool,
}

pub fn hash_device_password(password: &str) -> anyhow::Result<String> {
    let salt = SaltString::generate(&mut OsRng);
    Argon2::default()
        .hash_password(password.as_bytes(), &salt)
        .map(|value| value.to_string())
        .map_err(|error| anyhow::anyhow!("falha ao gerar hash Argon2id: {error}"))
}
pub fn verify_device_password(password: &str, hash: &str) -> bool {
    PasswordHash::new(hash)
        .ok()
        .and_then(|h| {
            Argon2::default()
                .verify_password(password.as_bytes(), &h)
                .ok()
        })
        .is_some()
}
pub fn authorize(principal: &Principal, device: &Device) -> anyhow::Result<()> {
    anyhow::ensure!(principal.mfa_verified, "MFA obrigatório");
    anyhow::ensure!(
        principal.role.can_connect(),
        "papel sem permissão de conexão"
    );
    anyhow::ensure!(
        device.status == DeviceStatus::Approved,
        "dispositivo não está aprovado"
    );
    Ok(())
}
pub fn issue_ticket(
    principal: &Principal,
    device: &Device,
    session_id: Uuid,
    secret: &[u8],
) -> anyhow::Result<String> {
    authorize(principal, device)?;
    let ticket = Ticket {
        id: Uuid::new_v4(),
        device_id: device.id,
        technician_id: principal.user_id,
        session_id,
        exp: Utc::now() + Duration::minutes(2),
        relay_required: device.relay_required,
    };
    let payload = serde_json::to_vec(&ticket)?;
    let mut mac = HmacSha256::new_from_slice(secret)?;
    mac.update(&payload);
    Ok(format!(
        "{}.{}",
        URL_SAFE_NO_PAD.encode(&payload),
        URL_SAFE_NO_PAD.encode(mac.finalize().into_bytes())
    ))
}
pub fn validate_ticket(raw: &str, secret: &[u8], device_id: Uuid) -> anyhow::Result<Ticket> {
    let (encoded, signature) = raw
        .split_once('.')
        .ok_or_else(|| anyhow::anyhow!("ticket malformado"))?;
    let payload = URL_SAFE_NO_PAD.decode(encoded)?;
    let supplied = URL_SAFE_NO_PAD.decode(signature)?;
    let mut mac = HmacSha256::new_from_slice(secret)?;
    mac.update(&payload);
    mac.verify_slice(&supplied)?;
    let ticket: Ticket = serde_json::from_slice(&payload)?;
    anyhow::ensure!(ticket.exp > Utc::now(), "ticket expirado");
    anyhow::ensure!(
        ticket.device_id == device_id,
        "ticket para outro dispositivo"
    );
    Ok(ticket)
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuditEvent {
    pub at: DateTime<Utc>,
    pub actor: Option<Uuid>,
    pub action: String,
    pub subject: String,
    pub metadata: serde_json::Value,
}
#[derive(Default)]
pub struct Store {
    pub devices: HashMap<Uuid, Device>,
    pub sessions: HashMap<Uuid, DateTime<Utc>>,
    pub audits: Vec<AuditEvent>,
}
impl Store {
    pub fn audit(&mut self, actor: Option<Uuid>, action: &str, subject: impl Into<String>) {
        self.audits.push(AuditEvent {
            at: Utc::now(),
            actor,
            action: action.into(),
            subject: subject.into(),
            metadata: serde_json::json!({}),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn device(status: DeviceStatus) -> Device {
        Device {
            id: Uuid::new_v4(),
            rustdesk_id: None,
            status,
            relay_required: false,
            password_hash: None,
            heartbeat_at: None,
        }
    }
    fn tech(mfa: bool) -> Principal {
        Principal {
            user_id: Uuid::new_v4(),
            role: Role::Technician,
            mfa_verified: mfa,
        }
    }
    #[test]
    fn pending_device_cannot_receive_ticket() {
        assert!(issue_ticket(
            &tech(true),
            &device(DeviceStatus::Pending),
            Uuid::new_v4(),
            b"a"
        )
        .is_err())
    }
    #[test]
    fn mfa_is_mandatory() {
        assert!(issue_ticket(
            &tech(false),
            &device(DeviceStatus::Approved),
            Uuid::new_v4(),
            b"a"
        )
        .is_err())
    }
    #[test]
    fn ticket_is_bound_to_device() {
        let d = device(DeviceStatus::Approved);
        let t = issue_ticket(&tech(true), &d, Uuid::new_v4(), b"secret").unwrap();
        assert!(validate_ticket(&t, b"secret", d.id).is_ok());
        assert!(validate_ticket(&t, b"secret", Uuid::new_v4()).is_err());
    }
    #[test]
    fn rotated_password_invalidates_old_password() {
        let first = hash_device_password("old").unwrap();
        let second = hash_device_password("new").unwrap();
        assert!(!verify_device_password("old", &second));
        assert!(verify_device_password("new", &second));
        assert!(verify_device_password("old", &first));
    }
}
