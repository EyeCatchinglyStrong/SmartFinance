#!/bin/sh
# POSIX sh test for scripts/check-toolchain.sh (001/T015).
# Exercises fake tool binaries on an isolated PATH so host tools never leak in.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="${CHECK_TOOLCHAIN_SCRIPT:-$REPO_ROOT/scripts/check-toolchain.sh}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

CLEAN_BIN="$TMP_DIR/clean-bin"
FAKE_BIN="$TMP_DIR/fake-bin"
FIXTURE_TV="$TMP_DIR/.tool-versions"
mkdir -p "$CLEAN_BIN" "$FAKE_BIN"

for util in sh awk sed grep tr head cut cat env dirname basename printf test "["; do
	if util_path="$(command -v "$util" 2>/dev/null)" && [ -n "$util_path" ]; then
		case "$util_path" in
		/*) ln -sf "$util_path" "$CLEAN_BIN/$util" ;;
		esac
	fi
done

cat >"$FIXTURE_TV" <<'EOF'
golang 1.26.0
python 3.12.9
flutter 3.50.1-stable
buf 1.50.0
golangci-lint 2.15.0
java temurin-21
uv 0.13.1
EOF

write_stub() {
	name="$1"
	body="$2"
	cat >"$FAKE_BIN/$name" <<EOF
#!/bin/sh
$body
EOF
	chmod +x "$FAKE_BIN/$name"
}

make_fake_tools() {
	rm -f "$FAKE_BIN"/*
	write_stub go 'printf "go version go1.26.0 linux/amd64\n"'
	write_stub python3.12 'printf "Python 3.12.9\n"'
	write_stub flutter 'printf "Flutter 3.50.1 • channel stable\n"'
	write_stub buf 'printf "1.50.0\n"'
	write_stub golangci-lint 'printf "golangci-lint has version 2.15.0 built with go1.26.0\n"'
	write_stub java 'printf "openjdk version \"21.0.5\" 2026-10-15\n" >&2'
	write_stub uv 'printf "uv 0.13.1\n"'
}

FAILURES=0

run_check() {
	TOOL_VERSIONS="$FIXTURE_TV" PATH="$FAKE_BIN:$CLEAN_BIN" sh "$SCRIPT"
}

assert_pass() {
	label="$1"
	set +e
	output="$(run_check 2>&1)"
	status=$?
	set -e
	if [ "$status" -ne 0 ]; then
		printf 'FAIL [%s]: expected exit 0, got %d\n%s\n' "$label" "$status" "$output"
		FAILURES=$((FAILURES + 1))
	else
		printf 'PASS [%s]\n' "$label"
	fi
}

assert_fail_contains() {
	label="$1"
	expected="$2"
	set +e
	output="$(run_check 2>&1)"
	status=$?
	set -e
	if [ "$status" -eq 0 ]; then
		printf 'FAIL [%s]: expected non-zero exit, got 0\n%s\n' "$label" "$output"
		FAILURES=$((FAILURES + 1))
		return
	fi
	case "$output" in
	*"$expected"*)
		printf 'PASS [%s]\n' "$label"
		;;
	*)
		printf "FAIL [%s]: expected output containing '%s', got:\n%s\n" "$label" "$expected" "$output"
		FAILURES=$((FAILURES + 1))
		;;
	esac
}

# 1. All tools present at pinned versions -> exit 0
make_fake_tools
assert_pass "all tools at pinned versions"

# 2. Newer tool versions present -> exit 0
make_fake_tools
write_stub go 'printf "go version go1.27.4 linux/amd64\n"'
write_stub uv 'printf "uv 0.14.0\n"'
assert_pass "newer versions accepted"

# 3. Missing tool -> non-zero with "need <tool> >= <version>"
make_fake_tools
rm -f "$FAKE_BIN/buf"
assert_fail_contains "missing buf" "need buf >= 1.50.0"

# 4. Older tool version -> non-zero with "need <tool> >= <version>, found <found>"
make_fake_tools
write_stub go 'printf "go version go1.23.1 linux/amd64\n"'
assert_fail_contains "older go version" "need go >= 1.26.0, found 1.23.1"

if [ "$FAILURES" -ne 0 ]; then
	printf '%d assertion(s) failed\n' "$FAILURES" >&2
	exit 1
fi
printf 'All check-toolchain tests passed.\n'
