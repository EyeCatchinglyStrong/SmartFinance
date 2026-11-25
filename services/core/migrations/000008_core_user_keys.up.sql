-- 000008_core_user_keys.up.sql
-- Move wrapped DEKs out of core.users into core.user_keys so pg_dump --exclude-table=core.user_keys
-- prevents deleted keys from living inside database backups (017 T005, ADR-0008 R2).

CREATE TABLE IF NOT EXISTS core.user_keys (
    user_id uuid PRIMARY KEY REFERENCES core.users(id) ON DELETE CASCADE,
    dek_wrapped bytea NOT NULL,
    kek_id text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO core.user_keys (user_id, dek_wrapped, kek_id, created_at, updated_at)
SELECT id, dek_wrapped, kek_id, created_at, updated_at
FROM core.users
WHERE dek_wrapped IS NOT NULL AND kek_id IS NOT NULL
ON CONFLICT (user_id) DO NOTHING;

ALTER TABLE core.users
    DROP COLUMN IF EXISTS dek_wrapped,
    DROP COLUMN IF EXISTS kek_id,
    ALTER COLUMN phone_hmac DROP NOT NULL;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        GRANT SELECT, INSERT, UPDATE, DELETE ON core.user_keys TO sf_core_app;
    END IF;
END $$;
