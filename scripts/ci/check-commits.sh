#!/usr/bin/env bash
# Checks commit subjects against Conventional Commits with the repo's approved
# types and scopes (002 T009, FR-008, research R6).
#
# Modes:
#   check-commits.sh                      check every non-merge commit in "$BASE..HEAD"
#                                         (BASE defaults to origin/main)
#   check-commits.sh --message-file FILE  check the first line of FILE (commit-msg hook)
#
# Format: <type>[(<scope>)][!]: <lowercase summary>, whole header at most 72 characters.
# Merge commits are skipped. Subjects are read as data and never evaluated.
set -u

types='feat|fix|docs|spec|refactor|test|chore|perf|build|ci|revert'
scopes='core|ai|app|proto|spec|docs|ci'
header_re="^(${types})(\\((${scopes})\\))?(!)?: [a-z].*$"
max_len=72

bad=0

check_subject() {
  local subject=$1
  if [ "${#subject}" -gt "$max_len" ]; then
    printf 'check-commits: header is %d characters (max %d): %q\n' "${#subject}" "$max_len" "$subject" >&2
    bad=$((bad + 1))
    return
  fi
  if ! [[ $subject =~ $header_re ]]; then
    printf 'check-commits: not a valid header: %q\n' "$subject" >&2
    bad=$((bad + 1))
  fi
}

if [ "${1-}" = "--message-file" ]; then
  file=${2-}
  if [ -z "$file" ] || [ ! -f "$file" ]; then
    echo "check-commits: --message-file needs an existing file" >&2
    exit 2
  fi
  IFS= read -r first <"$file" || true
  # Git writes merge and revert commit messages itself.
  case $first in
    "Merge "* | "Revert \""*) exit 0 ;;
  esac
  check_subject "$first"
else
  base=${BASE:-origin/main}
  if ! git rev-parse --verify --quiet "$base^{commit}" >/dev/null; then
    echo "check-commits: base ref '$base' not found. Fetch it or set BASE." >&2
    exit 2
  fi
  while IFS= read -r subject; do
    [ -n "$subject" ] || continue
    check_subject "$subject"
  done < <(git log --no-merges --format=%s "$base..HEAD")
fi

if [ "$bad" -gt 0 ]; then
  echo "check-commits: $bad bad commit subject(s). See docs/guidelines/git-workflow.md." >&2
  exit 1
fi
exit 0
