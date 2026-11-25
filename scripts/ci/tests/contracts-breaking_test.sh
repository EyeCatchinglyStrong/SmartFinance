#!/usr/bin/env bash
# Tests for scripts/ci/contracts-breaking.sh (002 T017, INV-10).
#
# Each case builds a throwaway git repository whose origin/main is a commit made
# inside the test, so nothing depends on this repository's history. buf and
# oasdiff are replaced by stubs that record how they were called, which checks
# the wiring (arguments, base version taken from git, exit codes, the
# initial-version path). The last group runs real oasdiff against small specs
# and is skipped when oasdiff is not installed.
#
# Run: bash scripts/ci/tests/contracts-breaking_test.sh
set -u

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
script="$here/../contracts-breaking.sh"

if [ ! -f "$script" ]; then
  echo "FAIL: $script does not exist yet (implemented by 002 T018)" >&2
  exit 1
fi

real_oasdiff=$(command -v oasdiff || true)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat > "$work/bin/buf" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$STUB_DIR/buf.args"
exit "${STUB_BUF_EXIT:-0}"
STUB
cat > "$work/bin/oasdiff" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$STUB_DIR/oasdiff.args"
cp "$4" "$STUB_DIR/oasdiff.base" 2>/dev/null
exit "${STUB_OASDIFF_EXIT:-0}"
STUB
chmod +x "$work/bin/buf" "$work/bin/oasdiff"

pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1" >&2; }

# new_repo <name> -> prints the path of an empty repo with one commit on main
new_repo() {
  local d="$work/$1"
  mkdir -p "$d"
  git -C "$d" init -q -b main
  git -C "$d" config user.email t@example.invalid
  git -C "$d" config user.name test
  git -C "$d" commit -q --allow-empty -m base
  echo "$d"
}

# publish_base <repo> -> makes the current HEAD the repo's origin/main
publish_base() { git -C "$1" update-ref refs/remotes/origin/main HEAD; }

# commit_all <repo> <msg>
commit_all() { git -C "$1" add -A && git -C "$1" commit -q -m "$2"; }

# run <repo> [VAR=value...] -> sets rc and out; stubs first on PATH
run() {
  local repo=$1
  shift
  mkdir -p "$work/stub-out"
  rm -f "$work/stub-out"/*
  out=$(cd "$repo" && env "$@" STUB_DIR="$work/stub-out" PATH="$work/bin:$PATH" bash "$script" 2>&1)
  rc=$?
}

write_openapi() { mkdir -p "$1/services/core/api" && printf '%s\n' "$2" > "$1/services/core/api/openapi.yaml"; }
write_proto() {
  mkdir -p "$1/proto/smartfinance/ai/v1"
  printf 'version: v2\n' > "$1/proto/buf.yaml"
  printf 'syntax = "proto3";\n// %s\n' "$2" > "$1/proto/smartfinance/ai/v1/x.proto"
}

# 1. No contracts on base: initial version, exit 0, no tool is called.
r=$(new_repo initial); publish_base "$r"
write_openapi "$r" 'openapi: 3.0.3'; write_proto "$r" v1
commit_all "$r" add
run "$r"
[ "$rc" -eq 0 ] && ok || bad "initial version: expected exit 0, got $rc: $out"
case "$out" in *"initial version"*) ok ;; *) bad "initial version: message not printed: $out" ;; esac
[ ! -e "$work/stub-out/oasdiff.args" ] && [ ! -e "$work/stub-out/buf.args" ] && ok || bad "initial version: a tool was called"

# 2. OpenAPI on base: oasdiff gets the BASE version (from git), not the working copy.
r=$(new_repo openapi); write_openapi "$r" 'info: {title: base}'; commit_all "$r" base; publish_base "$r"
write_openapi "$r" 'info: {title: changed}'
run "$r"
[ "$rc" -eq 0 ] && ok || bad "openapi: expected exit 0, got $rc: $out"
expected_args=$(printf 'breaking\n--fail-on\nERR\n%s\n%s' "$(sed -n 4p "$work/stub-out/oasdiff.args")" "services/core/api/openapi.yaml")
[ "$(cat "$work/stub-out/oasdiff.args")" = "$expected_args" ] && ok || bad "openapi: unexpected oasdiff args: $(cat "$work/stub-out/oasdiff.args")"
grep -q 'title: base' "$work/stub-out/oasdiff.base" && ok || bad "openapi: oasdiff did not receive the base version"

# 3. oasdiff reports a break: script exits non-zero.
run "$r" STUB_OASDIFF_EXIT=1
[ "$rc" -ne 0 ] && ok || bad "openapi break: expected non-zero exit"

# 4. Proto on base: buf runs against the base branch; a break fails the script.
r=$(new_repo proto); write_proto "$r" v1; commit_all "$r" base; publish_base "$r"
write_proto "$r" v2
run "$r"
[ "$rc" -eq 0 ] && ok || bad "proto: expected exit 0, got $rc: $out"
want=$(printf 'breaking\nproto\n--against\n.git#branch=main,subdir=proto')
[ "$(cat "$work/stub-out/buf.args")" = "$want" ] && ok || bad "proto: unexpected buf args: $(cat "$work/stub-out/buf.args")"
run "$r" STUB_BUF_EXIT=100
[ "$rc" -ne 0 ] && ok || bad "proto break: expected non-zero exit"

# 5. Both checks run even when the first fails (one run shows every break).
r=$(new_repo both); write_proto "$r" v1; write_openapi "$r" 'a: 1'; commit_all "$r" base; publish_base "$r"
run "$r" STUB_BUF_EXIT=1 STUB_OASDIFF_EXIT=1
[ "$rc" -eq 1 ] && [ -e "$work/stub-out/buf.args" ] && [ -e "$work/stub-out/oasdiff.args" ] && ok || bad "both: expected rc 1 and both tools called (rc=$rc)"

# 6. Base branch missing: cannot compare, exit 2 with a hint.
r=$(new_repo nobase)
run "$r"
[ "$rc" -eq 2 ] && ok || bad "no base: expected exit 2, got $rc"
case "$out" in *"origin/main"*) ok ;; *) bad "no base: message should name origin/main: $out" ;; esac

# 7. BASE_BRANCH selects another base.
r=$(new_repo other); write_openapi "$r" 'x: 1'; commit_all "$r" base
git -C "$r" update-ref refs/remotes/origin/release HEAD
run "$r" BASE_BRANCH=release
[ "$rc" -eq 0 ] && [ -e "$work/stub-out/oasdiff.args" ] && ok || bad "BASE_BRANCH: expected oasdiff to run against origin/release (rc=$rc)"

# 8. Missing tool when a comparison is needed: exit 2, not a silent pass.
r=$(new_repo notool); write_openapi "$r" 'x: 1'; commit_all "$r" base; publish_base "$r"
run "$r" OASDIFF=oasdiff-does-not-exist
[ "$rc" -eq 2 ] && ok || bad "missing tool: expected exit 2, got $rc: $out"

# 9. Real oasdiff on small specs (skipped when oasdiff is not installed).
if [ -n "$real_oasdiff" ]; then
  spec() { # spec <with_name:yes|no> <required:id,name|id> -> OpenAPI document
    local name_prop="" req_name=""
    if [ "$1" = yes ]; then name_prop="        name: {type: string}"; fi
    if [ "$2" = both ]; then req_name="        - name"; fi
    cat <<YAML
openapi: 3.0.3
info: {title: t, version: "1"}
paths:
  /v1/things:
    get:
      operationId: listThings
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: object
                required:
                  - id
$req_name
                properties:
                  id: {type: string}
$name_prop
YAML
  }
  real_run() {
    out=$(cd "$1" && env PATH="$(dirname "$real_oasdiff"):$PATH" bash "$script" 2>&1)
    rc=$?
  }
  r=$(new_repo real_break); write_openapi "$r" "$(spec yes both)"; commit_all "$r" base; publish_base "$r"
  write_openapi "$r" "$(spec no id)"
  real_run "$r"
  [ "$rc" -ne 0 ] && ok || bad "real oasdiff: removing a required response field should fail (rc=$rc): $out"

  r=$(new_repo real_ok); write_openapi "$r" "$(spec no id)"; commit_all "$r" base; publish_base "$r"
  write_openapi "$r" "$(spec yes id)"
  real_run "$r"
  [ "$rc" -eq 0 ] && ok || bad "real oasdiff: adding an optional field should pass (rc=$rc): $out"
else
  echo "SKIP: real oasdiff cases (oasdiff not installed)"
fi

echo "contracts-breaking tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
