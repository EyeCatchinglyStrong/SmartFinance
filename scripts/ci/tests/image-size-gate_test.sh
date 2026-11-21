#!/usr/bin/env bash
# Tests for scripts/ci/image-size-gate.sh (002 T039, FR-042).
#
# `docker buildx imagetools inspect --format '{{json .Manifest}}' <ref>` is
# replaced by a stub that prints a manifest fixture, so no registry or Docker
# daemon is needed. Sizes are decimal megabytes (1 MB = 1,000,000 bytes).
#
# Run: bash scripts/ci/tests/image-size-gate_test.sh
set -u

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
script="$here/../image-size-gate.sh"

if [ ! -f "$script" ]; then
  echo "FAIL: $script does not exist yet (implemented by 002 T040)" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat > "$work/bin/docker" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$STUB_ARGS"
[ "${STUB_EXIT:-0}" -eq 0 ] || exit "$STUB_EXIT"
cat "$STUB_MANIFEST"
STUB
chmod +x "$work/bin/docker"

pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1" >&2; }

# manifest <config-bytes> <layer-bytes>... -> writes a single-platform image manifest
manifest() {
  local config=$1 layers="" sep="" n
  shift
  for n in "$@"; do layers="$layers$sep{\"mediaType\":\"application/vnd.oci.image.layer.v1.tar+gzip\",\"size\":$n}"; sep=","; done
  printf '{"schemaVersion":2,"mediaType":"application/vnd.oci.image.manifest.v1+json","config":{"size":%s},"layers":[%s]}\n' \
    "$config" "$layers" > "$work/manifest.json"
}

# run_gate <args...> -> sets $status, $stdout, $stderr
run_gate() {
  rm -f "$work/args"
  stdout=$(PATH="$work/bin:$PATH" STUB_ARGS="$work/args" STUB_MANIFEST="$work/manifest.json" \
    bash "$script" "$@" 2>"$work/stderr")
  status=$?
  stderr=$(cat "$work/stderr")
}

contains() { case "$1" in *"$2"*) return 0 ;; *) return 1 ;; esac; }

# 1. 39 MB passes and prints a Markdown row.
manifest 1500 30000000 9000000
run_gate ghcr.io/example/core:test 40
[ "$status" -eq 0 ] && ok || bad "39 MB should pass (exit $status): $stderr"
contains "$stdout" "39.00 MB" && ok || bad "row should show 39.00 MB, got: $stdout"
case "$stdout" in "|"*"|") ok ;; *) bad "stdout is not a Markdown table row: $stdout" ;; esac
contains "$stdout" "ghcr.io/example/core:test" && ok || bad "row should name the image"

# 2. 41 MB fails and the size is in the message.
manifest 1500 30000000 11000000
run_gate ghcr.io/example/core:test 40
[ "$status" -ne 0 ] && ok || bad "41 MB should fail"
contains "$stderr" "41.00 MB" && ok || bad "failure message should contain 41.00 MB, got: $stderr"
contains "$stderr" "40" && ok || bad "failure message should contain the limit"
contains "$stdout" "41.00 MB" && ok || bad "row is printed on failure too"

# 3. Boundary: exactly the limit passes, one byte over fails.
manifest 1500 40000000
run_gate img 40
[ "$status" -eq 0 ] && ok || bad "exactly 40 MB should pass"
manifest 1500 20000000 20000001
run_gate img 40
[ "$status" -ne 0 ] && ok || bad "40,000,001 bytes should fail"

# 4. Only layers count: a large config blob is ignored.
manifest 90000000 1000000
run_gate img 40
[ "$status" -eq 0 ] && ok || bad "config size must not count"

# 5. The image reference reaches docker as one argument, unevaluated.
manifest 1 1000
marker="$work/pwned"
run_gate "img;touch $marker" 40
[ ! -e "$marker" ] && ok || bad "image ref was executed"
grep -qxF -- "img;touch $marker" "$work/args" && ok || bad "image ref not passed intact"
grep -qxF -- "{{json .Manifest}}" "$work/args" && ok || bad "docker should be asked for {{json .Manifest}}"

# 6. Bad usage fails with a message.
run_gate
[ "$status" -ne 0 ] && ok || bad "no arguments should fail"
run_gate img
[ "$status" -ne 0 ] && ok || bad "missing max-mb should fail"
for bad_max in abc 0 -5 4.5 ""; do
  run_gate img "$bad_max"
  [ "$status" -ne 0 ] && ok || bad "max-mb '$bad_max' should fail"
done

# 7. docker failing fails the gate.
manifest 1 1000
STUB_EXIT=1 run_gate img 40
[ "$status" -ne 0 ] && ok || bad "docker failure should fail the gate"

# 8. A manifest without layers (for example a multi-platform index) is an error, not a pass.
printf '{"schemaVersion":2,"manifests":[{"size":500}]}\n' > "$work/manifest.json"
run_gate img 40
[ "$status" -ne 0 ] && ok || bad "manifest without layers must not pass"

echo "image-size-gate tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
