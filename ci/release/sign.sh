#!/usr/bin/env bash
# Signs the app with the Halal Pal key. Android only accepts an update signed
# with the same key as the installed app, so any other key stops here.
#
# The key and its passwords come from the repository's secrets, through the
# environment: never through the command line, where other programs see them.
#
# Usage: sign.sh unsigned.apk signed.apk
set -euo pipefail
IN=$1
OUT=$2

# The public fingerprint of the key. It is the same in every published app.
EXPECTED=${EXPECTED_CERTIFICATE:-eb0569c9e910d5d5e5af7419afc999528585bddca14cdab62e4641b3de69583d}

for name in SIGN_KEYSTORE_B64 SIGN_STORE_PASSWORD SIGN_KEY_ALIAS SIGN_KEY_PASSWORD; do
  if [[ -z "${!name:-}" ]]; then
    echo "::error::The secret $name is missing in the repository's settings"
    exit 1
  fi
done

APKSIGNER=$(find "${ANDROID_HOME:-/none}/build-tools" -maxdepth 2 -name apksigner 2>/dev/null | sort -V | tail -n 1) || true
APKSIGNER=${APKSIGNER:-apksigner}

umask 077
KEYSTORE=$(mktemp)
trap 'rm -f "$KEYSTORE"' EXIT
printf '%s' "$SIGN_KEYSTORE_B64" | base64 --decode --ignore-garbage > "$KEYSTORE"

mkdir -p "$(dirname "$OUT")"
# Only signature scheme v2, like every version so far (all phones since
# Android 7 check it; the app needs Android 8).
"$APKSIGNER" sign \
  --ks "$KEYSTORE" \
  --ks-key-alias "$SIGN_KEY_ALIAS" \
  --ks-pass env:SIGN_STORE_PASSWORD \
  --key-pass env:SIGN_KEY_PASSWORD \
  --v1-signing-enabled false \
  --v2-signing-enabled true \
  --v3-signing-enabled false \
  --v4-signing-enabled false \
  --out "$OUT" "$IN"

FOUND=$("$APKSIGNER" verify --print-certs "$OUT" | sed -n 's/^.*certificate SHA-256 digest: *//p' | sort -u)
if [[ "$FOUND" != "$EXPECTED" ]]; then
  rm -f "$OUT"
  echo "::error::Signed with the wrong key: $FOUND. Phones would refuse this update."
  exit 1
fi
echo "Signed with the Halal Pal key ($FOUND)"
