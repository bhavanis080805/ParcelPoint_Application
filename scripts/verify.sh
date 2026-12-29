
#!/usr/bin/env bash
set -Eeuo pipefail

BASE_URL="${1:-http://127.0.0.1}"

echo "Checking ParcelPoint website..."

if ! curl -fsS "$BASE_URL/health.json"; then
    echo "ERROR: Website health check failed."
    exit 1
fi

echo
echo "Checking website homepage..."

if ! curl -fsS "$BASE_URL/" | grep -qi '<html'; then
    echo "ERROR: Homepage verification failed."
    exit 1
fi

echo "Checking website version..."

curl -fsS "$BASE_URL/version.json"
echo

echo "ParcelPoint verification successful."
