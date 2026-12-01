#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SOURCE="$ROOT/linux"
OUTPUT="$ROOT/out/arm"
CONFIG=${CONFIG:-multi_v7_defconfig}
CONFIG_FRAGMENT=${CONFIG_FRAGMENT:-}
JOBS=${JOBS:-$(nproc)}

if [[ ! -f "$SOURCE/Makefile" ]]; then
    echo "error: Linux source is missing; run scripts/prepare.sh first" >&2
    exit 1
fi

mkdir -p "$OUTPUT"
if [[ ! -f "$OUTPUT/.config" ]]; then
    make -C "$SOURCE" ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- \
        O="$OUTPUT" "$CONFIG"
    if [[ -n "$CONFIG_FRAGMENT" ]]; then
        if [[ "$CONFIG_FRAGMENT" != /* ]]; then
            CONFIG_FRAGMENT="$ROOT/$CONFIG_FRAGMENT"
        fi
        "$SOURCE/scripts/kconfig/merge_config.sh" -m -O "$OUTPUT" \
            "$OUTPUT/.config" "$CONFIG_FRAGMENT"
    fi
fi
make -C "$SOURCE" ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- \
    CC="ccache arm-linux-gnueabihf-gcc" \
    O="$OUTPUT" "$@" -j "$JOBS"
