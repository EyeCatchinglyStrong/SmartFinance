#!/usr/bin/env bash
# Reset SmartFinance demo PostgreSQL and Redis state cleanly before rehearsal or stage demo.
# Works identically on a developer laptop and on the deployed demo server via `docker compose exec`.
#
# Usage:
#   scripts/demo/reset-demo.sh [--env-file PATH] [--compose-file PATH] [--keep-ai] [--dry-run]
#
# Preserves seeded AI knowledge (ai.dictionary_entries, ai.merchant_embeddings) and catalog/admin
# config, while clearing runtime demo state (core user/event/audit tables + ai votes/classification
# log) and flushing Redis so the reset finishes in well under 5 seconds (acceptance gate 9).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE_FILE="${COMPOSE_FILE:-${ROOT_DIR}/deploy/compose/compose.yaml}"
VERSIONS_FILE="${VERSIONS_FILE:-${ROOT_DIR}/deploy/compose/versions.env}"
ENV_FILE="${ENV_FILE:-${ROOT_DIR}/deploy/compose/.env}"
FIXTURE="${ROOT_DIR}/testdata/demo-persona-arash.json"
KEEP_AI=0
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --env-file)
      [ $# -ge 2 ] || { echo "ERROR: --env-file requires a path" >&2; exit 2; }
      ENV_FILE="$2"
      shift 2
      ;;
    --compose-file)
      [ $# -ge 2 ] || { echo "ERROR: --compose-file requires a path" >&2; exit 2; }
      COMPOSE_FILE="$2"
      shift 2
      ;;
    --keep-ai)
      KEEP_AI=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      sed -n '2,10p' "$0"
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [ ! -f "$FIXTURE" ]; then
  echo "ERROR: fixture not found: $FIXTURE" >&2
  exit 1
fi

# Read a single KEY=VALUE from an env file without sourcing arbitrary shell code or echoing secrets.
read_env_key() {
  local file=$1 key=$2 line val
  [ -f "$file" ] || return 1
  line=$(grep -E "^${key}=" "$file" | tail -n 1 || true)
  [ -n "$line" ] || return 1
  val="${line#*=}"
  val="${val%\"}"
  val="${val#\"}"
  val="${val%\'}"
  val="${val#\'}"
  printf '%s' "$val"
}

SQL_RESET=$(cat <<'SQL'
DO $$
DECLARE
  tbl text;
  core_tables text[] := ARRAY[
    'core.audit_log',
    'core.outbox_events',
    'core.processed_events',
    'core.devices',
    'core.user_keys'
  ];
BEGIN
  FOREACH tbl IN ARRAY core_tables LOOP
    IF to_regclass(tbl) IS NOT NULL THEN
      EXECUTE format('TRUNCATE TABLE %s RESTART IDENTITY CASCADE', tbl);
    END IF;
  END LOOP;
  IF to_regclass('core.users') IS NOT NULL THEN
    IF to_regclass('core.template_bundles') IS NOT NULL THEN
      DELETE FROM core.users
      WHERE id NOT IN (SELECT published_by FROM core.template_bundles WHERE published_by IS NOT NULL);
    ELSE
      DELETE FROM core.users;
    END IF;
  END IF;
END
$$;
SQL
)

if [ "$KEEP_AI" -eq 0 ]; then
  SQL_RESET="${SQL_RESET}
$(cat <<'SQL'
DO $$
DECLARE
  tbl text;
  ai_tables text[] := ARRAY[
    'ai.votes',
    'ai.conflicts',
    'ai.promotion_log',
    'ai.processed_events',
    'ai.classification_log'
  ];
BEGIN
  FOREACH tbl IN ARRAY ai_tables LOOP
    IF to_regclass(tbl) IS NOT NULL THEN
      EXECUTE format('TRUNCATE TABLE %s RESTART IDENTITY CASCADE', tbl);
    END IF;
  END LOOP;
END
$$;
SQL
)"
fi

START_S=$SECONDS

if [ -n "${CORE_MIGRATE_DATABASE_URL:-}" ]; then
  echo "==> Resetting demo PostgreSQL state via CORE_MIGRATE_DATABASE_URL..."
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] psql <CORE_MIGRATE_DATABASE_URL> -v ON_ERROR_STOP=1"
  else
    printf '%s\n' "$SQL_RESET" | psql "$CORE_MIGRATE_DATABASE_URL" -v ON_ERROR_STOP=1
  fi
  if command -v redis-cli >/dev/null 2>&1 && [ -n "${REDIS_URL:-}" ]; then
    echo "==> Flushing demo Redis cache..."
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "[dry-run] redis-cli -u <REDIS_URL> FLUSHDB"
    else
      redis-cli -u "$REDIS_URL" FLUSHDB >/dev/null
    fi
  fi
else
  if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: compose env file not found: $ENV_FILE (run 'make dev-secrets' or pass --env-file)" >&2
    exit 1
  fi
  if [ ! -f "$COMPOSE_FILE" ]; then
    echo "ERROR: compose file not found: $COMPOSE_FILE" >&2
    exit 1
  fi

  compose_args=(-f "$COMPOSE_FILE")
  if [ -f "$VERSIONS_FILE" ]; then
    compose_args+=(--env-file "$VERSIONS_FILE")
  fi
  compose_args+=(--env-file "$ENV_FILE")

  PG_DB="$(read_env_key "$ENV_FILE" POSTGRES_DB || printf 'smartfinance')"
  PG_USER="$(read_env_key "$ENV_FILE" POSTGRES_USER || printf 'postgres')"

  echo "==> Resetting demo PostgreSQL state via docker compose exec postgres..."
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] docker compose ${compose_args[*]} exec -T postgres psql -U $PG_USER -d $PG_DB -v ON_ERROR_STOP=1"
  else
    printf '%s\n' "$SQL_RESET" | docker compose "${compose_args[@]}" exec -T postgres \
      psql -U "$PG_USER" -d "$PG_DB" -v ON_ERROR_STOP=1
  fi

  echo "==> Flushing demo Redis cache via docker compose exec redis..."
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] docker compose ${compose_args[*]} exec -T redis redis-cli FLUSHDB"
  else
    docker compose "${compose_args[@]}" exec -T redis redis-cli FLUSHDB >/dev/null
  fi
fi

ELAPSED=$((SECONDS - START_S))
echo "==> Demo state reset complete in ${ELAPSED}s. Fixture ready: $FIXTURE"
