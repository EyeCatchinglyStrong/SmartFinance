#!/usr/bin/env bash
# Reset SmartFinance demo database and Redis state cleanly before rehearsal or stage demo.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DB_URL="${CORE_MIGRATE_DATABASE_URL:-postgres://postgres:postgres@127.0.0.1:5432/smartfinance?sslmode=disable}"
FIXTURE="${ROOT_DIR}/testdata/demo-persona-arash.json"

if [ ! -f "$FIXTURE" ]; then
  echo "ERROR: fixture not found: $FIXTURE" >&2
  exit 1
fi

echo "==> Resetting demo PostgreSQL state..."
psql "$DB_URL" -v ON_ERROR_STOP=1 <<'SQL'
TRUNCATE TABLE
  core.audit_log,
  core.outbox_events,
  core.processed_events,
  core.devices,
  core.user_keys,
  core.users
RESTART IDENTITY CASCADE;
SQL

if command -v redis-cli >/dev/null 2>&1 && [ -n "${REDIS_URL:-}" ]; then
  echo "==> Flushing demo Redis cache..."
  redis-cli -u "$REDIS_URL" FLUSHDB >/dev/null
fi

echo "==> Demo state reset complete. Fixture ready: $FIXTURE"
