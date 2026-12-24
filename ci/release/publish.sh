#!/usr/bin/env bash
# Puts the signed, tested app behind the permanent download link:
#   https://github.com/<repo>/releases/download/latest/HalalPal.apk
#
# Phones read the release title to learn about an update, so the order matters:
#   1. the new file goes up next to the old one,
#   2. it takes the old one's place (the link never points to half a file),
#   3. the public link is downloaded and compared,
#   4. only then does the title announce the new version,
#   5. and the 'latest' tag moves to the published code.
#
# A build that is not newer than the published one changes nothing: two
# overlapping runs, or an old run started again, cannot bring an old app back.
#
# Usage: VERSION=1.2.3 BUILD=1050 publish.sh HalalPal.apk
set -euo pipefail
APK=$1
REPO=$GITHUB_REPOSITORY
NAME=HalalPal.apk
LINK=${DOWNLOAD_LINK:-https://github.com/$REPO/releases/download/latest/$NAME}
SUM=$(sha256sum "$APK" | cut -d' ' -f1)

release() { gh api "repos/$REPO/releases/tags/latest" --jq "$1"; }
asset_id() { release ".assets[] | select(.name == \"$1\") | .id"; }
rename_asset() { gh api -X PATCH "repos/$REPO/releases/assets/$1" -f name="$2" --jq .name >/dev/null; }
delete_asset() { gh api -X DELETE "repos/$REPO/releases/assets/$1" >/dev/null; }

RELEASE_ID=$(release .id)
PUBLISHED=$(release .name | sed -n 's/.*(build \([0-9]*\)).*/\1/p')
if [[ -n "$PUBLISHED" && "$BUILD" -le "$PUBLISHED" ]]; then
  echo "::notice title=Nothing published::Build $BUILD is not newer than the published build $PUBLISHED."
  exit 0
fi

# Tidy up after a run that stopped halfway. If it stopped between the two
# renames of step 2, the file that the title still announces is the old one.
if [[ -z "$(asset_id "$NAME")" ]]; then
  STRAY=$(release '.assets[] | select(.name | startswith("HalalPal-old-")) | .id' | tail -n 1)
  [[ -z "$STRAY" ]] || rename_asset "$STRAY" "$NAME"
fi
for left in $(release '.assets[] | select(.name | test("^HalalPal-(new|old)-")) | .id'); do
  delete_asset "$left"
done

# 1. Up, under another name.
FOLDER=$(mktemp -d)
trap 'rm -rf "$FOLDER"' EXIT
cp "$APK" "$FOLDER/HalalPal-new-$BUILD.apk"
gh release upload latest "$FOLDER/HalalPal-new-$BUILD.apk" --repo "$REPO"
NEW_ID=
for _ in 1 2 3 4 5; do
  NEW_ID=$(asset_id "HalalPal-new-$BUILD.apk")
  [[ -z "$NEW_ID" ]] || break
  sleep "${RETRY_SECONDS:-10}"
done
if [[ -z "$NEW_ID" ]]; then
  echo "::error::The uploaded file did not show up. Nothing was changed."
  exit 1
fi
UPLOADED=$(release ".assets[] | select(.id == $NEW_ID) | .digest")
if [[ "$UPLOADED" != "sha256:$SUM" ]]; then
  delete_asset "$NEW_ID"
  echo "::error::GitHub received a different file ($UPLOADED). Nothing was changed."
  exit 1
fi

# 2. The new file takes the old one's name. If that fails, the old one gets it back.
OLD_ID=$(asset_id "$NAME")
if [[ -n "$OLD_ID" ]]; then
  rename_asset "$OLD_ID" "HalalPal-old-$OLD_ID.apk"
fi
if ! rename_asset "$NEW_ID" "$NAME"; then
  [[ -z "$OLD_ID" ]] || rename_asset "$OLD_ID" "$NAME"
  delete_asset "$NEW_ID" || true
  echo "::error::Could not swap the files. The old app is still there."
  exit 1
fi

# 3. What people download now.
for attempt in 1 2 3 4 5 6; do
  FOUND=$(curl -fsSL "$LINK" 2>/dev/null | sha256sum | cut -d' ' -f1) || true
  [[ "$FOUND" != "$SUM" ]] || break
  if [[ "$attempt" == 6 ]]; then
    echo "::error::$LINK does not give the new file. The update is not announced; run this job again."
    exit 1
  fi
  sleep "${RETRY_SECONDS:-10}"
done
[[ -z "$OLD_ID" ]] || delete_asset "$OLD_ID"

# 4. The announcement.
gh api -X PATCH "repos/$REPO/releases/$RELEASE_ID" \
  -f name="Halal Pal $VERSION (build $BUILD)" \
  -f body="Halal Pal $VERSION, build $BUILD, $(date -u +%Y-%m-%d). For phones with Android 8 or newer, 64-bit.

Passed code analysis, every unit test and the emulator test (every main screen opens, and known products get the right verdict).

A helper based on the ingredient list, not a halal certificate." --jq .name

# 5. The tag. Only forwards (force=false): it never overwrites anything.
if ! gh api -X PATCH "repos/$REPO/git/refs/tags/latest" -f sha="$GITHUB_SHA" -F force=false --jq .object.sha; then
  echo "::warning::The app is published, but the 'latest' tag could not move to $GITHUB_SHA. See docs/RELEASING.md."
fi
echo "::notice title=Published::Halal Pal $VERSION (build $BUILD), $LINK"
