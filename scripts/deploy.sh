
#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 2 ]]; then
    echo "Usage: sudo ./deploy.sh <zip-file> <version>"
    exit 1
fi

ZIP_FILE="$1"
VERSION="$2"

BASE_DIR="/var/www/parcelpoint"
RELEASE_DIR="$BASE_DIR/releases/$VERSION"
CURRENT_LINK="$BASE_DIR/current"

if [[ ! -f "$ZIP_FILE" ]]; then
    echo "ERROR: Deployment ZIP not found: $ZIP_FILE"
    exit 1
fi

if [[ ! "$VERSION" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "ERROR: Invalid version name."
    exit 1
fi

if [[ -e "$RELEASE_DIR" ]]; then
    echo "ERROR: Release already exists: $RELEASE_DIR"
    exit 1
fi

echo "Deploying ParcelPoint version: $VERSION"

sudo mkdir -p "$RELEASE_DIR"
sudo unzip -q "$ZIP_FILE" -d "$RELEASE_DIR"

if [[ ! -f "$RELEASE_DIR/index.html" ]]; then
    echo "ERROR: index.html missing from deployment ZIP."
    sudo rm -rf "$RELEASE_DIR"
    exit 1
fi

sudo chown -R www-data:www-data "$RELEASE_DIR"

PREVIOUS_TARGET=""
if [[ -L "$CURRENT_LINK" ]]; then
    PREVIOUS_TARGET="$(readlink -f "$CURRENT_LINK")"
fi

sudo ln -sfn "$RELEASE_DIR" "$CURRENT_LINK"

if ! sudo nginx -t || ! curl -fsS http://127.0.0.1/health.json >/dev/null; then
    echo "ERROR: Deployment verification failed. Restoring previous release."

    if [[ -n "$PREVIOUS_TARGET" ]]; then
        sudo ln -sfn "$PREVIOUS_TARGET" "$CURRENT_LINK"
    else
        sudo rm -f "$CURRENT_LINK"
    fi

    sudo rm -rf "$RELEASE_DIR"
    exit 1
fi

echo "Deployment successful: $VERSION"
echo "Previous release: ${PREVIOUS_TARGET:-None}"
