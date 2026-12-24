#!/usr/bin/env bash
set -euo pipefail

if [ -f Makefile ] && command -v make >/dev/null 2>&1; then
  make setup || true
fi
