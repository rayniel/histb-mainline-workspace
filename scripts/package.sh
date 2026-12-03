#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
INPUT="$ROOT/out/arm/arch/arm/boot/zImage"
DTB_NAME=${DTB_NAME:-hi3798mv100-hg680j.dtb}
DTB="$ROOT/out/arm/arch/arm/boot/dts/hisilicon/$DTB_NAME"
OUTPUT_DIR="$ROOT/out/images"
PAYLOAD="$OUTPUT_DIR/hi3798mv100-zImage-dtb.bin"
OUTPUT="$OUTPUT_DIR/hi_kernel.bin"
MODULES_ROOT="$ROOT/out/modules"
MODULES_ARCHIVE="$OUTPUT_DIR/hi3798mv100-modules.tar.xz"
LOADADDR=${LOADADDR:-0x02000000}
ENTRYADDR=${ENTRYADDR:-$LOADADDR}
IMAGE_NAME=${IMAGE_NAME:-Linux-7.4-rc4_hi3798mv100}
MAX_SIZE=${MAX_SIZE:-$((20 * 1024 * 1024))}

for file in "$INPUT" "$DTB"; do
    if [[ ! -s "$file" ]]; then
        echo "error: missing build artifact: $file" >&2
        exit 1
    fi
done

mkdir -p "$OUTPUT_DIR"
cat "$INPUT" "$DTB" > "$PAYLOAD"

mkimage \
    -A arm \
    -O linux \
    -T kernel \
    -C none \
    -a "$LOADADDR" \
    -e "$ENTRYADDR" \
    -n "$IMAGE_NAME" \
    -d "$PAYLOAD" \
    "$OUTPUT"

image_size=$(stat -c %s "$OUTPUT")
if (( image_size > MAX_SIZE )); then
    echo "error: $OUTPUT is $image_size bytes, larger than MAX_SIZE=$MAX_SIZE" >&2
    exit 1
fi

mkimage -l "$OUTPUT"
printf 'Packaged legacy HiSTB image: %s (%s bytes)\n' "$OUTPUT" "$image_size"

rm -rf "$MODULES_ROOT/lib/modules"
make -C "$ROOT/linux" ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- \
    O="$ROOT/out/arm" \
    modules_install INSTALL_MOD_PATH="$MODULES_ROOT"

tar -C "$MODULES_ROOT" -cJf "$MODULES_ARCHIVE" lib/modules
printf 'Packaged kernel modules: %s\n' "$MODULES_ARCHIVE"
