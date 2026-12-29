#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: deploy-remote.sh <version>"
    exit 1
fi

VERSION="$1"
STORAGE_ACCOUNT="parcelpointsb08"
CONTAINER="artifacts"
IDENTITY_CLIENT_ID="f8beb8e1-18f2-4048-b5af-cdde2641d59a"

BASE_DIR="/var/www/parcelpoint"
RELEASE_DIR="$BASE_DIR/releases/$VERSION"
CURRENT_LINK="$BASE_DIR/current"

if [[ ! "$VERSION" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "ERROR: Invalid version."
    exit 1
fi

if [[ -e "$RELEASE_DIR" ]]; then
    echo "ERROR: Release already exists: $RELEASE_DIR"
    exit 1
fi

TEMP_DIR="$(mktemp -d)"
export AZURE_CONFIG_DIR="$TEMP_DIR/azure-config"

cleanup() {
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

echo "Authenticating VM managed identity..."

az login --identity \
    --client-id "$IDENTITY_CLIENT_ID" \
    --output none

echo "Downloading release: $VERSION"

az storage blob download \
    --account-name "$STORAGE_ACCOUNT" \
    --container-name "$CONTAINER" \
    --name "releases/${VERSION}.zip" \
    --file "$TEMP_DIR/release.zip" \
    --auth-mode login \
    --overwrite

az storage blob download \
    --account-name "$STORAGE_ACCOUNT" \
    --container-name "$CONTAINER" \
    --name "releases/${VERSION}.sha256" \
    --file "$TEMP_DIR/release.sha256" \
    --auth-mode login \
    --overwrite

EXPECTED="$(tr -d '[:space:]' < "$TEMP_DIR/release.sha256")"
ACTUAL="$(sha256sum "$TEMP_DIR/release.zip" | awk '{print $1}')"

if [[ ! "$EXPECTED" =~ ^[a-fA-F0-9]{64}$ ]] ||
   [[ "$EXPECTED" != "$ACTUAL" ]]; then
    echo "ERROR: Artifact checksum verification failed."
    exit 1
fi

echo "Checksum verified."

mkdir -p "$BASE_DIR/releases"
mkdir "$RELEASE_DIR"

if ! unzip -q "$TEMP_DIR/release.zip" -d "$RELEASE_DIR"; then
    rm -rf "$RELEASE_DIR"
    echo "ERROR: Artifact extraction failed."
    exit 1
fi

if [[ ! -f "$RELEASE_DIR/index.html" ]]; then
    rm -rf "$RELEASE_DIR"
    echo "ERROR: index.html missing."
    exit 1
fi

ACTUAL_BUILD="$(
    python3 -c \
    'import json,sys; print(json.load(open(sys.argv[1]))["build"])' \
    "$RELEASE_DIR/version.json"
)"

if [[ "$ACTUAL_BUILD" != "$VERSION" ]]; then
    rm -rf "$RELEASE_DIR"
    echo "ERROR: Release version mismatch."
    exit 1
fi

chown -R www-data:www-data "$RELEASE_DIR"

PREVIOUS_TARGET=""
if [[ -L "$CURRENT_LINK" ]]; then
    PREVIOUS_TARGET="$(readlink -f "$CURRENT_LINK")"
fi

restore_previous() {
    echo "Restoring previous release..."

    if [[ -n "$PREVIOUS_TARGET" ]]; then
        ln -s "$PREVIOUS_TARGET" "$BASE_DIR/.restore-link"
        mv -Tf "$BASE_DIR/.restore-link" "$CURRENT_LINK"
    else
        rm -f "$CURRENT_LINK"
    fi

    rm -rf "$RELEASE_DIR"
}

echo "Activating release: $VERSION"

ln -s "$RELEASE_DIR" "$BASE_DIR/.current-$VERSION"
mv -Tf "$BASE_DIR/.current-$VERSION" "$CURRENT_LINK"

if ! nginx -t ||
   ! curl -fsS http://127.0.0.1/health.json >/dev/null; then
    echo "ERROR: Deployment verification failed."
    restore_previous
    exit 1
fi

# Record the exact previous release for future rollback.
if [[ -n "$PREVIOUS_TARGET" ]]; then
    printf '%s\n' "$PREVIOUS_TARGET" > "$BASE_DIR/.previous-release.tmp"
    mv -f "$BASE_DIR/.previous-release.tmp" "$BASE_DIR/previous-release"
else
    rm -f "$BASE_DIR/previous-release"
fi

echo "Deployment successful: $VERSION"
echo "Previous release: ${PREVIOUS_TARGET:-None}"
curl -fsS http://127.0.0.1/version.json
echo
