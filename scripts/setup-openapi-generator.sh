#!/bin/sh
# Downloads the pinned openapi-generator-cli jar into .tools/ with SHA-256
# verification (001/T018, research R11). Override OPENAPI_GENERATOR_URL for mirrors.
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

OPENAPI_GENERATOR_VERSION="${OPENAPI_GENERATOR_VERSION:-7.12.0}"
OPENAPI_GENERATOR_SHA256="${OPENAPI_GENERATOR_SHA256:-33e7dfa7a1f04d58405ee12ae19e2c6fc2a91497cf2e56fa68f1875a95cbf220}"
OPENAPI_GENERATOR_URL="${OPENAPI_GENERATOR_URL:-https://repo1.maven.org/maven2/org/openapitools/openapi-generator-cli/${OPENAPI_GENERATOR_VERSION}/openapi-generator-cli-${OPENAPI_GENERATOR_VERSION}.jar}"
TOOLS_DIR="${TOOLS_DIR:-$REPO_ROOT/.tools}"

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
		printf 'openapi-generator-cli %s is already present and verified at %s\n' "$OPENAPI_GENERATOR_VERSION" "$JAR"
		exit 0
	fi
	printf 'setup-openapi-generator: existing %s failed checksum (expected %s, got %s); re-downloading\n' "$JAR" "$OPENAPI_GENERATOR_SHA256" "$actual" >&2
	rm -f "$JAR"
fi

TMP="$JAR.tmp"
rm -f "$TMP"
trap 'rm -f "$TMP"' EXIT

printf 'Downloading openapi-generator-cli %s from %s\n' "$OPENAPI_GENERATOR_VERSION" "$OPENAPI_GENERATOR_URL"
curl -fsSL -o "$TMP" "$OPENAPI_GENERATOR_URL"

actual="$(sha256_file "$TMP")"
if [ "$actual" != "$OPENAPI_GENERATOR_SHA256" ]; then
	printf 'setup-openapi-generator: SHA-256 mismatch (expected %s, got %s)\n' "$OPENAPI_GENERATOR_SHA256" "$actual" >&2
	exit 1
fi

mv "$TMP" "$JAR"
printf 'Installed verified openapi-generator-cli %s at %s\n' "$OPENAPI_GENERATOR_VERSION" "$JAR"
