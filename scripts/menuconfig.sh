#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SOURCE="$ROOT/linux"
OUTPUT="$ROOT/out/arm"

if [[ ! -f "$SOURCE/Makefile" ]]; then
    echo "error: Linux source is missing; run scripts/prepare.sh first" >&2
    exit 1
fi

mkdir -p "$OUTPUT"
exec make -C "$SOURCE" \
    ARCH=arm \
    CROSS_COMPILE=arm-linux-gnueabihf- \
    O="$OUTPUT" \
    menuconfig
