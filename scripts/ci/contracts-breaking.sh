#!/usr/bin/env bash
# Fail when a change breaks a sealed contract (INV-10, 002 T018).
#
#   proto/                          buf breaking against the base branch
#   services/core/api/openapi.yaml  oasdiff breaking (errors only) against the base branch
#
# A contract that does not exist on the base branch yet is an initial version:
# there is nothing to break, so that check passes and says so.
#
# Run it from anywhere inside the repository. The base branch must be present as
# origin/<branch>; in CI fetch with full history (fetch-depth: 0).
#
# Environment:
#   BASE_BRANCH  branch to compare against (default: main)
#   PROTO_DIR    protobuf module directory (default: proto)
#   OPENAPI      OpenAPI file (default: services/core/api/openapi.yaml)
#   BUF, OASDIFF tool commands (default: buf, oasdiff)
#
# Exit codes: 0 no breaking change, 1 breaking change found, 2 cannot run
# (base branch or a needed tool is missing).
set -u

base_branch=${BASE_BRANCH:-main}
proto_dir=${PROTO_DIR:-proto}
openapi=${OPENAPI:-services/core/api/openapi.yaml}
buf=${BUF:-buf}
oasdiff=${OASDIFF:-oasdiff}
base_ref="origin/$base_branch"

root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "contracts-breaking: not inside a git repository" >&2; exit 2; }
cd "$root" || exit 2

if ! git rev-parse --verify --quiet "$base_ref^{commit}" >/dev/null; then
  echo "contracts-breaking: $base_ref not found. Fetch it first (git fetch origin $base_branch), with full history in CI." >&2
  exit 2
fi

status=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- protobuf ---------------------------------------------------------------
if git cat-file -e "$base_ref:$proto_dir/buf.yaml" 2>/dev/null; then
  if ! command -v "$buf" >/dev/null 2>&1; then
    echo "contracts-breaking: $buf not found (install buf, see .tool-versions)" >&2
    exit 2
  fi
  echo "==> buf breaking $proto_dir against $base_ref"
  if ! "$buf" breaking "$proto_dir" --against ".git#branch=$base_branch,subdir=$proto_dir"; then
    echo "contracts-breaking: breaking protobuf change" >&2
    status=1
  fi
else
  echo "==> $proto_dir: initial version (not on $base_ref), nothing to compare"
fi

# --- OpenAPI ----------------------------------------------------------------
if git cat-file -e "$base_ref:$openapi" 2>/dev/null; then
  if ! command -v "$oasdiff" >/dev/null 2>&1; then
    echo "contracts-breaking: $oasdiff not found (install oasdiff)" >&2
    exit 2
  fi
  git show "$base_ref:$openapi" > "$tmp/base-openapi.yaml"
  echo "==> oasdiff breaking $openapi against $base_ref"
  if ! "$oasdiff" breaking --fail-on ERR "$tmp/base-openapi.yaml" "$openapi"; then
    echo "contracts-breaking: breaking OpenAPI change" >&2
    status=1
  fi
else
  echo "==> $openapi: initial version (not on $base_ref), nothing to compare"
fi

exit "$status"
