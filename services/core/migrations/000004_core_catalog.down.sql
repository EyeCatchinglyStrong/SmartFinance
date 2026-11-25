-- 000004_core_catalog.down.sql
DROP TRIGGER IF EXISTS template_bundles_no_update ON core.template_bundles;
DROP FUNCTION IF EXISTS core.prevent_template_bundles_update();
DROP TABLE IF EXISTS core.template_bundles;
DROP TABLE IF EXISTS core.taxonomy_categories;
DROP TABLE IF EXISTS core.taxonomy_versions;
