#!/usr/bin/env bash
set -euo pipefail

for command_name in arm-linux-gnueabihf-gcc bc bison dtc flex git make openssl quilt; do
    command -v "$command_name" >/dev/null
done
test -f patches/baseline

kernel_version=$(awk -F':=' '/^KERNEL_VERSION/ {gsub(/[[:space:]]/, "", $2); print $2}' patches/baseline)
base_sha=$(awk -F':=' '/^BASE_SHA/ {gsub(/[[:space:]]/, "", $2); print $2}' patches/baseline)

printf 'ARCH=%s\nCROSS_COMPILE=%s\nKERNEL_VERSION=%s\nBASE_SHA=%s\n' \
    "$ARCH" "$CROSS_COMPILE" "$kernel_version" "$base_sha"
arm-linux-gnueabihf-gcc --version | sed -n '1p'
make --version | sed -n '1p'
quilt --version
