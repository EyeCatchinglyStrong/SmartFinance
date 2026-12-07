#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

find apps/mobile/lib \
  -path apps/mobile/lib/data/local -prune -o \
  -type f -name '*.dart' -exec awk '
    FNR == 1 { directive = "" }
    /^[[:space:]]*(import|export|part)[[:space:]]/ { directive = $0; start = FNR }
    directive != "" && FNR != start { directive = directive " " $0 }
    directive != "" && /;/ {
      if (directive ~ /["\047]([^"\047]*\/)?(tables\/[^"\047]+|app_database(\.g)?\.dart)["\047]/) {
        printf "%s:%d: access device tables and database through repositories\n", FILENAME, start
      }
      directive = ""
    }
  ' {} + | awk '{ print > "/dev/stderr"; failed = 1 } END { exit failed }'
