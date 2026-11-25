-- 000011_core_admin.up.sql
-- Admin credentials (with role='admin' trigger), template drafts, template proposals, and parse stats (018 T006).

CREATE TABLE IF NOT EXISTS core.admin_credentials (
    user_id uuid PRIMARY KEY REFERENCES core.users(id) ON DELETE CASCADE,
    email text NOT NULL,
    password_hash text NOT NULL,
    must_change_password boolean NOT NULL DEFAULT false,
    totp_seed_enc bytea NOT NULL,
    totp_last_step bigint NOT NULL DEFAULT 0,
    permissions text[] NOT NULL DEFAULT '{}',
    failed_count int NOT NULL DEFAULT 0,
    locked_until timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS admin_credentials_email_lower_idx
    ON core.admin_credentials (LOWER(email));

CREATE OR REPLACE FUNCTION core.check_admin_user_role()
RETURNS trigger AS $$
DECLARE
    u_role text;
BEGIN
    SELECT role INTO u_role FROM core.users WHERE id = NEW.user_id AND deleted_at IS NULL;
    IF NOT FOUND OR u_role <> 'admin' THEN
        RAISE EXCEPTION 'admin_credentials requires core.users.role = admin for user %', NEW.user_id
            USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_check_admin_user_role ON core.admin_credentials;
CREATE TRIGGER trg_check_admin_user_role
    BEFORE INSERT OR UPDATE ON core.admin_credentials
    FOR EACH ROW
    EXECUTE FUNCTION core.check_admin_user_role();

CREATE TABLE IF NOT EXISTS core.template_drafts (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    bank_id text NOT NULL,
    base_template_id text,
    proposal_id uuid,
    yaml text NOT NULL,
    version int NOT NULL DEFAULT 1,
    last_test jsonb,
    created_by uuid REFERENCES core.users(id) ON DELETE SET NULL,
    updated_by uuid REFERENCES core.users(id) ON DELETE SET NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    published_in int REFERENCES core.template_bundles(version)
);

CREATE TABLE IF NOT EXISTS core.template_proposals (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    cluster_id text NOT NULL,
    bank_id text NOT NULL,
    base_template_id text,
    current_pattern text,
    proposed_pattern text NOT NULL,
    proposed_yaml text NOT NULL,
    cluster_devices int NOT NULL DEFAULT 0,
    provenance jsonb NOT NULL,
    status text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'drafted', 'rejected')),
    reject_reason text,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS core.template_parse_stats (
    day date NOT NULL,
    bundle_version int NOT NULL,
    template_id text NOT NULL,
    contributor_hmac bytea NOT NULL,
    matched int NOT NULL DEFAULT 0,
    fallback int NOT NULL DEFAULT 0,
    PRIMARY KEY (day, template_id, contributor_hmac)
);

CREATE INDEX IF NOT EXISTS template_parse_stats_day_idx ON core.template_parse_stats (day);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        GRANT SELECT, INSERT, UPDATE, DELETE ON
            core.admin_credentials,
            core.template_drafts,
            core.template_proposals,
            core.template_parse_stats
        TO sf_core_app;
    END IF;
END $$;
