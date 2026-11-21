#!/usr/bin/env bash
# Tests for deploy/compose/postgres/01-bootstrap.sh (002 T033).
#
# A stub `psql` records its arguments, so no database server is needed. The
# real SQL is covered by the 001 integration tests.
#
# Run: bash scripts/ci/tests/postgres-bootstrap_test.sh
set -u

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
script="$here/../../../deploy/compose/postgres/01-bootstrap.sh"

if [ ! -f "$script" ]; then
  echo "FAIL: $script does not exist" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat > "$work/bin/psql" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$STUB_ARGS"
exit "${STUB_EXIT:-0}"
STUB
chmod +x "$work/bin/psql"
echo "-- stub" > "$work/bootstrap.sql"

pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1" >&2; }

# run_script [VAR=value | -uVAR ...]
# Runs the script in a clean environment. VAR=value overrides a default;
# -uVAR removes it. Sets $status and $output; psql's arguments land in $work/args.
run_script() {
  local -a defaults=(
    PATH="$work/bin:$PATH" STUB_ARGS="$work/args"
    POSTGRES_USER=postgres POSTGRES_DB=smartfinance BOOTSTRAP_SQL="$work/bootstrap.sql"
    SF_CORE_PASSWORD=core-pw-1 SF_CORE_APP_PASSWORD=coreapp-pw-2
    SF_AI_PASSWORD=ai-pw-3 SF_AI_APP_PASSWORD=aiapp-pw-4
  )
  local -a final=()
  local entry arg skip
  for entry in "${defaults[@]}"; do
    skip=0
    for arg in "$@"; do [ "$arg" = "-u${entry%%=*}" ] && skip=1; done
    [ "$skip" -eq 0 ] && final+=("$entry")
  done
  for arg in "$@"; do
    case "$arg" in -u*) ;; *) final+=("$arg") ;; esac
  done
  rm -f "$work/args"
  output=$(env -i "${final[@]}" bash "$script" 2>&1)
  status=$?
}

# 1. Happy path passes the four passwords as psql variables and runs the SQL file.
run_script
[ "$status" -eq 0 ] && ok || bad "happy path exit $status"
for want in 'sf_core_password=core-pw-1' 'sf_core_app_password=coreapp-pw-2' \
            'sf_ai_password=ai-pw-3' 'sf_ai_app_password=aiapp-pw-4' \
            'ON_ERROR_STOP=1' "$work/bootstrap.sql"; do
  if grep -qxF -- "$want" "$work/args" 2>/dev/null; then ok; else bad "psql args missing: $want"; fi
done

# 2. Passwords are never echoed.
for secret in core-pw-1 coreapp-pw-2 ai-pw-3 aiapp-pw-4; do
  case "$output" in *"$secret"*) bad "output leaked $secret" ;; *) ok ;; esac
done

# 3. Each missing or empty password fails before psql runs, naming the variable only.
for var in SF_CORE_PASSWORD SF_CORE_APP_PASSWORD SF_AI_PASSWORD SF_AI_APP_PASSWORD; do
  for value in unset empty; do
    if [ "$value" = unset ]; then run_script "-u$var"; else run_script "$var="; fi
    if [ "$status" -ne 0 ] && [ ! -e "$work/args" ]; then ok; else bad "$var $value: exit $status, psql ran"; fi
    case "$output" in *"$var"*) ok ;; *) bad "$var $value: message does not name the variable" ;; esac
  done
done

# 4. Special characters survive as a single argument.
tricky="p'a\"s\$s w\\ord;&"
run_script "SF_CORE_PASSWORD=$tricky"
[ "$status" -eq 0 ] && grep -qxF -- "sf_core_password=$tricky" "$work/args" && ok || bad "special characters mangled"

# 5. A psql failure fails the script.
run_script STUB_EXIT=3
[ "$status" -ne 0 ] && ok || bad "psql failure not propagated"

# 6. A missing SQL file fails before psql runs.
run_script "BOOTSTRAP_SQL=$work/nope.sql"
if [ "$status" -ne 0 ] && [ ! -e "$work/args" ]; then ok; else bad "missing SQL file not detected"; fi

echo "postgres-bootstrap tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
