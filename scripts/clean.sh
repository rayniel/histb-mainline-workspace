#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
case "${1:-}" in
    build)
        rm -rf "$ROOT/out/arm"
        ;;
    ccache)
        rm -rf "$ROOT/.cache/ccache"
        ;;
    all)
        echo "error: use explicit 'build', 'ccache', or remove linux/.cache manually" >&2
        exit 1
        ;;
    *)
        echo "usage: $0 build|ccache" >&2
        exit 2
        ;;
esac
