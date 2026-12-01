#!/usr/bin/env bash
set -euo pipefail

if [[ ! -f /workspace/patches/baseline ]]; then
    echo "error: /workspace does not contain the patches submodule" >&2
    exit 1
fi

cd /workspace
export ARCH="${ARCH:-arm}"
export CROSS_COMPILE="${CROSS_COMPILE:-arm-linux-gnueabihf-}"
export CCACHE_DIR="${CCACHE_DIR:-/workspace/.cache/ccache}"
export CCACHE_BASEDIR="${CCACHE_BASEDIR:-/workspace}"
mkdir -p "$CCACHE_DIR"
exec "$@"
