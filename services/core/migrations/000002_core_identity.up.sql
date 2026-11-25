-- 000002_core_identity.up.sql
-- Core schema: users and devices
-- References: data-model.md §3, FR-030, FR-031

CREATE TABLE IF NOT EXISTS core.users (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    phone_hmac bytea NOT NULL,
    phone_enc bytea,
    role text NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    dek_wrapped bytea NOT NULL,
    kek_id text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    deleted_at timestamptz
);

CREATE UNIQUE INDEX IF NOT EXISTS users_phone_hmac_unique_active
ON core.users (phone_hmac)
WHERE deleted_at IS NULL;

CREATE TABLE IF NOT EXISTS core.devices (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid REFERENCES core.users(id) ON DELETE SET NULL,
    public_key bytea NOT NULL UNIQUE,
    platform text CHECK (platform IN ('android')),
    app_version text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    last_seen_at timestamptz,
    revoked_at timestamptz
);
