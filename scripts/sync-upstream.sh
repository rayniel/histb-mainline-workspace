#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
PATCHES="$ROOT/patches"

git -C "$PATCHES" switch master
if ! git -C "$PATCHES" remote get-url upstream >/dev/null 2>&1; then
    git -C "$PATCHES" remote add upstream https://github.com/histb-mainline/patches.git
fi
git -C "$PATCHES" fetch upstream
git -C "$PATCHES" merge --ff-only upstream/master
git -C "$PATCHES" push origin master

echo "Run 'git add patches' in $ROOT and commit the updated submodule reference."
