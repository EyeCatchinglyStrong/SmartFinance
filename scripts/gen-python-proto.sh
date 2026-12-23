#!/bin/sh
# Local buf plugin that generates the Python gRPC stubs (001/T055). Versions of
# grpcio-tools and mypy-protobuf are pinned by services/ai/uv.lock.
set -eu
dir="$(cd "$(dirname "$0")" && pwd)"
exec uv run --quiet --frozen --project "$dir/../services/ai" python "$dir/proto_python_plugin.py"
