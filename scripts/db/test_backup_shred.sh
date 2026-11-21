#!/usr/bin/env bash
# Verifies ADR-0008 key-outside-backup rule (017 T011, SC-003):
# 1. Seed a synthetic user with envelope-encrypted phone_enc + core.user_keys row
# 2. pg_dump --exclude-table=core.user_keys
# 3. Shred the user's key (delete from core.user_keys)
# 4. Restore dump into a fresh database
# 5. Assert 0 wrapped DEK rows exist for that user (0 decryptable *_enc fields)
set -euo pipefail

DB_URL="${CORE_MIGRATE_DATABASE_URL:-postgres://postgres:postgres@127.0.0.1:5432/smartfinance?sslmode=disable}"
BASE_URL="${DB_URL%/*}"
VERIFY_DB="smartfinance_shred_verify"
VERIFY_URL="${BASE_URL}/${VERIFY_DB}?sslmode=disable"
DUMP_FILE="$(mktemp /tmp/backup_shred_test_XXXXXX.sql)"
TEST_UID="0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a99"

cleanup() {
  rm -f "$DUMP_FILE"
  psql "$DB_URL" -v ON_ERROR_STOP=0 -c "DELETE FROM core.users WHERE id = '${TEST_UID}';" >/dev/null 2>&1 || true
  psql "$DB_URL" -v ON_ERROR_STOP=0 -c "DROP DATABASE IF EXISTS ${VERIFY_DB};" >/dev/null 2>&1 || true
}
trap cleanup EXIT

# 1. Seed synthetic user + wrapped DEK in core.user_keys
psql "$DB_URL" -v ON_ERROR_STOP=1 <<SQL
INSERT INTO core.users (id, phone_hmac, phone_enc, role)
VALUES ('${TEST_UID}', decode('deadbeef', 'hex'), decode('cafebabe', 'hex'), 'user')
ON CONFLICT (id) DO NOTHING;

INSERT INTO core.user_keys (user_id, dek_wrapped, kek_id)
VALUES ('${TEST_UID}', decode('01020304', 'hex'), 'kek-test-1')
ON CONFLICT (user_id) DO NOTHING;
SQL

# 2. Dump database excluding core.user_keys
pg_dump "$DB_URL" --exclude-table=core.user_keys --no-owner --no-acl -f "$DUMP_FILE"

# 3. Shred user's key & soft-delete user
psql "$DB_URL" -v ON_ERROR_STOP=1 <<SQL
DELETE FROM core.user_keys WHERE user_id = '${TEST_UID}';
UPDATE core.users SET deleted_at = now(), phone_hmac = NULL, phone_enc = NULL WHERE id = '${TEST_UID}';
SQL

# 4. Restore dump into a fresh database
psql "$DB_URL" -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS ${VERIFY_DB};"
psql "$DB_URL" -v ON_ERROR_STOP=1 -c "CREATE DATABASE ${VERIFY_DB};"
psql "$VERIFY_URL" -v ON_ERROR_STOP=1 -f "$DUMP_FILE" >/dev/null

# 5. Assert 0 wrapped DEKs exist in the restored DB (0 decryptable *_enc fields)
HAS_TABLE="$(psql "$VERIFY_URL" -tAc "SELECT to_regclass('core.user_keys') IS NOT NULL;")"
if [ "${HAS_TABLE}" = "t" ]; then
  KEY_COUNT="$(psql "$VERIFY_URL" -tAc "SELECT count(*) FROM core.user_keys WHERE user_id = '${TEST_UID}';")"
  if [ "${KEY_COUNT}" != "0" ]; then
    echo "FAIL: expected 0 user_keys rows in restored backup, got ${KEY_COUNT}" >&2
    exit 1
  fi
fi

echo "PASS: restored backup has 0 user_keys rows for shredded user ${TEST_UID} (0 decryptable *_enc fields)"
