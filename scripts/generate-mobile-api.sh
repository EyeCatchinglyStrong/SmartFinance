#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

GENERATOR_VERSION="7.28.0"
GENERATOR_SHA256="5790e99b92fb0d3c423aebe524222fbb7b835e7088bafcc4f241f93f73845b00"

OPENAPITOOLS_CONFIG="${REPO_ROOT}/apps/mobile/openapitools.json"
OPENAPITOOLS_DIR="$(dirname "${OPENAPITOOLS_CONFIG}")"
TOOLS_DIR="${REPO_ROOT}/.tools"
JAR_PATH="${TOOLS_DIR}/openapi-generator-cli-${GENERATOR_VERSION}.jar"
DEFAULT_URL="https://repo1.maven.org/maven2/org/openapitools/openapi-generator-cli/${GENERATOR_VERSION}/openapi-generator-cli-${GENERATOR_VERSION}.jar"
JAR_URL="${OPENAPI_GENERATOR_URL:-${DEFAULT_URL}}"

if [[ ! -f "${OPENAPITOOLS_CONFIG}" ]]; then
  echo "error: openapitools.json not found at ${OPENAPITOOLS_CONFIG}" >&2
  exit 1
fi

if ! command -v dart >/dev/null 2>&1; then
  echo "error: dart is required to parse ${OPENAPITOOLS_CONFIG} and run build_runner." >&2
  exit 1
fi

TMP_CONFIG_PARSER="$(mktemp "${TMPDIR:-/tmp}/parse_openapitools.XXXXXX.dart")"
trap 'rm -f "${TMP_CONFIG_PARSER}"' EXIT
cat > "${TMP_CONFIG_PARSER}" <<'EOF'
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final root = jsonDecode(File(args[0]).readAsStringSync()) as Map<String, dynamic>;
  final cli = root['generator-cli'] as Map<String, dynamic>;
  final version = cli['version'] as String;
  final generators = cli['generators'] as Map<String, dynamic>;
  final gen = generators['smartfinance-api'] as Map<String, dynamic>;
  final props = (gen['additionalProperties'] as Map<String, dynamic>)
      .entries
      .map((e) => '${e.key}=${e.value}')
      .join(',');
  for (final line in [
    version,
    gen['generatorName'] as String,
    gen['inputSpec'] as String,
    gen['output'] as String,
    '${gen['skipValidateSpec'] == true}',
    props,
  ]) {
    if (line.contains('\n') || line.contains('\r')) {
      stderr.writeln('error: unexpected newline in openapitools.json value');
      exit(1);
    }
    stdout.writeln(line);
  }
}
EOF

{
  read -r CONFIG_VERSION
  read -r GENERATOR_NAME
  read -r INPUT_SPEC_REL
  read -r OUTPUT_REL
  read -r SKIP_VALIDATE_SPEC
  read -r ADDITIONAL_PROPERTIES
} < <(dart run "${TMP_CONFIG_PARSER}" "${OPENAPITOOLS_CONFIG}" | tr -d '\r')
rm -f "${TMP_CONFIG_PARSER}"
trap - EXIT

if [[ "${CONFIG_VERSION}" != "${GENERATOR_VERSION}" ]]; then
  echo "error: ${OPENAPITOOLS_CONFIG} pins version '${CONFIG_VERSION}', expected '${GENERATOR_VERSION}'" >&2
  exit 1
fi

SPEC_PATH="$(cd "${OPENAPITOOLS_DIR}/$(dirname "${INPUT_SPEC_REL}")" && pwd)/$(basename "${INPUT_SPEC_REL}")"
OUT_PARENT_REL="$(dirname "${OUTPUT_REL}")"
mkdir -p "${OPENAPITOOLS_DIR}/${OUT_PARENT_REL}"
OUT_DIR="$(cd "${OPENAPITOOLS_DIR}/${OUT_PARENT_REL}" && pwd)/$(basename "${OUTPUT_REL}")"

if [[ ! -f "${SPEC_PATH}" ]]; then
  echo "error: OpenAPI spec not found at ${SPEC_PATH}" >&2
  exit 1
fi

resolve_java() {
  if [[ -n "${JAVA_BIN:-}" ]]; then
    echo "${JAVA_BIN}"
    return 0
  fi
  if [[ -n "${JAVA_HOME:-}" ]]; then
    if [[ -x "${JAVA_HOME}/bin/java" ]]; then
      echo "${JAVA_HOME}/bin/java"
      return 0
    fi
    if [[ -x "${JAVA_HOME}/bin/java.exe" ]]; then
      echo "${JAVA_HOME}/bin/java.exe"
      return 0
    fi
  fi
  if command -v java >/dev/null 2>&1; then
    command -v java
    return 0
  fi
  echo "error: Java runtime not found. Set JAVA_HOME or JAVA_BIN to a JDK >= 17 installation." >&2
  exit 1
}

compute_sha256() {
  local file="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "${file}" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "${file}" | awk '{print $1}'
  else
    echo "error: neither sha256sum nor shasum is available to verify ${file}" >&2
    exit 1
  fi
}

JAVA_CMD="$(resolve_java)"
JAVA_VERSION_RAW="$("${JAVA_CMD}" -version 2>&1 | head -n 1)"
JAVA_VERSION_TOKEN="$(echo "${JAVA_VERSION_RAW}" | sed -E 's/^[^"]*"([^"]+)".*$/\1/')"
JAVA_MAJOR="${JAVA_VERSION_TOKEN%%.*}"
if [[ "${JAVA_MAJOR}" == "1" ]]; then
  JAVA_REST="${JAVA_VERSION_TOKEN#1.}"
  JAVA_MAJOR="${JAVA_REST%%.*}"
fi

if ! [[ "${JAVA_MAJOR}" =~ ^[0-9]+$ ]] || (( JAVA_MAJOR < 17 )); then
  echo "error: OpenAPI Generator ${GENERATOR_VERSION} requires Java >= 17, but '${JAVA_CMD}' reported: ${JAVA_VERSION_RAW}" >&2
  echo "hint: Set JAVA_HOME or JAVA_BIN to JDK 17+ (e.g. D:/android/android/jbr on Windows)." >&2
  exit 1
fi

mkdir -p "${TOOLS_DIR}"
if [[ ! -f "${JAR_PATH}" ]]; then
  echo "Downloading OpenAPI Generator CLI ${GENERATOR_VERSION} from ${JAR_URL}..."
  TMP_JAR="${JAR_PATH}.tmp.$$"
  trap 'rm -f "${TMP_JAR}"' EXIT
  curl -fsSL "${JAR_URL}" -o "${TMP_JAR}"
  mv "${TMP_JAR}" "${JAR_PATH}"
  trap - EXIT
fi

ACTUAL_SHA256="$(compute_sha256 "${JAR_PATH}")"
if [[ "${ACTUAL_SHA256}" != "${GENERATOR_SHA256}" ]]; then
  echo "error: SHA-256 checksum mismatch for ${JAR_PATH}" >&2
  echo "  expected: ${GENERATOR_SHA256}" >&2
  echo "  actual:   ${ACTUAL_SHA256}" >&2
  echo "Refusing to execute unverified JAR." >&2
  exit 1
fi

# Generate into a clean package so stale build_runner state cannot affect output.
if [[ -d "${OUT_DIR}" ]]; then
  find "${OUT_DIR}" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
fi

# Note: services/core/api/openapi.yaml is OpenAPI 3.1.0 with info.license.name=Proprietary
# (without license.identifier). --skip-validate-spec bypasses that non-fatal Swagger Parser check
# without modifying the sealed contract.
GENERATOR_ARGS=(
  -g "${GENERATOR_NAME}"
  -i "${SPEC_PATH}"
  -o "${OUT_DIR}"
)
if [[ "${SKIP_VALIDATE_SPEC}" == "true" ]]; then
  GENERATOR_ARGS+=(--skip-validate-spec)
fi
GENERATOR_ARGS+=(--additional-properties="${ADDITIONAL_PROPERTIES}")

"${JAVA_CMD}" -jar "${JAR_PATH}" generate "${GENERATOR_ARGS[@]}"

# Work around OpenAPI Generator dart-dio built_value bug for inline object schemas that
# define both properties and additionalProperties (Readiness.checks -> ReadinessChecks):
# ReadinessBuilder.checks is a ReadinessChecksBuilder, so it must use .replace(valueDes).
READINESS_FILE="${OUT_DIR}/lib/src/model/readiness.dart"
if [[ -f "${READINESS_FILE}" ]] && grep -q 'result\.checks = valueDes;' "${READINESS_FILE}"; then
  sed -i.bak 's/result\.checks = valueDes;/result.checks.replace(valueDes);/' "${READINESS_FILE}"
  rm -f "${READINESS_FILE}.bak"
fi

# Preserve additionalProperties on the inline Readiness.checks schema.
READINESS_HASH="$(tr -d '\r' < "${OUT_DIR}/lib/src/model/readiness_checks.dart" | compute_sha256 /dev/stdin)"
if [[ "${READINESS_HASH}" != "951742efa892ca904ef3a3d7feb130b21f493573ac698f2a8ff96abdd31d371e" ]]; then
  echo "error: generated ReadinessChecks changed; review the additionalProperties template." >&2
  exit 1
fi
cp "${SCRIPT_DIR}/mobile-api/readiness_checks.dart" "${OUT_DIR}/lib/src/model/readiness_checks.dart"
cp "${SCRIPT_DIR}/mobile-api/pubspec.yaml" "${OUT_DIR}/pubspec.yaml"
cp "${SCRIPT_DIR}/mobile-api/pubspec.lock" "${OUT_DIR}/pubspec.lock"
(
  cd "${OUT_DIR}"
  flutter pub get --enforce-lockfile
  dart run build_runner build
)
# Remove generator trailing whitespace deterministically.
dart "${SCRIPT_DIR}/mobile-api/normalize.dart" "${OUT_DIR}"
