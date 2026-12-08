#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
lcov_path=""

usage() {
  echo "usage: $0 [--root PATH] [--lcov PATH]" >&2
}

while (($#)); do
  case "$1" in
    --root)
      if (($# < 2)); then
        usage
        exit 2
      fi
      if [[ ! -d "$2" ]]; then
        echo "mobile coverage gate: root directory not found: $2" >&2
        exit 2
      fi
      repo_root="$(cd "$2" && pwd)"
      shift 2
      ;;
    --lcov)
      if (($# < 2)); then
        usage
        exit 2
      fi
      lcov_path="$2"
      shift 2
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done

mobile_lib="$repo_root/apps/mobile/lib"
if [[ ! -d "$mobile_lib" ]]; then
  echo "mobile coverage gate: Flutter source directory not found: $mobile_lib" >&2
  exit 2
fi

if [[ -z "$lcov_path" ]]; then
  lcov_path="$repo_root/apps/mobile/coverage/lcov.info"
fi

if [[ ! -s "$lcov_path" ]]; then
  echo "mobile coverage gate: coverage file missing or empty: $lcov_path" >&2
  exit 1
fi

is_export_only_dart() {
  local file="$1"
  awk '
    {
      gsub(/\r$/, "")
      line = $0
      out = ""
      while (length(line) > 0) {
        if (in_block) {
          end_idx = index(line, "*/")
          if (end_idx == 0) {
            line = ""
          } else {
            line = substr(line, end_idx + 2)
            in_block = 0
          }
        } else {
          slash_star = index(line, "/*")
          slash_slash = index(line, "//")
          if (slash_slash > 0 && (slash_star == 0 || slash_slash < slash_star)) {
            out = out substr(line, 1, slash_slash - 1)
            line = ""
          } else if (slash_star > 0) {
            out = out substr(line, 1, slash_star - 1)
            line = substr(line, slash_star + 2)
            in_block = 1
          } else {
            out = out line
            line = ""
          }
        }
      }
      buf = buf " " out
    }
    END {
      n = split(buf, stmts, ";")
      exports = 0
      for (i = 1; i <= n; i++) {
        s = stmts[i]
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
        if (s == "") continue
        if (s ~ /^export[[:space:]]+/) {
          exports++
        } else if (s ~ /^library([[:space:]]|$)/) {
          continue
        } else {
          exit 1
        }
      }
      if (exports > 0) exit 0
      exit 1
    }
  ' "$file"
}

eligible_files=()
while IFS= read -r -d '' rel_file; do
  rel_file="${rel_file//$'\r'/}"
  if is_export_only_dart "$repo_root/apps/mobile/$rel_file"; then
    continue
  fi
  eligible_files+=("$rel_file")
done < <(
  cd "$repo_root/apps/mobile" && {
    for dir in lib/ui/receipt lib/core/format; do
      if [[ -d "$dir" ]]; then
        find "$dir" -type f -name '*.dart' -print0
      fi
    done | LC_ALL=C sort -z
  }
)

if ((${#eligible_files[@]} == 0)); then
  echo "mobile coverage gate: no eligible Dart files found under lib/ui/receipt or lib/core/format" >&2
  exit 2
fi

parsed_file="$(mktemp)"
trap 'rm -f "$parsed_file"' EXIT

awk '
  function normalize_sf(raw,    p, pos) {
    p = raw
    gsub(/\\/, "/", p)
    while (sub(/^\.\//, "", p)) {}
    pos = index(p, "/apps/mobile/lib/")
    if (pos > 0) {
      p = substr(p, pos + length("/apps/mobile/"))
    } else if (p ~ /^apps\/mobile\/lib\//) {
      p = substr(p, length("apps/mobile/") + 1)
    }
    return p
  }
  function flush_record() {
    if (in_record && eligible) {
      total_found += cur_lf
      total_hit += cur_lh
    }
    in_record = 0
    eligible = 0
    cur_lf = 0
    cur_lh = 0
  }
  {
    gsub(/\r$/, "")
    if ($0 ~ /^SF:/) {
      flush_record()
      in_record = 1
      sf = normalize_sf(substr($0, 4))
      if (sf ~ /^lib\/(ui\/receipt|core\/format)\/.*\.dart$/) {
        eligible = 1
        seen[sf] = 1
      }
    } else if ($0 ~ /^LF:/ && in_record) {
      cur_lf = substr($0, 4) + 0
    } else if ($0 ~ /^LH:/ && in_record) {
      cur_lh = substr($0, 4) + 0
    } else if ($0 == "end_of_record") {
      flush_record()
    }
  }
  END {
    flush_record()
    printf "TOTAL\t%d\t%d\n", total_hit, total_found
    for (f in seen) {
      printf "SEEN\t%s\n", f
    }
  }
' "$lcov_path" > "$parsed_file"

total_hit=0
total_found=0
declare -A seen_map=()
while IFS=$'\t' read -r kind arg1 arg2; do
  case "$kind" in
    TOTAL)
      total_hit="$arg1"
      total_found="$arg2"
      ;;
    SEEN)
      seen_map["$arg1"]=1
      ;;
  esac
done < "$parsed_file"

missing_files=()
for rel_file in "${eligible_files[@]}"; do
  if [[ -z "${seen_map[$rel_file]+x}" ]]; then
    missing_files+=("$rel_file")
  fi
done

pct="$(awk -v hit="$total_hit" -v found="$total_found" 'BEGIN {
  if (found > 0) printf "%.2f", (hit * 100.0) / found
  else printf "0.00"
}')"

echo "mobile coverage (lib/ui/receipt/** + lib/core/format/**): ${total_hit}/${total_found} (${pct}%) [required >= 85.00%]"

failed=0
if ((${#missing_files[@]} > 0)); then
  echo "mobile coverage gate FAILED: ${#missing_files[@]} eligible file(s) missing from $lcov_path:" >&2
  for f in "${missing_files[@]}"; do
    echo "  - $f" >&2
  done
  failed=1
fi

if ((total_found == 0)); then
  echo "mobile coverage gate FAILED: zero executable lines found in eligible scope" >&2
  failed=1
elif ((100 * total_hit < 85 * total_found)); then
  echo "mobile coverage gate FAILED: ${total_hit}/${total_found} (${pct}%) is below 85.00%" >&2
  failed=1
fi

if ((failed != 0)); then
  exit 1
fi

echo "mobile coverage gate PASSED"
