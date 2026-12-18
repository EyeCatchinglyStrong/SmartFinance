#!/usr/bin/env bash
# Checks that a branch name follows docs/guidelines/git-workflow.md (002 T009, FR-008, FR-062).
#
# The name is read from $BRANCH_NAME only. It is never put on a command line or
# evaluated, so a hostile branch name cannot run code.
#
# Allowed:
#   sprint<N>/<type>/<kebab-description>   (type: feat fix docs spec refactor test chore perf build ci revert)
#   main
#   hotfix/<name>
#   dependabot/<path>
#
# Exit 0 when allowed, 1 otherwise.
set -u

name=${BRANCH_NAME-}

if [ -z "$name" ]; then
  echo "check-branch-name: BRANCH_NAME is empty" >&2
  exit 1
fi

sprint_re='^sprint[0-9]+/(feat|fix|docs|spec|refactor|test|chore|perf|build|ci|revert)/[a-z0-9]+(-[a-z0-9]+)*$'
hotfix_re='^hotfix/[a-z0-9][a-z0-9._/-]*$'
dependabot_re='^dependabot/[A-Za-z0-9][A-Za-z0-9._/-]*$'

if [ "$name" = "main" ] ||
   [[ $name =~ $sprint_re ]] ||
   [[ $name =~ $hotfix_re ]] ||
   [[ $name =~ $dependabot_re ]]; then
  exit 0
fi

# printf %q shows control characters safely; the name is data, not format text.
printf 'check-branch-name: branch name %q is not allowed.\n' "$name" >&2
echo "Use sprint<N>/<type>/<kebab-description>, for example sprint4/feat/core-otp-provider." >&2
exit 1
