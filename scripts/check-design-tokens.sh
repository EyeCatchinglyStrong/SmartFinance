#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
while (($#)); do
  case "$1" in
    --root)
      if (($# < 2)); then
        echo "usage: $0 [--root PATH]" >&2
        exit 2
      fi
      repo_root="$(cd "$2" && pwd)"
      shift 2
      ;;
    *)
      echo "usage: $0 [--root PATH]" >&2
      exit 2
      ;;
  esac
done

if [[ ! -d "$repo_root/apps/mobile/lib" ]]; then
  echo "design token guard: Flutter source directory not found: $repo_root/apps/mobile/lib" >&2
  exit 2
fi

file_list="$(mktemp)"
trap 'rm -f "$file_list"' EXIT
if ! (cd "$repo_root" && find apps/mobile/lib \
  -type d -path 'apps/mobile/lib/core/theme' -prune -o \
  -type f -name '*.dart' -print0 | sort -z) > "$file_list"; then
  echo "design token guard: failed to enumerate Dart source files" >&2
  exit 2
fi

violations=0
report_matches() {
  local file="$1"
  local diagnostic_path="$2"
  local pattern="$3"
  local matches
  local status

  if matches="$(grep -nE -- "$pattern" "$file")"; then
    while IFS= read -r match; do
      printf '%s:%s\n' "$diagnostic_path" "$match"
      violations=$((violations + 1))
    done <<< "$matches"
  else
    status=$?
    if ((status > 1)); then
      echo "design token guard: failed to scan $file" >&2
      exit 2
    fi
  fi
}

while IFS= read -r -d '' file; do
  scan_path="$repo_root/$file"
  report_matches "$scan_path" "$file" 'Color\([[:space:]]*0[xX][[:xdigit:]]+'
  report_matches "$scan_path" "$file" 'Colors\.[A-Za-z_][A-Za-z_0-9]*'
  report_matches "$scan_path" "$file" 'BorderRadius\.circular\([[:space:]]*([1-9][0-9]*([.][0-9]*)?|0*[.]0*[1-9][0-9]*)'
  report_matches "$scan_path" "$file" "fontFamily[[:space:]]*:[[:space:]]*('[^']+'|\"[^\"]+\")"
done < "$file_list"

if ((violations > 0)); then
  echo "design token guard: found $violations violation(s) outside apps/mobile/lib/core/theme/" >&2
  exit 1
fi

echo "design token guard: no violations outside apps/mobile/lib/core/theme/"
