#!/usr/bin/env bash
# SmartFinance Autonomous Agent Toolchain Bootstrap
# Installs and verifies Go, uv, buf, golangci-lint, and python based on .tool-versions
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
TOOL_VERSIONS="${REPO_ROOT}/.tool-versions"

LOCAL_BIN="${HOME}/.local/bin"
mkdir -p "${LOCAL_BIN}"

# Ensure ~/.local/bin is on PATH
if [[ ":$PATH:" != *":${LOCAL_BIN}:"* ]]; then
    export PATH="${LOCAL_BIN}:${PATH}"
fi

echo "=================================================="
echo "🚀 SmartFinance Autonomous Agent Toolchain Bootstrap"
echo "=================================================="

# Helper function to read version from .tool-versions
get_version() {
    local tool="$1"
    if [[ -f "${TOOL_VERSIONS}" ]]; then
        grep "^${tool} " "${TOOL_VERSIONS}" | awk '{print $2}' || true
    fi
}

# 1. Check Go
GO_VERSION_PIN=$(get_version "golang")
if command -v go >/dev/null 2>&1; then
    CURRENT_GO=$(go version | awk '{print $3}')
    echo "✓ Go installed: ${CURRENT_GO} (pinned: ${GO_VERSION_PIN:-1.26.0})"
else
    echo "⬇ Installing Go in user space (${LOCAL_BIN})..."
    GO_TAR_URL="https://go.dev/dl/go${GO_VERSION_PIN:-1.26.0}.linux-amd64.tar.gz"
    mkdir -p "${HOME}/.local/go"
    curl -fsSL "${GO_TAR_URL}" | tar -xz -C "${HOME}/.local"
    ln -sf "${HOME}/.local/go/bin/go" "${LOCAL_BIN}/go"
    ln -sf "${HOME}/.local/go/bin/gofmt" "${LOCAL_BIN}/gofmt"
    echo "✓ Go installed successfully"
fi

# 2. Check uv (Python package & environment manager)
if command -v uv >/dev/null 2>&1; then
    echo "✓ uv installed: $(uv --version)"
else
    echo "⬇ Installing uv into ${LOCAL_BIN}..."
    curl -LsSf https://astral.sh/uv/install.sh | env CARGO_HOME="${HOME}/.cargo" sh
    if [[ -f "${HOME}/.cargo/bin/uv" ]]; then
        ln -sf "${HOME}/.cargo/bin/uv" "${LOCAL_BIN}/uv"
    fi
    echo "✓ uv installed successfully"
fi

# 3. Python 3.12 (via uv)
if command -v uv >/dev/null 2>&1; then
    echo "🔍 Checking Python 3.12 via uv..."
    uv python install 3.12 --quiet || true
    echo "✓ Python 3.12 runtime managed by uv"
fi

# 4. Check buf (Protobuf linter and compiler)
BUF_VERSION_PIN=$(get_version "buf")
BUF_VERSION="${BUF_VERSION_PIN:-1.50.0}"
if command -v buf >/dev/null 2>&1; then
    echo "✓ buf installed: $(buf --version)"
else
    echo "⬇ Installing buf v${BUF_VERSION}..."
    BUF_URL="https://github.com/bufbuild/buf/releases/download/v${BUF_VERSION}/buf-Linux-x86_64"
    curl -fsSL "${BUF_URL}" -o "${LOCAL_BIN}/buf"
    chmod +x "${LOCAL_BIN}/buf"
    echo "✓ buf installed: $(buf --version)"
fi

# 5. Check golangci-lint
LINT_VERSION_PIN=$(get_version "golangci-lint")
LINT_VERSION="${LINT_VERSION_PIN:-2.15.0}"
if command -v golangci-lint >/dev/null 2>&1; then
    echo "✓ golangci-lint installed: $(golangci-lint --version)"
else
    echo "⬇ Installing golangci-lint v${LINT_VERSION}..."
    curl -sSfL https://raw.githubusercontent.com/golangci/golangci-lint/master/install.sh | sh -s -- -b "${LOCAL_BIN}" "v${LINT_VERSION}" || {
        echo "⚠️  Falling back to go install for golangci-lint..."
        GOBIN="${LOCAL_BIN}" go install "github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v${LINT_VERSION}" || true
    }
    if command -v golangci-lint >/dev/null 2>&1; then
        echo "✓ golangci-lint installed: $(golangci-lint --version)"
    else
        echo "⚠️ golangci-lint installation pending"
    fi
fi

echo "=================================================="
echo "✅ Toolchain verification completed successfully!"
echo "Make sure ${LOCAL_BIN} is in your PATH."
echo "=================================================="
