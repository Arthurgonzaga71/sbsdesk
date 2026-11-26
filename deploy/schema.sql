CREATE TYPE device_status AS ENUM ('pending','approved','blocked','revoked');
CREATE TYPE sbs_role AS ENUM ('admin','supervisor','technician','auditor');
CREATE TABLE users (
  id uuid PRIMARY KEY, email text UNIQUE NOT NULL, role sbs_role NOT NULL,
  totp_secret_encrypted bytea NOT NULL, mfa_verified_at timestamptz, disabled_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE devices (
  id uuid PRIMARY KEY, customer_id uuid NOT NULL, rustdesk_id text UNIQUE,
  status device_status NOT NULL DEFAULT 'pending', relay_required boolean NOT NULL DEFAULT false,
  unattended_password_hash text, approved_at timestamptz, blocked_at timestamptz,
  heartbeat_at timestamptz, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE sessions (
  id uuid PRIMARY KEY, device_id uuid NOT NULL REFERENCES devices(id), technician_id uuid NOT NULL REFERENCES users(id),
  state text NOT NULL CHECK (state IN ('requested','approved','refused','active','revoked','ended')),
  reason text NOT NULL, expires_at timestamptz NOT NULL, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE session_messages (
  id uuid PRIMARY KEY, session_id uuid NOT NULL REFERENCES sessions(id), sender_id uuid NOT NULL REFERENCES users(id),
  ciphertext bytea NOT NULL, nonce bytea NOT NULL, retention_accepted_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE audit_events (
  sequence bigserial PRIMARY KEY, occurred_at timestamptz NOT NULL DEFAULT now(), actor_id uuid,
  action text NOT NULL, subject_type text NOT NULL, subject_id text NOT NULL,
  prev_hash bytea, event_hash bytea NOT NULL, metadata jsonb NOT NULL DEFAULT '{}'::jsonb
);
REVOKE UPDATE, DELETE ON audit_events FROM PUBLIC;
CREATE INDEX sessions_expiry ON sessions(expires_at);
CREATE INDEX messages_retention ON session_messages(created_at);
