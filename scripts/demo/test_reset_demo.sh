#!/usr/bin/env bash
# Self-contained unit test for scripts/demo/reset-demo.sh using a stubbed `docker` binary.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

LOG_FILE="$TMP_DIR/docker.log"
SQL_FILE="$TMP_DIR/sql.log"
ENV_FILE="$TMP_DIR/test.env"

cat >"$ENV_FILE" <<'EOF'
POSTGRES_PASSWORD=super-secret-password-never-print
SF_CORE_PASSWORD=core-secret
EOF

cat >"$TMP_DIR/docker" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$LOG_FILE"
if [[ "\$*" == *"psql"* ]]; then
  cat >> "$SQL_FILE"
fi
EOF
chmod +x "$TMP_DIR/docker"

# 1. Default run (truncates core + ai runtime tables, never prints secret)
OUT=$(PATH="$TMP_DIR:$PATH" "$ROOT_DIR/scripts/demo/reset-demo.sh" --env-file "$ENV_FILE")
if printf '%s' "$OUT" | grep -q "super-secret-password-never-print"; then
  echo "FAIL: secret leaked to stdout" >&2
  exit 1
fi
grep -q "exec -T postgres psql -U postgres -d smartfinance -v ON_ERROR_STOP=1" "$LOG_FILE"
grep -q "exec -T redis redis-cli FLUSHDB" "$LOG_FILE"
grep -q "core.outbox_events" "$SQL_FILE"
grep -q "ai.votes" "$SQL_FILE"
grep -q "ai.classification_log" "$SQL_FILE"

# 2. --keep-ai skips ai.* truncation
: >"$LOG_FILE"
: >"$SQL_FILE"
PATH="$TMP_DIR:$PATH" "$ROOT_DIR/scripts/demo/reset-demo.sh" --env-file "$ENV_FILE" --keep-ai >/dev/null
grep -q "core.users" "$SQL_FILE"
if grep -q "ai.votes" "$SQL_FILE"; then
  echo "FAIL: --keep-ai should not truncate ai.votes" >&2
  exit 1
fi

echo "PASS: reset-demo.sh tests succeeded"
