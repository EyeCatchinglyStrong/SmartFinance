#!/usr/bin/env bash
# Encrypted per-schema PostgreSQL backup for SmartFinance (019 T022, FR-050, ADR-0008).
#
# - Dumps `core` with `--exclude-table=core.user_keys` so crypto-shredded users remain
#   unrecoverable even from retained backups (ADR-0008 key-outside-backup invariant).
# - Dumps `ai` separately (INV-5 schema isolation).
# - Encrypts archives with `age` and prunes backups older than RETENTION_DAYS (default 7).
# - Writes an atomic Prometheus node-exporter textfile metric on success.
#
# Usage:
#   backup-postgres.sh [--install-cron]
# Env:
#   PG_DUMP_URL / DATABASE_URL  PostgreSQL connection URI (required unless --install-cron)
#   BACKUP_DIR                  Output directory (default: /var/backups/smartfinance/postgres)
#   AGE_RECIPIENT               age public key (required unless AGE_RECIPIENTS_FILE is set)
#   AGE_RECIPIENTS_FILE         Optional path to age recipients file
#   RETENTION_DAYS              Retention window in days (default: 7)
#   TEXTFILE_DIR                node_exporter textfile collector dir (optional)
set -euo pipefail

die() { echo "[backup-postgres] ERROR: $*" >&2; exit 1; }
log() { echo "[backup-postgres] $*"; }

if [ "${1:-}" = "--install-cron" ]; then
  script_path="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
  keys_script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/backup-keys.sh"
  cron_file="${CRON_FILE:-/etc/cron.d/smartfinance-backups}"
  cat >"$cron_file" <<EOS
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
CRON_TZ=Asia/Tehran
30 2 * * * root ${script_path} >> /var/log/smartfinance-backup.log 2>&1
35 2 * * * root ${keys_script} >> /var/log/smartfinance-backup.log 2>&1
EOS
  chmod 644 "$cron_file"
  log "installed crontab at $cron_file (02:30/02:35 Asia/Tehran)"
  exit 0
fi

DB_URL="${PG_DUMP_URL:-${DATABASE_URL:-}}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/smartfinance/postgres}"
AGE_RECIPIENT="${AGE_RECIPIENT:-}"
AGE_RECIPIENTS_FILE="${AGE_RECIPIENTS_FILE:-}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
TEXTFILE_DIR="${TEXTFILE_DIR:-}"

[ -n "$DB_URL" ] || die "PG_DUMP_URL or DATABASE_URL is required"
[ -n "$AGE_RECIPIENT" ] || [ -n "$AGE_RECIPIENTS_FILE" ] || die "AGE_RECIPIENT or AGE_RECIPIENTS_FILE is required"
[[ "$RETENTION_DAYS" =~ ^[0-9]+$ ]] || die "RETENTION_DAYS must be a non-negative integer"

for bin in pg_dump age; do
  command -v "$bin" >/dev/null 2>&1 || die "missing required tool: $bin"
done

age_args=()
if [ -n "$AGE_RECIPIENTS_FILE" ]; then
  [ -f "$AGE_RECIPIENTS_FILE" ] || die "AGE_RECIPIENTS_FILE not found: $AGE_RECIPIENTS_FILE"
  age_args=(-R "$AGE_RECIPIENTS_FILE")
else
  age_args=(-r "$AGE_RECIPIENT")
fi

umask 077
mkdir -p "$BACKUP_DIR"

ts="$(date -u +%Y%m%dT%H%M%SZ)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

dump_schema() {
  local schema=$1
  shift
  local raw="${tmp_dir}/${schema}-${ts}.dump"
  local enc="${BACKUP_DIR}/${schema}-${ts}.dump.age"
  log "dumping schema=${schema}"
  pg_dump --format=custom --no-owner --no-privileges --schema="$schema" "$@" --file="$raw" "$DB_URL"
  age "${age_args[@]}" -o "${enc}.tmp" "$raw"
  chmod 600 "${enc}.tmp"
  mv "${enc}.tmp" "$enc"
  rm -f "$raw"
  log "wrote $(basename "$enc")"
}

# ADR-0008: core.user_keys is excluded from the 7-day data backup so deleted users stay shredded.
dump_schema core --exclude-table=core.user_keys
dump_schema ai

# Prune backups older than RETENTION_DAYS.
find "$BACKUP_DIR" -maxdepth 1 -type f -name '*.dump.age' -mtime "+${RETENTION_DAYS}" -delete

if [ -n "$TEXTFILE_DIR" ]; then
  mkdir -p "$TEXTFILE_DIR"
  now_s="$(date +%s)"
  prom_tmp="${TEXTFILE_DIR}/smartfinance_backup_postgres.prom.tmp.$$"
  cat >"$prom_tmp" <<EOS
# HELP smartfinance_backup_last_success_timestamp_seconds Unix timestamp of last successful backup.
# TYPE smartfinance_backup_last_success_timestamp_seconds gauge
smartfinance_backup_last_success_timestamp_seconds{kind="postgres"} ${now_s}
EOS
  mv "$prom_tmp" "${TEXTFILE_DIR}/smartfinance_backup_postgres.prom"
fi

log "backup complete (ts=${ts}, retention=${RETENTION_DAYS}d)"
