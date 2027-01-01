#!/usr/bin/env bash
# `make generate` must be deterministic and match what is committed (001/T053):
# run it twice and check that no generated path differs from git after either run.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

mapfile -t paths < <(make -s print-generated-paths)

for run in 1 2; do
	make -s generate
	changed=$(git status --porcelain -- "${paths[@]}")
	if [ -n "$changed" ]; then
		echo "FAIL: run ${run} of 'make generate' left changes:" >&2
		echo "$changed" >&2
		exit 1
	fi
done

echo "PASS: 'make generate' leaves no diff"
