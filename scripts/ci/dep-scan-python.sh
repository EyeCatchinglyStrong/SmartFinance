#!/usr/bin/env bash
# Scan the AI service's locked Python dependencies for known vulnerabilities
# that already have a fix (002 T027, FR-053).
#
# Usage: scripts/ci/dep-scan-python.sh [project-dir]     (default: services/ai)
#
# It exports the uv lock as pinned requirements (no network, the lock is not
# changed) and runs pip-audit on them. The scan fails when any pinned package
# has a vulnerability with a published fix version. Vulnerabilities with no fix
# are listed but do not fail, because there is nothing to upgrade to.
#
# pip-audit's JSON has no severity field, so this cannot filter on HIGH and
# above. It fails on every fixable finding instead, which is stricter. To accept
# a finding, list its ID (or an alias such as the CVE) in PIP_AUDIT_IGNORE,
# separated by spaces, and record it with an owner and expiry in
# docs/security/dependency-review.md.
#
# Environment:
#   PIP_AUDIT_IGNORE  advisory IDs to ignore (space separated)
#   UV, PIP_AUDIT     tool commands (default: uv, pip-audit)
#
# Exit codes: 0 clean, 1 fixable vulnerability found, 2 could not scan.
set -u

project=${1:-services/ai}
uv=${UV:-uv}
pip_audit=${PIP_AUDIT:-pip-audit}

if [ ! -f "$project/uv.lock" ]; then
  echo "dep-scan-python: no uv.lock in $project" >&2
  exit 2
fi
for tool in "$uv" "$pip_audit" python3; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "dep-scan-python: $tool not found" >&2
    exit 2
  fi
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if ! "$uv" export --frozen --no-hashes --no-emit-project --project "$project" > "$tmp/requirements.txt" 2> "$tmp/uv.err"; then
  echo "dep-scan-python: uv export failed:" >&2
  cat "$tmp/uv.err" >&2
  exit 2
fi

ignore_args=()
for id in ${PIP_AUDIT_IGNORE:-}; do
  ignore_args+=(--ignore-vuln "$id")
done

# pip-audit exits 1 when it finds vulnerabilities and still prints the report,
# so only other codes mean the scan itself failed.
"$pip_audit" -r "$tmp/requirements.txt" --no-deps --disable-pip --strict \
  --format json --progress-spinner off ${ignore_args[@]+"${ignore_args[@]}"} \
  > "$tmp/audit.json" 2> "$tmp/audit.err"
rc=$?
if [ "$rc" -gt 1 ]; then
  echo "dep-scan-python: pip-audit failed (exit $rc):" >&2
  cat "$tmp/audit.err" >&2
  exit 2
fi

python3 -I - "$tmp/audit.json" "${PIP_AUDIT_IGNORE:-}" <<'PY'
import json
import sys

path, ignore_text = sys.argv[1], sys.argv[2]
ignored = set(ignore_text.split())

try:
    with open(path, encoding="utf-8") as fh:
        report = json.load(fh)
except (OSError, ValueError) as exc:
    print(f"dep-scan-python: cannot read the pip-audit report: {exc}", file=sys.stderr)
    sys.exit(2)

fixable, unfixed, checked = [], [], 0
for dep in report.get("dependencies", []):
    checked += 1
    for vuln in dep.get("vulns", []):
        names = {vuln.get("id", "")} | set(vuln.get("aliases", []))
        if names & ignored:
            continue
        line = f'{dep.get("name")}=={dep.get("version")}: {vuln.get("id")}'
        fixes = vuln.get("fix_versions") or []
        if fixes:
            fixable.append(f'{line} (fixed in {", ".join(fixes)})')
        else:
            unfixed.append(f"{line} (no fix available)")

print(f"==> dep-scan-python: {checked} packages checked")
for line in unfixed:
    print(f"note: {line}")
for line in fixable:
    print(f"FAIL: {line}")
if fixable:
    print(f"dep-scan-python: {len(fixable)} vulnerable package(s) with a fix available", file=sys.stderr)
    sys.exit(1)
PY
