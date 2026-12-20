#!/bin/sh
# Verifies local tool versions against .tool-versions (001/T016, FR-003).
# POSIX sh so it runs before bash/mise/etc. are guaranteed.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TOOL_VERSIONS="${TOOL_VERSIONS:-$REPO_ROOT/.tool-versions}"

if [ ! -f "$TOOL_VERSIONS" ]; then
	printf 'check-toolchain: missing %s\n' "$TOOL_VERSIONS" >&2
	exit 1
fi

# Strip non-numeric prefixes/suffixes so pins like 3.50.1-stable or temurin-21
# compare cleanly as dotted integers.
normalize_pinned() {
	printf '%s\n' "$1" | sed -n 's/^[^0-9]*\([0-9][0-9.]*\).*$/\1/p'
}

extract_semver() {
	printf '%s\n' "$1" | head -n 1 | sed -n 's/^[^0-9]*\([0-9][0-9]*\(\.[0-9][0-9]*\)*\).*$/\1/p'
}

# Return 0 if $1 >= $2 using dotted integer comparison.
ver_ge() {
	awk -v a="$1" -v b="$2" 'BEGIN {
		na = split(a, pa, ".")
		nb = split(b, pb, ".")
		n = na > nb ? na : nb
		for (i = 1; i <= n; i++) {
			va = (i <= na ? pa[i] + 0 : 0)
			vb = (i <= nb ? pb[i] + 0 : 0)
			if (va > vb) exit 0
			if (va < vb) exit 1
		}
		exit 0
	}'
}

ERRORS=0

check_version() {
	label="$1"
	required="$2"
	found="$3"
	if [ -z "$found" ]; then
		printf 'need %s >= %s\n' "$label" "$required" >&2
		ERRORS=$((ERRORS + 1))
		return
	fi
	if ! ver_ge "$found" "$required"; then
		printf 'need %s >= %s, found %s\n' "$label" "$required" "$found" >&2
		ERRORS=$((ERRORS + 1))
	fi
}

while read -r tool raw_version _rest; do
	case "$tool" in
	"" | \#*) continue ;;
	esac
	required="$(normalize_pinned "$raw_version")"
	if [ -z "$required" ]; then
		continue
	fi

	case "$tool" in
	golang | go)
		if ! command -v go >/dev/null 2>&1; then
			check_version "go" "$required" ""
		else
			out="$(go version 2>&1 || true)"
			found="$(printf '%s\n' "$out" | sed -n 's/.*go\([0-9][0-9.]*\).*/\1/p' | head -n 1)"
			check_version "go" "$required" "$found"
		fi
		;;
	python)
		if command -v python3.12 >/dev/null 2>&1; then
			out="$(python3.12 --version 2>&1 || true)"
			found="$(extract_semver "$out")"
			check_version "python3.12" "$required" "$found"
		elif command -v uv >/dev/null 2>&1 && py_bin="$(uv python find 3.12 2>/dev/null)" && [ -n "$py_bin" ]; then
			out="$("$py_bin" --version 2>&1 || true)"
			found="$(extract_semver "$out")"
			check_version "python3.12" "$required" "$found"
		else
			check_version "python3.12" "$required" ""
		fi
		;;
	flutter)
		if ! command -v flutter >/dev/null 2>&1; then
			check_version "flutter" "$required" ""
		else
			out="$(flutter --version 2>&1 || true)"
			found="$(extract_semver "$out")"
			check_version "flutter" "$required" "$found"
		fi
		;;
	buf)
		if ! command -v buf >/dev/null 2>&1; then
			check_version "buf" "$required" ""
		else
			out="$(buf --version 2>&1 || true)"
			found="$(extract_semver "$out")"
			check_version "buf" "$required" "$found"
		fi
		;;
	golangci-lint)
		if ! command -v golangci-lint >/dev/null 2>&1; then
			check_version "golangci-lint" "$required" ""
		else
			out="$(golangci-lint --version 2>&1 || true)"
			found="$(extract_semver "$out")"
			check_version "golangci-lint" "$required" "$found"
		fi
		;;
	java)
		if ! command -v java >/dev/null 2>&1; then
			check_version "java" "$required" ""
		else
			out="$(java -version 2>&1 || true)"
			found="$(extract_semver "$out")"
			check_version "java" "$required" "$found"
		fi
		;;
	uv)
		if ! command -v uv >/dev/null 2>&1; then
			check_version "uv" "$required" ""
		else
			out="$(uv --version 2>&1 || true)"
			found="$(extract_semver "$out")"
			check_version "uv" "$required" "$found"
		fi
		;;
	*)
		# Ignore unknown tools in .tool-versions so adding pins does not break older scripts.
		;;
	esac
done <"$TOOL_VERSIONS"

if [ "$ERRORS" -ne 0 ]; then
	exit 1
fi
exit 0
