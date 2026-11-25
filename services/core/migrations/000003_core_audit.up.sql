-- 000003_core_audit.up.sql
-- Core schema: audit log (append-only)
-- References: data-model.md §3, FR-032, INV-9, Rubric #58

CREATE TABLE IF NOT EXISTS core.audit_log (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    occurred_at timestamptz NOT NULL DEFAULT now(),
    actor_type text CHECK (actor_type IN ('user', 'admin', 'device', 'system')),
    actor_id uuid,
    action text NOT NULL,
    target_type text,
    target_id text,
    request_id text,
    meta jsonb NOT NULL DEFAULT '{}'::jsonb
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        REVOKE UPDATE, DELETE ON core.audit_log FROM sf_core_app;
    END IF;
END $$;
