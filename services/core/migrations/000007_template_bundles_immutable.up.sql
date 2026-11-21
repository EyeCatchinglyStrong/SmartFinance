-- 000007_template_bundles_immutable.up.sql
-- Revoke UPDATE and DELETE on core.template_bundles from sf_core_app (defense-in-depth alongside trigger).
-- References: docs/reviews/sprint1-comprehensive-review.md (H-2), 003/T036

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        REVOKE UPDATE, DELETE ON core.template_bundles FROM sf_core_app;
    END IF;
END $$;
