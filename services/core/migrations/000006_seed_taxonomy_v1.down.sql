-- SmartFinance core database migration rollback
-- 000006_seed_taxonomy_v1.down.sql
-- Generated from catalog/taxonomy/v1.yaml. DO NOT EDIT DIRECTLY.

DELETE FROM core.taxonomy_categories WHERE taxonomy_version = 1;
DELETE FROM core.taxonomy_versions WHERE version = 1;
