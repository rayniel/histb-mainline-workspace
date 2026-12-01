#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
INPUT="$ROOT/out/arm/arch/arm/boot/zImage"
DTB="$ROOT/out/arm/arch/arm/boot/dts/hisilicon/hi3798mv100-ec6108v9c.dtb"
OUTPUT_DIR="$ROOT/out/images"
PAYLOAD="$OUTPUT_DIR/hi3798mv100-zImage-dtb.bin"
OUTPUT="$OUTPUT_DIR/hi_kernel.bin"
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
