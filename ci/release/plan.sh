#!/usr/bin/env bash
# Decides whether this run is a release: a new version number on the release
# branch. Writes version, build and release (yes or no) for the next jobs.
set -euo pipefail

RELEASE_BRANCH=refs/heads/halalpal-rebrand
cd "${REPO_DIR:-$(dirname "${BASH_SOURCE[0]}")/../..}"

VERSION=$(sed -n 's/^version: *\([0-9][0-9.]*\).*/\1/p' packages/smooth_app/pubspec.yaml)
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "::error::No version like 1.2.3 in packages/smooth_app/pubspec.yaml (found '$VERSION')"
  exit 1
fi
# Goes up with every run of the workflow, see the warning at its top.
BUILD=$((1000 + GITHUB_RUN_NUMBER))

# "Halal Pal 1.2.3 (build 1050)", or nothing before the very first release.
published_title() {
  local answer
  for _ in 1 2 3; do
    if answer=$(gh api "repos/$GITHUB_REPOSITORY/releases/tags/latest" --jq .name 2>&1); then
      echo "$answer"
      return
    elif [[ "$answer" == *"HTTP 404"* ]]; then
      return
    fi
    sleep "${RETRY_SECONDS:-5}"
  done
  echo "::error::Could not read the published version from GitHub: $answer" >&2
  return 1
}

RELEASE=no
if [[ "$GITHUB_REF" != "$RELEASE_BRANCH" ]]; then
  WHY="${GITHUB_REF#refs/heads/} is not the release branch"
else
  TITLE=$(published_title)
  PUBLISHED=$(sed -n 's/.* \([0-9]*\.[0-9]*\.[0-9]*\) (build [0-9]*).*/\1/p' <<< "$TITLE")
  if [[ "$VERSION" == "$PUBLISHED" ]]; then
    WHY="$VERSION is already published. To release, raise the version in packages/smooth_app/pubspec.yaml"
  elif [[ -n "$PUBLISHED" && "$(printf '%s\n' "$VERSION" "$PUBLISHED" | sort -V | tail -n 1)" == "$PUBLISHED" ]]; then
    echo "::error::Version $VERSION is older than the published $PUBLISHED"
    exit 1
  elif ! grep -q "Version $VERSION " site/index.html; then
    echo "::error::The download page (site/index.html) does not say 'Version $VERSION'"
    exit 1
  else
    RELEASE=yes
    WHY="$VERSION replaces ${PUBLISHED:-nothing}"
  fi
fi

{
  echo "version=$VERSION"
  echo "build=$BUILD"
  echo "release=$RELEASE"
} >> "$GITHUB_OUTPUT"
echo "::notice title=Release: $RELEASE::Version $VERSION, build $BUILD. $WHY."
