#!/usr/bin/env bash
# Tests for scripts/ci/check-branch-name.sh (002 T007, FR-008, FR-062).
#
# The script under test must read the branch name from $BRANCH_NAME and exit 0
# for an allowed name, non-zero otherwise. Branch names are passed through the
# environment only, never interpolated into a command line.
#
# Run: bash scripts/ci/tests/check-branch-name_test.sh
set -u

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
script="$here/../check-branch-name.sh"

pass=0
fail=0

if [ ! -f "$script" ]; then
  echo "FAIL: $script does not exist yet (implemented by 002 T009)" >&2
  exit 1
fi

# run_case <expected: accept|reject> <branch name>
run_case() {
  local expected=$1 name=$2 status
  BRANCH_NAME="$name" bash "$script" >/dev/null 2>&1
  status=$?
  if { [ "$expected" = accept ] && [ "$status" -eq 0 ]; } ||
     { [ "$expected" = reject ] && [ "$status" -ne 0 ]; }; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    echo "FAIL: expected $expected for '$name' (exit $status)" >&2
  fi
}

# Allowed: sprint<N>/<type>/<kebab-description>, main, hotfix/*, dependabot/*
run_case accept 'sprint1/feat/core-otp-provider'
run_case accept 'sprint12/chore/ci-cd-local-env'
run_case accept 'main'
run_case accept 'hotfix/x'
run_case accept 'dependabot/go_modules/services/core/x'

# Rejected: wrong order, unknown type, uppercase, underscores
run_case reject 'feature/foo'
run_case reject 'sprint1/feature/x'
run_case reject 'Sprint1/feat/x'
run_case reject 'sprint1/feat/Foo_Bar'
run_case reject 'feat/sprint1/x'

# Additional edge cases
run_case reject ''                       # empty name
run_case reject 'sprint1/feat/'          # missing description
run_case reject 'sprint/feat/x'          # missing sprint number
run_case reject 'sprint1/feat/x/y'       # extra path segment
run_case reject 'sprint1/feat/x y'       # whitespace
run_case reject 'dependabot'             # prefix without a slash
run_case reject 'main-old'               # only the exact name main is allowed

# Injection: the name must be treated as data, never executed.
marker=$(mktemp -u)
run_case reject "sprint1/feat/\$(touch $marker)"
run_case reject "sprint1/feat/x;touch $marker"
if [ -e "$marker" ]; then
  fail=$((fail + 1))
  echo "FAIL: branch name was executed as shell code" >&2
  rm -f "$marker"
else
  pass=$((pass + 1))
fi

echo "check-branch-name tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
