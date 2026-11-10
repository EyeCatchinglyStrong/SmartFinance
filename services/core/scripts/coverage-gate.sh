#!/usr/bin/env bash
set -euo pipefail

# coverage-gate.sh - Enforces coverage thresholds per SC-008:
# 1. internal/kernel/money >= 95%
# 2. internal/{kernel,domain,usecase} >= 80%
# 3. total services/core (excluding gen/, wire_gen.go, cmd/) >= 75%
# Generates services/core/coverage.html

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CORE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${CORE_DIR}"

PROFILE_RAW="${CORE_DIR}/coverage.raw.out"
PROFILE="${CORE_DIR}/coverage.out"
HTML_REPORT="${CORE_DIR}/coverage.html"

if [ -z "${CORE_DATABASE_URL:-}" ]; then
    if (echo > /dev/tcp/127.0.0.1/5432) 2>/dev/null; then
        export CORE_DATABASE_URL="postgres://sf_core:sf_core_dev@127.0.0.1:5432/smartfinance?sslmode=disable"
    fi
fi

echo "==> Running tests with coverage profile in ${CORE_DIR}..."
go test -coverprofile="${PROFILE_RAW}" -covermode=atomic ./...

# Filter out gen/, wire_gen.go, cmd/ from coverage profile
grep -v -E '(gen/|wire_gen\.go|cmd/)' "${PROFILE_RAW}" > "${PROFILE}" || cp "${PROFILE_RAW}" "${PROFILE}"

# Generate HTML report
go tool cover -html="${PROFILE}" -o "${HTML_REPORT}"
echo "==> Coverage HTML report generated at ${HTML_REPORT}"

# Check coverage using python helper
python3 - << 'EOF'
import sys
import subprocess
import re

profile = "coverage.out"
cmd = ["go", "tool", "cover", "-func=" + profile]
res = subprocess.run(cmd, capture_output=True, text=True, check=True)

money_stmts = 0
money_covered = 0

core_kernel_domain_usecase_stmts = 0
core_kernel_domain_usecase_covered = 0

total_stmts = 0
total_covered = 0

# Parse func lines
# Example: github.com/.../file.go:line: funcname percent%
for line in res.stdout.strip().split("\n"):
    if not line or "total:" in line:
        continue
    parts = line.split()
    if len(parts) < 3:
        continue
    func_path = parts[0]
    pct_str = parts[-1].rstrip("%")
    try:
        pct = float(pct_str)
    except ValueError:
        continue

    # Note: to get exact statement counts, we parse the raw coverage profile
    pass

# Parse coverage profile directly for exact block statement counts
# Profile format: name.go:line.col,line.col num_stmt count
money_total = 0
money_hit = 0

kdu_total = 0
kdu_hit = 0

all_total = 0
all_hit = 0

with open(profile, "r") as f:
    for line in f:
        line = line.strip()
        if not line or line.startswith("mode:"):
            continue
        tokens = line.rsplit(" ", 2)
        if len(tokens) != 3:
            continue
        file_path = tokens[0]
        try:
            num_stmt = int(tokens[1])
            count = int(tokens[2])
        except ValueError:
            continue

        all_total += num_stmt
        if count > 0:
            all_hit += num_stmt

        if "internal/kernel/money" in file_path:
            money_total += num_stmt
            if count > 0:
                money_hit += num_stmt

        if any(x in file_path for x in ["internal/kernel", "internal/domain", "internal/usecase"]):
            kdu_total += num_stmt
            if count > 0:
                kdu_hit += num_stmt

money_pct = (money_hit / money_total * 100.0) if money_total > 0 else 0.0
kdu_pct = (kdu_hit / kdu_total * 100.0) if kdu_total > 0 else 0.0
all_pct = (all_hit / all_total * 100.0) if all_total > 0 else 0.0

print(f"Coverage Summary:")
print(f" - internal/kernel/money: {money_pct:.2f}% (required >= 95.0%)")
print(f" - internal/{{kernel,domain,usecase}}: {kdu_pct:.2f}% (required >= 80.0%)")
print(f" - total services/core: {all_pct:.2f}% (required >= 75.0%)")

errors = []
if money_pct < 95.0:
    errors.append(f"internal/kernel/money coverage {money_pct:.2f}% < 95.0%")
if kdu_pct < 80.0:
    errors.append(f"internal/{{kernel,domain,usecase}} coverage {kdu_pct:.2f}% < 80.0%")
if all_pct < 75.0:
    errors.append(f"total services/core coverage {all_pct:.2f}% < 75.0%")

if errors:
    print("\nCoverage gate FAILED:")
    for err in errors:
        print(f"  FAILED: {err}")
    sys.exit(1)

print("\nCoverage gate PASSED!")
EOF
