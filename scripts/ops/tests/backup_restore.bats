#!/usr/bin/env bats
# Unit & guard tests for SmartFinance Postgres backup/restore scripts (019 T022 / T023).

setup() {
  TEST_TMP="$(mktemp -d)"
  FAKE_BIN="${TEST_TMP}/bin"
  mkdir -p "$FAKE_BIN"
  export PATH="${FAKE_BIN}:${PATH}"

  # Fake pg_dump records its arguments and writes a synthetic dump payload.
  cat >"${FAKE_BIN}/pg_dump" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${TEST_TMP}/pg_dump.calls"
out=""
for arg in "$@"; do
  case "$arg" in
    --file=*) out="${arg#--file=}" ;;
  esac
done
printf 'FAKE_PGDUMP:%s\n' "$*" > "$out"
EOF
  chmod +x "${FAKE_BIN}/pg_dump"

  # Fake age supports -r/-R (encrypt) and -d -i (decrypt).
  cat >"${FAKE_BIN}/age" <<'EOF'
#!/usr/bin/env bash
mode="enc"
out=""
in=""
while [ $# -gt 0 ]; do
  case "$1" in
    -d) mode="dec"; shift ;;
    -r|-R|-i) shift 2 ;;
    -o) out="$2"; shift 2 ;;
    *) in="$1"; shift ;;
  esac
done
if [ "$mode" = "enc" ]; then
  printf 'AGE_ENC:' > "$out"
  cat "$in" >> "$out"
else
  sed 's/^AGE_ENC://' "$in" > "$out"
fi
EOF
  chmod +x "${FAKE_BIN}/age"

  # Fake pg_restore records its arguments.
  cat >"${FAKE_BIN}/pg_restore" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${TEST_TMP}/pg_restore.calls"
EOF
  chmod +x "${FAKE_BIN}/pg_restore"

  export TEST_TMP
}

teardown() {
  rm -rf "$TEST_TMP"
}

@test "backup-postgres.sh excludes core.user_keys, writes age archives, and emits metric" {
  export PG_DUMP_URL="postgres://sf_core:pw@localhost:5432/smartfinance"
  export BACKUP_DIR="${TEST_TMP}/backups"
  export TEXTFILE_DIR="${TEST_TMP}/textfile"
  export AGE_RECIPIENT="age1testrecipient"

  run bash scripts/ops/backup-postgres.sh
  [ "$status" -eq 0 ]

  # Verify ADR-0008 key-outside-backup exclusion
  grep -q -- "--schema=core --exclude-table=core.user_keys" "${TEST_TMP}/pg_dump.calls"
  grep -q -- "--schema=ai" "${TEST_TMP}/pg_dump.calls"

  # Verify encrypted archives exist for both schemas
  [ "$(find "$BACKUP_DIR" -name 'core-*.dump.age' | wc -l)" -eq 1 ]
  [ "$(find "$BACKUP_DIR" -name 'ai-*.dump.age' | wc -l)" -eq 1 ]

  # Verify Prometheus textfile metric
  grep -q 'smartfinance_backup_last_success_timestamp_seconds{kind="postgres"}' "${TEXTFILE_DIR}/smartfinance_backup_postgres.prom"
}

@test "backup-keys.sh dumps only core.user_keys and emits metric" {
  export PG_DUMP_URL="postgres://sf_core:pw@localhost:5432/smartfinance"
  export KEYS_BACKUP_DIR="${TEST_TMP}/keys"
  export TEXTFILE_DIR="${TEST_TMP}/textfile"
  export AGE_RECIPIENT="age1testrecipient"

  run bash scripts/ops/backup-keys.sh
  [ "$status" -eq 0 ]

  grep -q -- "--table=core.user_keys" "${TEST_TMP}/pg_dump.calls"
  [ "$(find "$KEYS_BACKUP_DIR" -name 'user_keys-*.dump.age' | wc -l)" -eq 1 ]
  grep -q 'smartfinance_backup_last_success_timestamp_seconds{kind="user_keys"}' "${TEXTFILE_DIR}/smartfinance_backup_keys.prom"
}

@test "restore-postgres.sh refuses non-interactive restore into production database" {
  touch "${TEST_TMP}/backup.dump.age" "${TEST_TMP}/key.txt"
  export AGE_IDENTITY="${TEST_TMP}/key.txt"

  run bash scripts/ops/restore-postgres.sh "${TEST_TMP}/backup.dump.age" "postgres://postgres:pw@localhost:5432/smartfinance" </dev/null
  [ "$status" -ne 0 ]
  [[ "$output" == *"refusing non-interactive restore"* ]]
}

@test "restore-postgres.sh succeeds non-interactively on scratch database" {
  printf 'AGE_ENC:FAKE_DUMP' > "${TEST_TMP}/backup.dump.age"
  touch "${TEST_TMP}/key.txt"
  export AGE_IDENTITY="${TEST_TMP}/key.txt"

  run bash scripts/ops/restore-postgres.sh "${TEST_TMP}/backup.dump.age" "postgres://postgres:pw@localhost:5432/smartfinance_scratch" </dev/null
  [ "$status" -eq 0 ]
  grep -q -- "--clean --if-exists" "${TEST_TMP}/pg_restore.calls"
}
