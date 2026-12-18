#!/usr/bin/env bash
# Tests for scripts/ci/check-commits.sh (002 T008, FR-008, research R6).
#
# Each case makes a throwaway git repo with one commit on top of a base commit,
# then runs the script over BASE..HEAD. Merge commits must be skipped.
#
# Run: bash scripts/ci/tests/check-commits_test.sh
set -u

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
script="$here/../check-commits.sh"

pass=0
fail=0

if [ ! -f "$script" ]; then
  echo "FAIL: $script does not exist yet (implemented by 002 T009)" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

new_repo() {
  local dir=$1
  git init -q "$dir"
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config user.name test
  git -C "$dir" config commit.gpgsign false
  git -C "$dir" commit -q --allow-empty -m "chore: base"
  git -C "$dir" tag base
}

# run_case <expected: accept|reject> <subject>
run_case() {
  local expected=$1 subject=$2 status
  local dir="$tmp/repo"
  rm -rf "$dir"
  new_repo "$dir"
  git -C "$dir" commit -q --allow-empty -m "$subject"
  (cd "$dir" && BASE=base bash "$script" >/dev/null 2>&1)
  status=$?
  if { [ "$expected" = accept ] && [ "$status" -eq 0 ]; } ||
     { [ "$expected" = reject ] && [ "$status" -ne 0 ]; }; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    echo "FAIL: expected $expected for '$subject' (exit $status)" >&2
  fi
}

# Accepted
run_case accept 'feat(core): add money allocation'
run_case accept 'chore(ci): release 0.2.0'
run_case accept 'fix(app)!: drop legacy route'
run_case accept 'docs: update adr index'
run_case accept 'test(spec): add shared PII redaction vectors (001/T013)'
run_case accept 'revert(core): undo outbox change'

# Rejected
run_case reject 'Update stuff'
run_case reject 'feat(deps): x'                      # scope not approved
run_case reject 'feat(core): Add x'                  # capitalized summary
run_case reject 'feat(core):add x'                   # missing space
run_case reject 'feature(core): add x'               # unknown type
run_case reject 'feat(core) add x'                   # missing colon
run_case reject 'feat(core): '                       # empty summary
run_case reject "feat(core): $(printf 'a%.0s' $(seq 1 70))"   # header over 72 characters

# Exactly 72 characters passes.
prefix='feat(core): '
run_case accept "${prefix}$(printf 'a%.0s' $(seq 1 $((72 - ${#prefix}))))"

# Injection: the subject is data, never executed.
marker="$tmp/pwned"
run_case reject "feat(core): \$(touch $marker)"
run_case reject "x\`touch $marker\`"
if [ -e "$marker" ]; then
  fail=$((fail + 1))
  echo "FAIL: commit subject was executed as shell code" >&2
else
  pass=$((pass + 1))
fi

# Merge commits are skipped even when their subject is not conventional.
dir="$tmp/merge"
new_repo "$dir"
git -C "$dir" checkout -q -b side
git -C "$dir" commit -q --allow-empty -m "feat(core): add side work"
git -C "$dir" checkout -q -
git -C "$dir" commit -q --allow-empty -m "fix(core): change main"
git -C "$dir" merge -q --no-ff side -m "Merge branch 'side' into main" >/dev/null 2>&1
(cd "$dir" && BASE=base bash "$script" >/dev/null 2>&1)
if [ $? -eq 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: merge commit was not skipped" >&2; fi

# A bad commit before a good one still fails the run.
dir="$tmp/mixed"
new_repo "$dir"
git -C "$dir" commit -q --allow-empty -m "Update stuff"
git -C "$dir" commit -q --allow-empty -m "feat(core): add x"
(cd "$dir" && BASE=base bash "$script" >/dev/null 2>&1)
if [ $? -ne 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: mixed range should fail" >&2; fi

# Missing base ref is an error, not a silent pass.
(cd "$dir" && BASE=does-not-exist bash "$script" >/dev/null 2>&1)
if [ $? -ne 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: missing base should fail" >&2; fi

# commit-msg hook mode
msg="$tmp/msg"
printf 'feat(core): add x\n\nwhy it changed\n' >"$msg"
bash "$script" --message-file "$msg" >/dev/null 2>&1
if [ $? -eq 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: good message file rejected" >&2; fi
printf 'Update stuff\n' >"$msg"
bash "$script" --message-file "$msg" >/dev/null 2>&1
if [ $? -ne 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: bad message file accepted" >&2; fi
printf "Merge branch 'x'\n" >"$msg"
bash "$script" --message-file "$msg" >/dev/null 2>&1
if [ $? -eq 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: merge message file should be skipped" >&2; fi

echo "check-commits tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
