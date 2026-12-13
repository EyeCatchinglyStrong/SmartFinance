#!/usr/bin/env bash
# Encrypted short-retention backup for core.user_keys (019 T022, ADR-0008).
#
# Retained for 1 day only (vs 7 days for data backups) to minimize the window in which
# a crypto-shredded user's DEK exists on disk while still supporting disaster recovery.
#
# Env:
#   PG_DUMP_URL / DATABASE_URL  PostgreSQL connection URI (required)
#   KEYS_BACKUP_DIR             Output directory (default: /var/backups/smartfinance/keys)
#   AGE_RECIPIENT               age public key (required unless AGE_RECIPIENTS_FILE is set)
#   AGE_RECIPIENTS_FILE         Optional path to age recipients file
#   RETENTION_DAYS              Retention window in days (default: 1)
#   TEXTFILE_DIR                node_exporter textfile collector dir (optional)
set -euo pipefail

die() { echo "[backup-keys] ERROR: $*" >&2; exit 1; }
log() { echo "[backup-keys] $*"; }

DB_URL="${PG_DUMP_URL:-${DATABASE_URL:-}}"
KEYS_BACKUP_DIR="${KEYS_BACKUP_DIR:-/var/backups/smartfinance/keys}"
AGE_RECIPIENT="${AGE_RECIPIENT:-}"
AGE_RECIPIENTS_FILE="${AGE_RECIPIENTS_FILE:-}"
RETENTION_DAYS="${RETENTION_DAYS:-1}"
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
mkdir -p "$KEYS_BACKUP_DIR"

ts="$(date -u +%Y%m%dT%H%M%SZ)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

raw="${tmp_dir}/user_keys-${ts}.dump"
enc="${KEYS_BACKUP_DIR}/user_keys-${ts}.dump.age"

pg_dump --format=custom --no-owner --no-privileges --table=core.user_keys --file="$raw" "$DB_URL"
age "${age_args[@]}" -o "${enc}.tmp" "$raw"
chmod 600 "${enc}.tmp"
mv "${enc}.tmp" "$enc"
rm -f "$raw"

find "$KEYS_BACKUP_DIR" -maxdepth 1 -type f -name '*.dump.age' -mtime "+${RETENTION_DAYS}" -delete

if [ -n "$TEXTFILE_DIR" ]; then
  mkdir -p "$TEXTFILE_DIR"
  now_s="$(date +%s)"
  prom_tmp="${TEXTFILE_DIR}/smartfinance_backup_keys.prom.tmp.$$"
  cat >"$prom_tmp" <<EOS
# HELP smartfinance_backup_last_success_timestamp_seconds Unix timestamp of last successful backup.
# TYPE smartfinance_backup_last_success_timestamp_seconds gauge
smartfinance_backup_last_success_timestamp_seconds{kind="user_keys"} ${now_s}
EOS
  mv "$prom_tmp" "${TEXTFILE_DIR}/smartfinance_backup_keys.prom"
fi

log "keys backup complete (ts=${ts}, retention=${RETENTION_DAYS}d)"
