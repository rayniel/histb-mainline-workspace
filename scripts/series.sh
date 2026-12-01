#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
PATCHES="$ROOT/patches"
MODE=${1:-refresh}
GENERATED="$PATCHES/.series.generated"

find "$PATCHES" -maxdepth 1 -type f -name '*.patch' -printf '%f\n' \
    | LC_ALL=C sort > "$GENERATED"

case "$MODE" in
    --check)
        if [[ ! -f "$PATCHES/series" ]]; then
            echo "error: patches/series is missing" >&2
            rm -f "$GENERATED"
            exit 1
        fi
        if ! cmp -s "$GENERATED" "$PATCHES/series"; then
            echo "error: patches/series is stale; run ./scripts/series.sh" >&2
            diff -u "$PATCHES/series" "$GENERATED" || true
            rm -f "$GENERATED"
            exit 1
        fi
        rm -f "$GENERATED"
        echo "patches/series covers every patch in dependency order."
        ;;
    refresh)
        mv "$GENERATED" "$PATCHES/series"
        echo "Updated patches/series from the numbered patch set."
        ;;
    *)
        rm -f "$GENERATED"
        echo "usage: $0 [refresh|--check]" >&2
        exit 2
        ;;
esac
