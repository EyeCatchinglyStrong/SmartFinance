-- 000011_core_admin.down.sql
DROP TABLE IF EXISTS core.template_parse_stats;
DROP TABLE IF EXISTS core.template_proposals;
DROP TABLE IF EXISTS core.template_drafts;
DROP TRIGGER IF EXISTS trg_check_admin_user_role ON core.admin_credentials;
DROP FUNCTION IF EXISTS core.check_admin_user_role();
DROP TABLE IF EXISTS core.admin_credentials;
