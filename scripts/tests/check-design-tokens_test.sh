#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
guard="$repo_root/scripts/check-design-tokens.sh"
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT

mkdir -p "$fixture/apps/mobile/lib/ui" "$fixture/apps/mobile/lib/core/theme"
cat > "$fixture/apps/mobile/lib/ui/raw_color.dart" <<'DART'
const raw = Color(0xFF123456);
DART
cat > "$fixture/apps/mobile/lib/ui/material_color.dart" <<'DART'
const material = Colors.red;
DART
cat > "$fixture/apps/mobile/lib/ui/rounded.dart" <<'DART'
final rounded = BorderRadius.circular(4);
DART
cat > "$fixture/apps/mobile/lib/ui/font.dart" <<'DART'
const style = TextStyle(fontFamily: 'Some Font');
DART
cat > "$fixture/apps/mobile/lib/ui/token_font_with_raw_color.dart" <<'DART'
const style = TextStyle(color: Colors.red, fontFamily: ReceiptTokens.fontFamilyMono);
DART

set +e
output="$(bash "$guard" --root "$fixture" 2>&1)"
status=$?
set -e
if [[ $status -eq 0 ]]; then
  echo "expected violations to fail the guard"
  exit 1
fi
for file in raw_color.dart material_color.dart rounded.dart font.dart token_font_with_raw_color.dart; do
  if ! grep -Fq "$file:" <<< "$output"; then
    echo "expected diagnostic for $file; got:"
    echo "$output"
    exit 1
  fi
done

mkdir -p "$fixture/apps/mobile/lib/core/theme"
mv "$fixture/apps/mobile/lib/ui/"*.dart "$fixture/apps/mobile/lib/core/theme/"
if ! bash "$guard" --root "$fixture"; then
  echo "expected theme subtree to be excluded"
  exit 1
fi

cat > "$fixture/apps/mobile/lib/ui/zero_radius.dart" <<'DART'
final square = BorderRadius.circular(0);
final decimalSquare = BorderRadius.circular(0.0);
final leadingDecimalSquare = BorderRadius.circular(.0);
DART
if ! bash "$guard" --root "$fixture"; then
  echo "expected zero radius and no-match source to pass"
  exit 1
fi
if ! (cd "$fixture" && bash "$guard" --root "$fixture"); then
  echo "expected source scanning to work outside the caller's working directory"
  exit 1
fi

cat > "$fixture/apps/mobile/lib/ui/nonzero_fractional_radius.dart" <<'DART'
final rounded = BorderRadius.circular(.01);
final alsoRounded = BorderRadius.circular(0.01);
DART
set +e
output="$(bash "$guard" --root "$fixture" 2>&1)"
status=$?
set -e
if [[ $status -eq 0 ]] || ! grep -Fq 'nonzero_fractional_radius.dart:' <<< "$output"; then
  echo "expected a diagnostic for a nonzero fractional radius; got:"
  echo "$output"
  exit 1
fi

mkdir -p "$fixture/fakebin"
cat > "$fixture/fakebin/find" <<'SH'
#!/usr/bin/env bash
exit 42
SH
chmod +x "$fixture/fakebin/find"
set +e
output="$(PATH="$fixture/fakebin:$PATH" bash "$guard" --root "$fixture" 2>&1)"
status=$?
set -e
if [[ $status -eq 0 ]] || ! grep -Fq 'failed to enumerate Dart source files' <<< "$output"; then
  echo "expected enumeration failures to be reported; got:"
  echo "$output"
  exit 1
fi

mkdir -p "$fixture/fakegrep"
cat > "$fixture/fakegrep/grep" <<'SH'
#!/usr/bin/env bash
exit 2
SH
chmod +x "$fixture/fakegrep/grep"
set +e
output="$(PATH="$fixture/fakegrep:$PATH" bash "$guard" --root "$fixture" 2>&1)"
status=$?
set -e
if [[ $status -eq 0 ]] || ! grep -Fq 'failed to scan' <<< "$output"; then
  echo "expected grep failures to be reported; got:"
  echo "$output"
  exit 1
fi

echo "design token guard fixture tests passed"
