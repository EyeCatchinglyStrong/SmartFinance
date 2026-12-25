#!/bin/sh
# Downloads the pinned openapi-generator-cli jar into .tools/ with SHA-256
# verification (001/T018, research R11). Override OPENAPI_GENERATOR_URL for mirrors.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

OPENAPI_GENERATOR_VERSION="7.28.0"
OPENAPI_GENERATOR_SHA256="5790e99b92fb0d3c423aebe524222fbb7b835e7088bafcc4f241f93f73845b00"
OPENAPI_GENERATOR_URL="${OPENAPI_GENERATOR_URL:-https://repo1.maven.org/maven2/org/openapitools/openapi-generator-cli/${OPENAPI_GENERATOR_VERSION}/openapi-generator-cli-${OPENAPI_GENERATOR_VERSION}.jar}"
TOOLS_DIR="${TOOLS_DIR:-$REPO_ROOT/.tools}"

# Mobile generation passes its configuration version before downloading anything.
if [ "$#" -gt 0 ] && [ "$1" != "$OPENAPI_GENERATOR_VERSION" ]; then
	printf 'setup-openapi-generator: configuration pins %s, expected %s\n' "$1" "$OPENAPI_GENERATOR_VERSION" >&2
	exit 1
fi

JAR="$TOOLS_DIR/openapi-generator-cli-${OPENAPI_GENERATOR_VERSION}.jar"

sha256_file() {
	if command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$1" | awk '{print $1}'
	elif command -v shasum >/dev/null 2>&1; then
		shasum -a 256 "$1" | awk '{print $1}'
	else
		printf 'setup-openapi-generator: need sha256sum or shasum\n' >&2
		exit 1
	fi
}

mkdir -p "$TOOLS_DIR"

if [ -f "$JAR" ]; then
	actual="$(sha256_file "$JAR")"
	if [ "$actual" = "$OPENAPI_GENERATOR_SHA256" ]; then
		printf '%s\n' "$JAR"
		exit 0
	fi
	printf 'setup-openapi-generator: existing %s failed checksum (expected %s, got %s); re-downloading\n' "$JAR" "$OPENAPI_GENERATOR_SHA256" "$actual" >&2
	rm -f "$JAR"
fi

TMP="$(mktemp "$JAR.tmp.XXXXXX")"
trap 'rm -f "$TMP"' EXIT

printf 'Downloading openapi-generator-cli %s from %s\n' "$OPENAPI_GENERATOR_VERSION" "$OPENAPI_GENERATOR_URL" >&2
curl -fsSL -o "$TMP" "$OPENAPI_GENERATOR_URL"

actual="$(sha256_file "$TMP")"
if [ "$actual" != "$OPENAPI_GENERATOR_SHA256" ]; then
	printf 'setup-openapi-generator: SHA-256 mismatch (expected %s, got %s)\n' "$OPENAPI_GENERATOR_SHA256" "$actual" >&2
	exit 1
fi

mv "$TMP" "$JAR"
printf '%s\n' "$JAR"
