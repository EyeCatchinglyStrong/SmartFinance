#!/usr/bin/env bash
# Decrypt and restore an age-encrypted pg_dump custom archive (019 T023, FR-050).
#
# Usage:
#   restore-postgres.sh <backup.dump.age> <target_database_url> [--yes-i-know-production]
# Env:
#   AGE_IDENTITY  Path to age private key file (required)
#
# Safety:
#   Restoring into any database whose name does NOT contain "scratch" or "restore_drill"
#   requires interactive confirmation (or explicit --yes-i-know-production).
set -euo pipefail

usage() { echo "usage: $0 <backup.dump.age> <target_database_url> [--yes-i-know-production]" >&2; exit 2; }
die() { echo "[restore-postgres] ERROR: $*" >&2; exit 1; }
log() { echo "[restore-postgres] $*"; }

ARCHIVE="${1:-}"
TARGET_URL="${2:-}"
FORCE_CONFIRM=0
[ -n "$ARCHIVE" ] && [ -n "$TARGET_URL" ] || usage
if [ "${3:-}" = "--yes-i-know-production" ]; then
  FORCE_CONFIRM=1
elif [ -n "${3:-}" ]; then
  usage
fi

AGE_IDENTITY="${AGE_IDENTITY:-}"
[ -f "$ARCHIVE" ] || die "backup archive not found: $ARCHIVE"
[ -n "$AGE_IDENTITY" ] || die "AGE_IDENTITY (path to age key file) is required"
[ -f "$AGE_IDENTITY" ] || die "AGE_IDENTITY file not found: $AGE_IDENTITY"

for bin in age pg_restore; do
  command -v "$bin" >/dev/null 2>&1 || die "missing required tool: $bin"
done

# Extract database name from URI (strip query string and leading path).
db_part="${TARGET_URL%%\?*}"
db_name="${db_part##*/}"
[ -n "$db_name" ] || die "could not determine target database name from URL"

if [[ "$db_name" != *scratch* && "$db_name" != *restore_drill* && "$FORCE_CONFIRM" -eq 0 ]]; then
  if [ ! -t 0 ]; then
    die "refusing non-interactive restore into non-scratch database '${db_name}' without --yes-i-know-production"
  fi
  printf "WARNING: about to restore %s into non-scratch database '%s' (--clean --if-exists).\n" "$(basename "$ARCHIVE")" "$db_name" >&2
  printf "Type the database name '%s' to continue: " "$db_name" >&2
  read -r reply
  [ "$reply" = "$db_name" ] || die "confirmation mismatch; aborted"
fi

umask 077
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
decrypted="${tmp_dir}/restore.dump"

log "decrypting $(basename "$ARCHIVE")"
age -d -i "$AGE_IDENTITY" -o "$decrypted" "$ARCHIVE"

log "restoring into database '${db_name}'"
pg_restore --clean --if-exists --no-owner --no-privileges --dbname="$TARGET_URL" "$decrypted"

log "restore complete for database '${db_name}'"
