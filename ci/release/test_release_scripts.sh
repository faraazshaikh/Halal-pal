#!/usr/bin/env bash
# Tests the release scripts against a pretend GitHub (fake_gh.py), so that the
# awkward cases are proven before they happen: overlapping builds, a failed
# upload, a run that stops halfway.
set -uo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin"
cp "$HERE/fake_gh.py" "$WORK/bin/gh"
chmod +x "$WORK/bin/gh"

export PATH="$WORK/bin:$PATH" RETRY_SECONDS=0 GITHUB_REPOSITORY=me/app
export FAKE_GITHUB="$WORK/github" DOWNLOAD_LINK="file://$WORK/github/files/HalalPal.apk"
PASSED=0 FAILED=0

expect() { # what, expected, found
  if [[ "$2" == "$3" ]]; then
    PASSED=$((PASSED + 1))
  else
    FAILED=$((FAILED + 1))
    printf 'FAILED  %s\n        expected: %s\n        found:    %s\n' "$1" "$2" "$3"
  fi
}

# The pretend GitHub, with "old app" published as 1.3.0 (build 1061).
fresh() {
  rm -rf "$FAKE_GITHUB"
  gh fake reset "Halal Pal 1.3.0 (build 1061)" "old app"
  unset FAIL
}
publish() { # version, build, content
  printf '%s' "$3" > "$WORK/new.apk"
  VERSION=$1 BUILD=$2 GITHUB_SHA=sha$2 bash "$HERE/publish.sh" "$WORK/new.apk" > "$WORK/out.txt" 2>&1
  CODE=$?
}
live() { cat "$FAKE_GITHUB/files/HalalPal.apk" 2>/dev/null || echo "NO FILE"; }

# --- publish.sh ---------------------------------------------------------------
fresh; publish 1.3.1 1062 "new app"
expect "a newer build: succeeds" 0 "$CODE"
expect "a newer build: is what people download" "new app" "$(live)"
expect "a newer build: is announced" "Halal Pal 1.3.1 (build 1062)" "$(gh fake title)"
expect "a newer build: moves the tag" sha1062 "$(gh fake tag)"
expect "a newer build: leaves nothing else behind" HalalPal.apk "$(gh fake files)"
expect "a newer build: file first, announcement after, tag last" \
  "upload rename rename delete title tag" "$(gh fake changes)"

fresh; publish 1.2.9 1060 "older app"
expect "an older build: succeeds" 0 "$CODE"
expect "an older build: changes nothing" "" "$(gh fake changes)"
expect "an older build: the newer app stays" "old app" "$(live)"

fresh; publish 1.3.0 1061 "same app"
expect "the same build again: changes nothing" "" "$(gh fake changes)"

fresh; publish 1.3.2 1064 "second"; publish 1.3.1 1062 "first, but slower"
expect "two pushes, the older one finishes last: the newer app stays" second "$(live)"
expect "two pushes: the title stays right" "Halal Pal 1.3.2 (build 1064)" "$(gh fake title)"

fresh; export FAIL=upload; publish 1.3.1 1062 "new app"
expect "a failed upload: is an error" 1 "$CODE"
expect "a failed upload: the old app stays" "old app" "$(live)"
expect "a failed upload: nothing is announced" "Halal Pal 1.3.0 (build 1061)" "$(gh fake title)"

fresh; export FAIL=corrupt; publish 1.3.1 1062 "new app"
expect "a damaged upload: is an error" 1 "$CODE"
expect "a damaged upload: the old app stays" "old app" "$(live)"
expect "a damaged upload: is removed" HalalPal.apk "$(gh fake files)"

fresh; export FAIL=rename-new; publish 1.3.1 1062 "new app"
expect "a failed swap: is an error" 1 "$CODE"
expect "a failed swap: the old app is back" "old app" "$(live)"
expect "a failed swap: nothing is announced" "Halal Pal 1.3.0 (build 1061)" "$(gh fake title)"

fresh; export FAIL=title; publish 1.3.1 1062 "new app"
expect "a failed announcement: is an error" 1 "$CODE"
unset FAIL; publish 1.3.1 1062 "new app"
expect "a failed announcement: running the job again repairs it" \
  "0 Halal Pal 1.3.1 (build 1062) new app HalalPal.apk" "$CODE $(gh fake title) $(live) $(gh fake files)"

fresh; export FAIL=tag; publish 1.3.1 1062 "new app"
expect "a stuck tag: the app is published all the same" "0 new app" "$CODE $(live)"
expect "a stuck tag: gives a warning" 1 "$(grep -c '^::warning' "$WORK/out.txt")"

# Stopped between the two renames: no HalalPal.apk, only its old and new names.
fresh
mv "$FAKE_GITHUB/files/HalalPal.apk" "$FAKE_GITHUB/files/HalalPal-old-1.apk"
gh fake adopt HalalPal-old-1.apk
printf 'half' > "$FAKE_GITHUB/files/HalalPal-new-1062.apk"
gh fake adopt HalalPal-new-1062.apk
publish 1.3.1 1063 "new app"
expect "after a run that stopped halfway: succeeds" "0 new app HalalPal.apk" "$CODE $(live) $(gh fake files)"

# --- plan.sh ------------------------------------------------------------------
plan() { # version, page version, branch, run number
  mkdir -p "$WORK/repo/packages/smooth_app" "$WORK/repo/site"
  printf 'name: smooth_app\nversion: %s+1000\n' "$1" > "$WORK/repo/packages/smooth_app/pubspec.yaml"
  printf '<p>Version %s &middot; Android</p>' "$2" > "$WORK/repo/site/index.html"
  : > "$WORK/output"
  REPO_DIR="$WORK/repo" GITHUB_REF="refs/heads/$3" GITHUB_RUN_NUMBER=$4 GITHUB_OUTPUT="$WORK/output" \
    bash "$HERE/plan.sh" > "$WORK/out.txt" 2>&1
  CODE=$?
}
fresh
plan 1.3.1 1.3.1 halalpal-rebrand 62
expect "a new version is a release" "0 version=1.3.1 build=1062 release=yes" "$CODE $(xargs < "$WORK/output")"
plan 1.3.0 1.3.0 halalpal-rebrand 62
expect "the published version is not a release" "0 version=1.3.0 build=1062 release=no" "$CODE $(xargs < "$WORK/output")"
plan 1.3.1 1.3.1 halalpal-next 62
expect "another branch is not a release" "0 version=1.3.1 build=1062 release=no" "$CODE $(xargs < "$WORK/output")"
plan 1.10.0 1.10.0 halalpal-rebrand 62
expect "1.10.0 is newer than 1.3.0" "0 version=1.10.0 build=1062 release=yes" "$CODE $(xargs < "$WORK/output")"
plan 1.2.9 1.2.9 halalpal-rebrand 62
expect "an older version is an error" 1 "$CODE"
plan 1.3.1 1.3.0 halalpal-rebrand 62
expect "a download page with another version is an error" 1 "$CODE"
plan oops 1.3.1 halalpal-rebrand 62
expect "a broken version is an error" 1 "$CODE"
export FAIL=read; plan 1.3.1 1.3.1 halalpal-rebrand 62; unset FAIL
expect "GitHub not answering is an error, not a first release" 1 "$CODE"

echo "$PASSED passed, $FAILED failed"
[[ "$FAILED" == 0 ]]
