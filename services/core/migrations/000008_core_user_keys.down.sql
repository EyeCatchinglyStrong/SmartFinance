-- 000008_core_user_keys.down.sql
ALTER TABLE core.users
    ADD COLUMN IF NOT EXISTS dek_wrapped bytea,
    ADD COLUMN IF NOT EXISTS kek_id text;

UPDATE core.users u
SET dek_wrapped = k.dek_wrapped,
    kek_id = k.kek_id
FROM core.user_keys k
WHERE k.user_id = u.id;

DROP TABLE IF EXISTS core.user_keys;
