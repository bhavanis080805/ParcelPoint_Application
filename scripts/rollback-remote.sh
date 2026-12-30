#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: rollback-remote.sh <release>"
    exit 1
fi

TARGET="$1"
BASE_DIR="/var/www/parcelpoint"
RELEASE_DIR="$BASE_DIR/releases/$TARGET"
CURRENT_LINK="$BASE_DIR/current"

case "$TARGET" in
    v1-2-9704f69-headerfix)
        EXPECTED_VERSION="1.0.0"
        ;;
    v15-1-42d91ff)
        EXPECTED_VERSION="2.0.0"
        ;;
    *)
        echo "ERROR: Release is not an approved rollback target."
        exit 1
        ;;
esac

if [[ ! -f "$RELEASE_DIR/index.html" ||
      ! -f "$RELEASE_DIR/version.json" ]]; then
    echo "ERROR: Target release is incomplete."
    exit 1
fi

ACTUAL_VERSION="$(
    python3 -c \
    'import json,sys; print(json.load(open(sys.argv[1]))["version"])' \
    "$RELEASE_DIR/version.json"
)"

ACTUAL_BUILD="$(
    python3 -c \
    'import json,sys; print(json.load(open(sys.argv[1]))["build"])' \
    "$RELEASE_DIR/version.json"
)"

if [[ "$ACTUAL_VERSION" != "$EXPECTED_VERSION" ||
      "$ACTUAL_BUILD" != "$TARGET" ]]; then
    echo "ERROR: Target release verification failed."
    exit 1
fi

PREVIOUS_TARGET=""
if [[ -L "$CURRENT_LINK" ]]; then
    PREVIOUS_TARGET="$(readlink -f "$CURRENT_LINK")"
fi

restore_previous() {
    echo "Restoring previous active release..."

    if [[ -n "$PREVIOUS_TARGET" ]]; then
        ln -s "$PREVIOUS_TARGET" "$BASE_DIR/.rollback-restore"
        mv -Tf "$BASE_DIR/.rollback-restore" "$CURRENT_LINK"
    fi
}

echo "Activating rollback target: $TARGET"

ln -s "$RELEASE_DIR" "$BASE_DIR/.rollback-target"
mv -Tf "$BASE_DIR/.rollback-target" "$CURRENT_LINK"

if ! nginx -t ||
   ! curl -fsS http://127.0.0.1/health.json >/dev/null; then
    echo "ERROR: Rollback health verification failed."
    restore_previous
    exit 1
fi

LIVE_VERSION="$(curl -fsS http://127.0.0.1/version.json)"

if ! python3 -c \
    'import json,sys; d=json.load(sys.stdin); sys.exit(0 if d["version"] == sys.argv[1] and d["build"] == sys.argv[2] else 1)' \
    "$EXPECTED_VERSION" "$TARGET" <<< "$LIVE_VERSION"; then
    echo "ERROR: Live version verification failed."
    restore_previous
    exit 1
fi

if [[ -n "$PREVIOUS_TARGET" ]]; then
    printf '%s\n' "$PREVIOUS_TARGET" > "$BASE_DIR/.previous-release.tmp"
    mv -f "$BASE_DIR/.previous-release.tmp" "$BASE_DIR/previous-release"
fi

echo "Rollback successful: $TARGET"
echo "$LIVE_VERSION"
