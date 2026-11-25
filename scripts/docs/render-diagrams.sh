#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export REPO_ROOT

DATA_MODEL_MD="${REPO_ROOT}/docs/architecture/data-model.md"
IMG_DIR="${REPO_ROOT}/docs/architecture/img"

mkdir -p "${IMG_DIR}"

python3 - << 'EOF'
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

repo_root = Path(os.environ.get("REPO_ROOT") or Path(__file__).resolve().parents[2])
data_model_md = repo_root / "docs" / "architecture" / "data-model.md"
img_dir = repo_root / "docs" / "architecture" / "img"

if not data_model_md.exists():
    sys.exit(f"Data model doc not found: {data_model_md}")

content = data_model_md.read_text(encoding="utf-8")
blocks = re.findall(r"```mermaid\n(.*?)```", content, re.DOTALL)

if len(blocks) != 3:
    sys.exit(f"Expected 3 mermaid blocks in {data_model_md}, found {len(blocks)}")

targets = [
    ("data-model-device.png", blocks[0]),
    ("data-model-core.png", blocks[1]),
    ("data-model-ai.png", blocks[2]),
]

with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as cfg_file:
    cfg_file.write('{"args": ["--no-sandbox", "--disable-setuid-sandbox"]}')
    cfg_path = cfg_file.name

try:
    for filename, block in targets:
        out_path = img_dir / filename
        with tempfile.NamedTemporaryFile("w", suffix=".mmd", delete=False) as mmd_file:
            mmd_file.write(block)
            mmd_path = mmd_file.name

        try:
            print(f"Rendering {filename} via @mermaid-js/mermaid-cli@11...")
            cmd = [
                "npx",
                "--yes",
                "@mermaid-js/mermaid-cli@11",
                "-i",
                mmd_path,
                "-o",
                str(out_path),
                "-p",
                cfg_path,
            ]
            res = subprocess.run(cmd, capture_output=True, text=True, check=False)
            if res.returncode != 0:
                print(f"Error rendering {filename}:\n{res.stderr}", file=sys.stderr)
                sys.exit(res.returncode)
            print(f"Rendered {filename} ({out_path.stat().st_size} bytes)")
        finally:
            if os.path.exists(mmd_path):
                os.remove(mmd_path)
finally:
    if os.path.exists(cfg_path):
        os.remove(cfg_path)
EOF
