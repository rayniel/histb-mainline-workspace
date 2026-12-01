#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
WORKSPACE_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
IMAGE=${HISTB_MAINLINE_IMAGE:-histb-mainline:debian-trixie}

if command -v podman >/dev/null 2>&1; then
    RUNTIME=podman
    USER_FLAGS=(--userns=keep-id)
elif command -v docker >/dev/null 2>&1; then
    RUNTIME=docker
    USER_FLAGS=(--user "$(id -u):$(id -g)")
else
    echo "error: install Podman or Docker first" >&2
    exit 1
fi

if [[ "${1:-}" == "--build-image" ]]; then
    "$RUNTIME" build -t "$IMAGE" -f "$WORKSPACE_DIR/Containerfile" "$WORKSPACE_DIR"
    exit 0
fi

if [[ "${1:-}" == "--menuconfig" ]]; then
    shift
    set -- ./scripts/menuconfig.sh "$@"
fi

if ! "$RUNTIME" image inspect "$IMAGE" >/dev/null 2>&1; then
    "$RUNTIME" build -t "$IMAGE" -f "$WORKSPACE_DIR/Containerfile" "$WORKSPACE_DIR"
fi

TTY_FLAGS=(-i)
if [[ -t 1 ]]; then
    TTY_FLAGS+=(-t)
fi

mkdir -p /tmp/histb-mainline-home
"$RUNTIME" run --rm "${TTY_FLAGS[@]}" \
    "${USER_FLAGS[@]}" \
    --env HOME=/tmp/histb-mainline-home \
    --env TERM="${TERM:-xterm-256color}" \
    --env JOBS="${JOBS:-$(nproc)}" \
    --env FORCE="${FORCE:-0}" \
    --env CONFIG="${CONFIG:-multi_v7_defconfig}" \
    --env CONFIG_FRAGMENT="${CONFIG_FRAGMENT:-}" \
    --env KERNEL_REPOSITORY="${KERNEL_REPOSITORY:-}" \
    --env LOADADDR="${LOADADDR:-0x02000000}" \
    --env ENTRYADDR="${ENTRYADDR:-0x02000000}" \
    --env IMAGE_NAME="${IMAGE_NAME:-}" \
    --env MAX_SIZE="${MAX_SIZE:-}" \
    --volume "$WORKSPACE_DIR:/workspace" \
    "$IMAGE" "$@"
