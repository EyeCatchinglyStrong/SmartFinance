#!/usr/bin/env bash
# Tests for scripts/ci/dep-scan-python.sh (002 T027, FR-053).
#
# `uv export` and `pip-audit` are replaced by stubs, so no network, lock
# resolution or vulnerability database is needed. The fixture lock exports one
# known-vulnerable pinned package (urllib3==1.24.1); the pip-audit stub reports
# it only when it really receives that pin, which checks that the script feeds
# the exported lock to the scanner. Advisory data below is fixture data.
#
# Run: bash scripts/ci/tests/dep-scan-python_test.sh
set -u

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
script="$here/../dep-scan-python.sh"

if [ ! -f "$script" ]; then
  echo "FAIL: $script does not exist yet (implemented by 002 T027)" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin" "$work/project"
: > "$work/project/uv.lock"

cat > "$work/bin/uv" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$STUB_DIR/uv.args"
[ "${STUB_UV_EXIT:-0}" -eq 0 ] || { echo "resolution failed" >&2; exit "$STUB_UV_EXIT"; }
cat "$STUB_LOCK"
STUB
cat > "$work/bin/pip-audit" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$STUB_DIR/pip-audit.args"
req=""
while [ $# -gt 0 ]; do
  if [ "$1" = "-r" ]; then req=$2; fi
  shift
done
[ "${STUB_AUDIT_EXIT:-0}" -le 1 ] || { echo "network unreachable" >&2; exit "$STUB_AUDIT_EXIT"; }
if [ -n "${STUB_AUDIT_RAW:-}" ]; then printf '%s' "$STUB_AUDIT_RAW"; exit 0; fi
if grep -q '^urllib3==1.24.1' "$req"; then
  printf '%s' "${STUB_VULN_JSON}"
  exit 1
fi
printf '{"dependencies":[{"name":"idna","version":"3.7","vulns":[]}],"fixes":[]}'
STUB
chmod +x "$work/bin/uv" "$work/bin/pip-audit"

vulnerable_lock="$work/vulnerable.txt"
clean_lock="$work/clean.txt"
printf 'idna==3.7\nurllib3==1.24.1\n' > "$vulnerable_lock"
printf 'idna==3.7\n' > "$clean_lock"

fixable_json='{"dependencies":[{"name":"urllib3","version":"1.24.1","vulns":[{"id":"PYSEC-2019-132","fix_versions":["1.24.2"],"aliases":["CVE-2019-11324"],"description":"fixture"}]}],"fixes":[]}'
unfixed_json='{"dependencies":[{"name":"urllib3","version":"1.24.1","vulns":[{"id":"PYSEC-0000-1","fix_versions":[],"aliases":[],"description":"fixture"}]}],"fixes":[]}'

pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1" >&2; }

# run [VAR=value...] -> sets rc and out
run() {
  mkdir -p "$work/stub-out"
  rm -f "$work/stub-out"/*
  out=$(env "$@" STUB_DIR="$work/stub-out" PATH="$work/bin:$PATH" bash "$script" "$work/project" 2>&1)
  rc=$?
}

# 1. A known-vulnerable pinned package with a fix fails the scan.
run STUB_LOCK="$vulnerable_lock" STUB_VULN_JSON="$fixable_json"
[ "$rc" -eq 1 ] && ok || bad "vulnerable pin: expected exit 1, got $rc: $out"
case "$out" in *"urllib3==1.24.1"*"1.24.2"*) ok ;; *) bad "vulnerable pin: report should name the package and the fix: $out" ;; esac

# 2. The scanner is called on the exported lock with the strict, no-network flags.
args=$(tr '\n' ' ' < "$work/stub-out/pip-audit.args")
case "$args" in *"--no-deps"*"--disable-pip"*"--strict"*"--format json"*) ok ;; *) bad "pip-audit flags missing: $args" ;; esac
case "$(tr '\n' ' ' < "$work/stub-out/uv.args")" in *"export"*"--frozen"*"--no-hashes"*) ok ;; *) bad "uv must export the frozen lock without hashes" ;; esac

# 3. A clean lock passes.
run STUB_LOCK="$clean_lock"
[ "$rc" -eq 0 ] && ok || bad "clean lock: expected exit 0, got $rc: $out"

# 4. A vulnerability with no fix is reported but does not fail.
run STUB_LOCK="$vulnerable_lock" STUB_VULN_JSON="$unfixed_json"
# pip-audit itself exits 1 here; the script must decide on fix_versions, not on that code.
[ "$rc" -eq 0 ] && ok || bad "no-fix finding: expected exit 0, got $rc: $out"
case "$out" in *"no fix available"*) ok ;; *) bad "no-fix finding should be listed: $out" ;; esac

# 5. An ignored advisory (by ID or by alias) passes, and the ID is passed on to pip-audit.
run STUB_LOCK="$vulnerable_lock" STUB_VULN_JSON="$fixable_json" PIP_AUDIT_IGNORE="PYSEC-2019-132"
[ "$rc" -eq 0 ] && ok || bad "ignored by id: expected exit 0, got $rc: $out"
grep -q -x 'PYSEC-2019-132' "$work/stub-out/pip-audit.args" && ok || bad "ignored id was not passed to pip-audit"
run STUB_LOCK="$vulnerable_lock" STUB_VULN_JSON="$fixable_json" PIP_AUDIT_IGNORE="CVE-2019-11324"
[ "$rc" -eq 0 ] && ok || bad "ignored by alias: expected exit 0, got $rc: $out"

# 6. Scanner failure is "cannot scan" (2), never a pass.
run STUB_LOCK="$clean_lock" STUB_AUDIT_EXIT=3
[ "$rc" -eq 2 ] && ok || bad "pip-audit failure: expected exit 2, got $rc: $out"
run STUB_LOCK="$clean_lock" STUB_AUDIT_RAW='not json'
[ "$rc" -eq 2 ] && ok || bad "unreadable report: expected exit 2, got $rc: $out"

# 7. uv failure and a missing lock are also exit 2.
run STUB_LOCK="$clean_lock" STUB_UV_EXIT=1
[ "$rc" -eq 2 ] && ok || bad "uv failure: expected exit 2, got $rc: $out"
out=$(PATH="$work/bin:$PATH" bash "$script" "$work/no-such-project" 2>&1); rc=$?
[ "$rc" -eq 2 ] && ok || bad "missing uv.lock: expected exit 2, got $rc"

# 8. Missing tool is exit 2.
run STUB_LOCK="$clean_lock" PIP_AUDIT=pip-audit-does-not-exist
[ "$rc" -eq 2 ] && ok || bad "missing tool: expected exit 2, got $rc: $out"

echo "dep-scan-python tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
