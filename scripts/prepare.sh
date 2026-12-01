#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

kernel_repo=${KERNEL_REPOSITORY:-https://github.com/torvalds/linux.git}
base_sha=$(awk -F':=' '/^BASE_SHA/ {gsub(/[[:space:]]/, "", $2); print $2}' patches/baseline)
cache_dir="$ROOT/.cache/linux.git"
source_dir="$ROOT/linux"

if [[ -e "$source_dir" && "${FORCE:-0}" != "1" ]]; then
    echo "error: $source_dir already exists; set FORCE=1 to recreate it" >&2
    exit 1
fi
[[ "${FORCE:-0}" == "1" ]] && rm -rf "$source_dir"

mkdir -p "$ROOT/.cache"
if [[ ! -d "$cache_dir" ]]; then
    git init --bare "$cache_dir"
    git -C "$cache_dir" remote add origin "$kernel_repo"
fi

git -C "$cache_dir" fetch --depth=1 origin "$base_sha"
mkdir -p "$source_dir"
git -C "$cache_dir" archive "$base_sha" | tar -x -C "$source_dir"

quilt_rc="$ROOT/patches/quilt.conf"
if [[ ! -f "$ROOT/patches/series" ]]; then
    echo "warning: upstream series is missing; using a generated, filename-sorted verification series" >&2
    quilt_store="$ROOT/.cache/quilt-store"
    rm -rf "$quilt_store"
    mkdir -p "$quilt_store"
    cp "$quilt_rc" "$quilt_store/quilt.conf"
    find "$ROOT/patches" -maxdepth 1 -type f -name '*.patch' -printf '%f\n' \
        | LC_ALL=C sort > "$quilt_store/series"
    while IFS= read -r patch; do
        ln -s "$ROOT/patches/$patch" "$quilt_store/$patch"
    done < "$quilt_store/series"
    quilt_rc="$quilt_store/quilt.conf"
fi

cd "$source_dir"
quilt --quiltrc="$quilt_rc" push -a
printf 'Prepared Linux %s with the complete HiSTB patch series.\n' "$base_sha"
