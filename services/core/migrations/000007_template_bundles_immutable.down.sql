-- 000007_template_bundles_immutable.down.sql
-- Re-grant UPDATE and DELETE on core.template_bundles to sf_core_app on rollback.

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        GRANT UPDATE, DELETE ON core.template_bundles TO sf_core_app;
    END IF;
END $$;
