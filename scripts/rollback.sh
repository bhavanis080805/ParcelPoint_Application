#!/usr/bin/env bash
set -Eeuo pipefail

BASE_DIR="/var/www/parcelpoint"
CURRENT_LINK="$BASE_DIR/current"
PREVIOUS_FILE="$BASE_DIR/previous-release"

if [[ ! -L "$CURRENT_LINK" ]]; then
    echo "ERROR: Current release link not found."
    exit 1
fi

if [[ ! -f "$PREVIOUS_FILE" ]]; then
    echo "ERROR: No recorded previous release available."
    exit 1
fi

CURRENT_TARGET="$(readlink -f "$CURRENT_LINK")"
PREVIOUS_RELEASE="$(cat "$PREVIOUS_FILE")"

if [[ ! -d "$PREVIOUS_RELEASE" ]]; then
    echo "ERROR: Recorded previous release does not exist."
    exit 1
fi

if [[ "$PREVIOUS_RELEASE" == "$CURRENT_TARGET" ]]; then
    echo "ERROR: Previous release is already active."
    exit 1
fi

echo "Rolling back to exact previous release: $PREVIOUS_RELEASE"

ln -s "$PREVIOUS_RELEASE" "$BASE_DIR/.rollback-link"
mv -Tf "$BASE_DIR/.rollback-link" "$CURRENT_LINK"

if ! nginx -t || ! curl -fsS http://127.0.0.1/health.json >/dev/null; then
    echo "ERROR: Rollback verification failed. Restoring current release."

    ln -s "$CURRENT_TARGET" "$BASE_DIR/.restore-link"
    mv -Tf "$BASE_DIR/.restore-link" "$CURRENT_LINK"
    exit 1
fi

# Record the release that was active before rollback.
printf '%s\n' "$CURRENT_TARGET" > "$BASE_DIR/.previous-release.tmp"
mv -f "$BASE_DIR/.previous-release.tmp" "$PREVIOUS_FILE"

echo "Rollback successful."
echo "Active release: $(readlink -f "$CURRENT_LINK")"
