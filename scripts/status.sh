#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
printf '%-16s %s\n' "source" "$(du -sh "$ROOT/linux" 2>/dev/null | awk '{print $1}' || echo missing)"
printf '%-16s %s\n' "build output" "$(du -sh "$ROOT/out" 2>/dev/null | awk '{print $1}' || echo missing)"
printf '%-16s %s\n' "source cache" "$(du -sh "$ROOT/.cache/linux.git" 2>/dev/null | awk '{print $1}' || echo missing)"
printf '%-16s %s\n' "ccache" "$(du -sh "$ROOT/.cache/ccache" 2>/dev/null | awk '{print $1}' || echo empty)"

if [[ -f "$ROOT/linux/.pc/applied-patches" ]]; then
    printf '%-16s %s\n' "applied patches" "$(wc -l < "$ROOT/linux/.pc/applied-patches")"
fi
if [[ -f "$ROOT/out/arm/.config" ]]; then
    printf '%-16s %s\n' "kernel config" "present"
fi

if command -v ccache >/dev/null 2>&1; then
    CCACHE_DIR="$ROOT/.cache/ccache" ccache -s
fi
