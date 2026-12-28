#!/usr/bin/env bash
set -Eeuo pipefail

BASE_DIR="/var/www/parcelpoint"
RELEASES_DIR="$BASE_DIR/releases"
CURRENT_LINK="$BASE_DIR/current"

if [[ ! -L "$CURRENT_LINK" ]]; then
    echo "ERROR: Current release link not found."
    exit 1
fi

CURRENT_TARGET="$(readlink -f "$CURRENT_LINK")"

PREVIOUS_RELEASE="$(
    find "$RELEASES_DIR" -mindepth 1 -maxdepth 1 -type d \
    ! -path "$CURRENT_TARGET" -printf '%T@ %p\n' |
    sort -nr |
    head -n 1 |
    cut -d' ' -f2-
)"

if [[ -z "$PREVIOUS_RELEASE" ]]; then
    echo "ERROR: No previous release available."
    exit 1
fi

echo "Rolling back to: $PREVIOUS_RELEASE"

sudo ln -sfn "$PREVIOUS_RELEASE" "$CURRENT_LINK"

if ! sudo nginx -t || ! curl -fsS http://127.0.0.1/health.json >/dev/null; then
    echo "ERROR: Rollback verification failed."
    sudo ln -sfn "$CURRENT_TARGET" "$CURRENT_LINK"
    exit 1
fi

echo "Rollback successful."
