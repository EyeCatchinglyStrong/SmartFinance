-- 000004_core_catalog.up.sql
-- Core schema: taxonomy versions, taxonomy categories, template bundles with immutability trigger
-- References: data-model.md §3, FR-010, FR-033

CREATE TABLE IF NOT EXISTS core.taxonomy_versions (
    version int PRIMARY KEY,
    published_at timestamptz NOT NULL,
    id_mapping jsonb NOT NULL DEFAULT '[]'::jsonb
);

CREATE TABLE IF NOT EXISTS core.taxonomy_categories (
    id text PRIMARY KEY,
    parent_id text REFERENCES core.taxonomy_categories(id),
    taxonomy_version int NOT NULL REFERENCES core.taxonomy_versions(version),
    label_fa text NOT NULL,
    label_en text NOT NULL,
    description_fa text,
    icon text NOT NULL,
    color_token text NOT NULL,
    kind text NOT NULL CHECK (kind IN ('expense', 'income', 'transfer', 'neutral', 'any')),
    sort_order int NOT NULL,
    is_active int NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS core.template_bundles (
    version int PRIMARY KEY,
    taxonomy_version int NOT NULL REFERENCES core.taxonomy_versions(version),
    bundle jsonb NOT NULL,
    signature bytea NOT NULL,
    key_id text NOT NULL,
    published_at timestamptz NOT NULL DEFAULT now(),
    published_by uuid REFERENCES core.users(id)
);

CREATE OR REPLACE FUNCTION core.prevent_template_bundles_update()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'template_bundles is append-only and cannot be updated';
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS template_bundles_no_update ON core.template_bundles;
CREATE TRIGGER template_bundles_no_update
BEFORE UPDATE ON core.template_bundles
FOR EACH ROW
EXECUTE FUNCTION core.prevent_template_bundles_update();
