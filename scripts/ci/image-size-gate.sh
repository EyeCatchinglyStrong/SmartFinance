#!/usr/bin/env bash
# Fail when an image's compressed size exceeds a limit (002 T040, FR-042).
#
# Usage: image-size-gate.sh <image-ref> <max-mb>
#
# The size is the sum of the compressed layer sizes in the image manifest, as
# stored in the registry. MB means decimal megabytes (1,000,000 bytes). The
# manifest comes from `docker buildx imagetools inspect`, so the image must
# already be pushed or otherwise resolvable by buildx, and must be a
# single-platform image: a multi-platform index has no layers and is an error.
#
# Prints one Markdown table row on stdout (also on failure) for the job summary:
#   | <image-ref> | <size> MB | <max> MB | pass|fail |
# The workflow prints the table header once. Exits 1 when over the limit, 2 on
# bad usage, and 1 when the size cannot be determined.
set -euo pipefail

usage() {
  echo "usage: image-size-gate.sh <image-ref> <max-mb>" >&2
  exit 2
}

[ "$#" -eq 2 ] || usage
image=$1
max_mb=$2

case "$max_mb" in
  '' | *[!0-9]*) echo "image-size-gate: max-mb must be a positive integer, got '$max_mb'" >&2; exit 2 ;;
esac
if [ "$max_mb" -le 0 ]; then
  echo "image-size-gate: max-mb must be a positive integer, got '$max_mb'" >&2
  exit 2
fi

manifest=$(docker buildx imagetools inspect --format '{{json .Manifest}}' "$image") || {
  echo "image-size-gate: could not inspect $image" >&2
  exit 1
}

bytes=$(printf '%s' "$manifest" | jq -e '[.layers[].size] | if length == 0 then error("no layers") else add end') || {
  echo "image-size-gate: no layers in the manifest for $image (is it a multi-platform index?)" >&2
  exit 1
}

limit_bytes=$((max_mb * 1000000))
size_mb=$(awk -v b="$bytes" 'BEGIN { printf "%.2f", b / 1000000 }')

if [ "$bytes" -gt "$limit_bytes" ]; then
  result=fail
else
  result=pass
fi

printf '| %s | %s MB | %s MB | %s |\n' "$image" "$size_mb" "$max_mb" "$result"

if [ "$result" = fail ]; then
  echo "image-size-gate: $image is $size_mb MB compressed, over the $max_mb MB limit" >&2
  exit 1
fi
