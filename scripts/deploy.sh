#!/usr/bin/env bash
set -Eeuo pipefail

# Azure VM Run Command passes parameters as name=value arguments.
RELEASE=""
EXPECTED_SHA=""

for arg in "$@"; do
  case "$arg" in
    release=*) RELEASE="${arg#release=}" ;;
    sha=*) EXPECTED_SHA="${arg#sha=}" ;;
  esac
done

if [[ ! "$RELEASE" =~ ^[a-f0-9]{40}-[0-9]+-[0-9]+$ ]]; then
  echo "ERROR: Invalid release commit SHA"
  exit 1
fi

if [[ ! "$EXPECTED_SHA" =~ ^[a-f0-9]{64}$ ]]; then
  echo "ERROR: Invalid package checksum"
  exit 1
fi

BASE="/opt/printdesk"
RELEASE_DIR="$BASE/releases/$RELEASE"
CURRENT="$BASE/current"

STORAGE="printdeskdcl3tcqk"
CONTAINER="releases"

PACKAGE="printdesk-${RELEASE}.tar.gz"
BLOB_URL="https://${STORAGE}.blob.core.windows.net/${CONTAINER}/${PACKAGE}"

IDENTITY_CLIENT_ID="510364ad-08a4-4655-bddf-036179e6e94c"

PREVIOUS=""

if [ -L "$CURRENT" ]; then
  PREVIOUS="$(readlink -f "$CURRENT")"
fi

mkdir -p "$BASE/releases"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "Downloading release $RELEASE"

TOKEN_RESPONSE="$(curl -fsS --noproxy '*' \
  -H Metadata:true \
  --get \
  --data-urlencode "api-version=2018-02-01" \
  --data-urlencode "resource=https://storage.azure.com/" \
  --data-urlencode "client_id=$IDENTITY_CLIENT_ID" \
  "http://169.254.169.254/metadata/identity/oauth2/token")"

TOKEN="$(printf '%s' "$TOKEN_RESPONSE" | python3 -c \
  'import json,sys; print(json.load(sys.stdin)["access_token"])')"

curl -fsS \
  -H "Authorization: Bearer $TOKEN" \
  -H "x-ms-version: 2023-11-03" \
  "$BLOB_URL" \
  -o "$TMP/$PACKAGE"

unset TOKEN TOKEN_RESPONSE

echo "Verifying SHA-256"

ACTUAL_SHA="$(sha256sum "$TMP/$PACKAGE" | awk '{print $1}')"

if [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
  echo "ERROR: SHA-256 verification failed"
  exit 1
fi

echo "Checksum verified"

# Reject unsafe archive paths before extraction.
python3 - "$TMP/$PACKAGE" <<'PY'
import sys
import tarfile
from pathlib import PurePosixPath

with tarfile.open(sys.argv[1], "r:gz") as archive:
    for member in archive.getmembers():
        path = PurePosixPath(member.name)
        if (
            path.is_absolute()
            or ".." in path.parts
            or not (member.isfile() or member.isdir())
        ):
            raise SystemExit("Unsafe archive entry: " + member.name)
PY

mkdir -p "$RELEASE_DIR"

tar -xzf "$TMP/$PACKAGE" -C "$RELEASE_DIR" \
  --no-same-owner --no-same-permissions

test -s "$RELEASE_DIR/index.html"
test -s "$RELEASE_DIR/health.json"
test -s "$RELEASE_DIR/version.json"

chmod -R a+rX "$RELEASE_DIR"

echo "Switching active release"

ln -sfn "$RELEASE_DIR" "$BASE/current.next"
mv -Tf "$BASE/current.next" "$CURRENT"

rollback() {
  echo "Deployment failed. Starting rollback."

  if [ -n "$PREVIOUS" ] && [ -d "$PREVIOUS" ]; then
    ln -sfn "$PREVIOUS" "$BASE/current.rollback"
    mv -Tf "$BASE/current.rollback" "$CURRENT"
    systemctl reload nginx || true
    echo "Previous release restored"
  else
    echo "No previous release available"
  fi

  exit 1
}

if ! nginx -t; then
  rollback
fi

if ! systemctl reload nginx; then
  rollback
fi

echo "Checking application health"

HEALTH_OK=false

for attempt in 1 2 3 4 5; do
  if curl -fsS \
    -H "Cache-Control: no-cache" \
    "http://127.0.0.1/health.json" \
    | python3 -c '
import json,sys
data=json.load(sys.stdin)
assert data.get("status") == "ok"
assert data.get("service") == "printdesk"
' 2>/dev/null; then
    HEALTH_OK=true
    break
  fi

  sleep 2
done

if [ "$HEALTH_OK" != "true" ]; then
  rollback
fi

echo "Deployment successful: $RELEASE"
echo "Health check passed"