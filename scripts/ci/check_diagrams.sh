#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ARCH_DIR="${REPO_ROOT}/docs/architecture"
C4_DSL="${ARCH_DIR}/c4/workspace.dsl"
C4_EXPORTS="${ARCH_DIR}/c4/exports"
MERMAID_IMAGE="${MERMAID_CLI_IMAGE:-minlag/mermaid-cli:11.4.2}"
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

cat > "${TMP_DIR}/puppeteer-config.json" <<'JSON'
{"args": ["--no-sandbox", "--disable-setuid-sandbox"]}
JSON

export ARCH_DIR TMP_DIR
python3 - <<'PY'
import glob
import os
import re
import sys
from pathlib import Path

arch_dir = Path(os.environ["ARCH_DIR"])
tmp_dir = Path(os.environ["TMP_DIR"])
count = 0

for md_path in sorted(arch_dir.glob("*.md")):
    content = md_path.read_text(encoding="utf-8")
    blocks = re.findall(r"```mermaid\n(.*?)```", content, re.DOTALL)
    for idx, block in enumerate(blocks, start=1):
        out_mmd = tmp_dir / f"{md_path.stem}_{idx:02d}.mmd"
        out_mmd.write_text(block, encoding="utf-8")
        count += 1

if count == 0:
    print("No Mermaid blocks found in docs/architecture/*.md", file=sys.stderr)
    sys.exit(1)

print(f"Extracted {count} Mermaid blocks from docs/architecture/*.md")
PY

use_docker=false
if [ "${CHECK_DIAGRAMS_USE_DOCKER:-auto}" = "true" ]; then
  use_docker=true
elif [ "${CHECK_DIAGRAMS_USE_DOCKER:-auto}" = "auto" ] && command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  use_docker=true
fi

chmod 777 "${TMP_DIR}"
if [ "${use_docker}" = true ]; then
  docker run --rm \
    --entrypoint sh \
    -v "${TMP_DIR}:/data" \
    "${MERMAID_IMAGE}" \
    -c 'set -e; for bin in /usr/bin/chromium-browser /usr/bin/chromium /usr/bin/google-chrome; do if [ -x "$bin" ]; then export PUPPETEER_EXECUTABLE_PATH="$bin"; break; fi; done; for mmd in /data/*.mmd; do base="$(basename "$mmd" .mmd)"; svg="/data/${base}.svg"; /home/mermaidcli/node_modules/.bin/mmdc -i "$mmd" -o "$svg" -p /data/puppeteer-config.json; test -s "$svg"; echo "OK: ${base}.mmd rendered"; done'
else
  for mmd in "${TMP_DIR}"/*.mmd; do
    base="$(basename "${mmd}" .mmd)"
    svg="${TMP_DIR}/${base}.svg"
    npx --yes @mermaid-js/mermaid-cli@11 \
      -i "${mmd}" \
      -o "${svg}" \
      -p "${TMP_DIR}/puppeteer-config.json"
    if [ ! -s "${svg}" ]; then
      echo "Rendered SVG missing or empty for ${base}.mmd" >&2
      exit 1
    fi
    echo "OK: ${base}.mmd rendered"
  done
fi

if [ -f "${C4_DSL}" ]; then
  if [ -d "${C4_EXPORTS}" ] && [ -n "$(ls -A "${C4_EXPORTS}")" ]; then
    dsl_ts="$(git -C "${REPO_ROOT}" log -1 --format=%ct -- "${C4_DSL}" 2>/dev/null || echo 0)"
    exports_ts="$(git -C "${REPO_ROOT}" log -1 --format=%ct -- "${C4_EXPORTS}" 2>/dev/null || echo 0)"
    if [ "${dsl_ts}" -gt 0 ] && [ "${exports_ts}" -gt 0 ] && [ "${exports_ts}" -lt "${dsl_ts}" ]; then
      echo "ERROR: ${C4_EXPORTS} (commit ts ${exports_ts}) is older than ${C4_DSL} (commit ts ${dsl_ts}). Re-export C4 diagrams." >&2
      exit 1
    fi
    echo "OK: C4 exports are up-to-date with workspace.dsl"
  elif [ "${REQUIRE_C4_EXPORTS:-0}" = "1" ]; then
    echo "ERROR: ${C4_EXPORTS} is missing or empty while ${C4_DSL} exists." >&2
    exit 1
  else
    echo "WARN: ${C4_EXPORTS} not yet populated; skipping C4 export freshness check."
  fi
fi
