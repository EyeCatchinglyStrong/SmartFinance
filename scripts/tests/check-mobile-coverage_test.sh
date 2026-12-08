#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
checker="$repo_root/scripts/check-mobile-coverage.sh"

if [[ ! -f "$checker" ]]; then
  echo "FAIL: $checker does not exist yet" >&2
  exit 1
fi

fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT

pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1" >&2; }

setup_tree() {
  rm -rf "$fixture/apps"
  mkdir -p "$fixture/apps/mobile/lib/ui/receipt/surface"
  mkdir -p "$fixture/apps/mobile/lib/core/format"
  mkdir -p "$fixture/apps/mobile/lib/features/ledger"
  mkdir -p "$fixture/apps/mobile/coverage"

  cat > "$fixture/apps/mobile/lib/ui/receipt/receipt.dart" <<'DART'
// Pure barrel export file — emits no executable lines in lcov.info.
export 'surface/receipt_slip.dart';
DART

  cat > "$fixture/apps/mobile/lib/ui/receipt/surface/receipt_slip.dart" <<'DART'
class ReceiptSlip {
  const ReceiptSlip();
}
DART

  cat > "$fixture/apps/mobile/lib/core/format/digits.dart" <<'DART'
String toPersianDigits(String value) => value;
DART

  # Unrelated Flutter source outside lib/ui/receipt/** and lib/core/format/**
  cat > "$fixture/apps/mobile/lib/features/ledger/ledger_screen.dart" <<'DART'
class LedgerScreen {}
DART
}

run_checker() {
  set +e
  output="$(bash "$checker" --root "$fixture" "$@" 2>&1)"
  status=$?
  set -e
}

# 1. Exactly 85% passes (85/100) while ignoring unrelated files with 0% coverage
setup_tree
cat > "$fixture/apps/mobile/coverage/lcov.info" <<'LCOV'
SF:lib/ui/receipt/surface/receipt_slip.dart
LF:60
LH:50
end_of_record
SF:lib/core/format/digits.dart
LF:40
LH:35
end_of_record
SF:lib/features/ledger/ledger_screen.dart
LF:200
LH:0
end_of_record
LCOV

run_checker
if [[ $status -eq 0 ]] && grep -Fq '85/100' <<< "$output" && grep -Fq '85.00%' <<< "$output"; then
  ok
else
  bad "exact 85% should pass and emit totals (status=$status): $output"
fi

# 2. Below 85% fails (84/100) and reports totals
cat > "$fixture/apps/mobile/coverage/lcov.info" <<'LCOV'
SF:lib/ui/receipt/surface/receipt_slip.dart
LF:60
LH:49
end_of_record
SF:lib/core/format/digits.dart
LF:40
LH:35
end_of_record
LCOV

run_checker
if [[ $status -ne 0 ]] && grep -Fq '84/100' <<< "$output" && grep -Fq '84.00%' <<< "$output"; then
  ok
else
  bad "below 85% should fail and emit totals (status=$status): $output"
fi

# 3. Missing lcov.info fails
rm -f "$fixture/apps/mobile/coverage/lcov.info"
run_checker
if [[ $status -ne 0 ]]; then
  ok
else
  bad "missing lcov.info should fail: $output"
fi

# 4. Empty (zero-byte) lcov.info fails
: > "$fixture/apps/mobile/coverage/lcov.info"
run_checker
if [[ $status -ne 0 ]]; then
  ok
else
  bad "empty lcov.info should fail: $output"
fi

# 5. Zero found lines (LF:0, LH:0) fails instead of 0 >= 0
cat > "$fixture/apps/mobile/coverage/lcov.info" <<'LCOV'
SF:lib/ui/receipt/surface/receipt_slip.dart
LF:0
LH:0
end_of_record
SF:lib/core/format/digits.dart
LF:0
LH:0
end_of_record
LCOV
run_checker
if [[ $status -ne 0 ]]; then
  ok
else
  bad "zero LF total should fail: $output"
fi

# 6. Uncovered eligible implementation file absent from lcov.info fails and names file
cat > "$fixture/apps/mobile/lib/ui/receipt/surface/uncovered_widget.dart" <<'DART'
class UncoveredWidget {
  int value() => 1;
}
DART
cat > "$fixture/apps/mobile/coverage/lcov.info" <<'LCOV'
SF:lib/ui/receipt/surface/receipt_slip.dart
LF:10
LH:10
end_of_record
SF:lib/core/format/digits.dart
LF:10
LH:10
end_of_record
LCOV
run_checker
if [[ $status -ne 0 ]] && grep -Fq 'lib/ui/receipt/surface/uncovered_widget.dart' <<< "$output"; then
  ok
else
  bad "missing eligible file should fail and emit filename (status=$status): $output"
fi
rm -f "$fixture/apps/mobile/lib/ui/receipt/surface/uncovered_widget.dart"

# 7. Windows backslash paths and --lcov override work cleanly
cat > "$fixture/custom.lcov" <<'LCOV'
SF:lib\ui\receipt\surface\receipt_slip.dart
LF:10
LH:9
end_of_record
SF:D:\SmartFinance\apps\mobile\lib\core\format\digits.dart
LF:10
LH:8
end_of_record
LCOV
run_checker --lcov "$fixture/custom.lcov"
if [[ $status -eq 0 ]] && grep -Fq '17/20' <<< "$output" && grep -Fq '85.00%' <<< "$output"; then
  ok
else
  bad "Windows backslash paths and --lcov should pass (status=$status): $output"
fi

# 8. Unrelated Flutter source absent from lcov.info does not fail the gate
cat > "$fixture/apps/mobile/lib/features/ledger/uncovered_feature.dart" <<'DART'
class UncoveredFeature {}
DART
run_checker --lcov "$fixture/custom.lcov"
if [[ $status -eq 0 ]]; then
  ok
else
  bad "unrelated Flutter source should be ignored (status=$status): $output"
fi

# 9. Leading ./ prefixes in lcov SF paths normalize cleanly
cat > "$fixture/dot_slash.lcov" <<'LCOV'
SF:./lib/ui/receipt/surface/receipt_slip.dart
LF:10
LH:9
end_of_record
SF:./apps/mobile/lib/core/format/digits.dart
LF:10
LH:8
end_of_record
LCOV
run_checker --lcov "$fixture/dot_slash.lcov"
if [[ $status -eq 0 ]] && grep -Fq '17/20' <<< "$output"; then
  ok
else
  bad "leading ./ paths in lcov should normalize cleanly (status=$status): $output"
fi

# 10. Missing --root directory fails clearly
set +e
missing_root_output="$(bash "$checker" --root "$fixture/does-not-exist" 2>&1)"
missing_root_status=$?
set -e
if [[ $missing_root_status -ne 0 ]] && grep -Fq 'root directory not found' <<< "$missing_root_output"; then
  ok
else
  bad "missing --root directory should fail clearly (status=$missing_root_status): $missing_root_output"
fi

echo "mobile coverage checker fixture tests: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
