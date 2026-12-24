#!/usr/bin/env bash
# Runs every test of every package. It goes on after a failure, so that one run
# shows everything that is wrong.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

FAILED=()
while IFS= read -r pubspec; do
  package=$(dirname "$pubspec")
  [[ -d "$package/test" ]] || continue
  echo "== $package"
  (cd "$package" && flutter test) || FAILED+=("$package")
done < <(git ls-files 'packages/*pubspec.yaml')

if ((${#FAILED[@]})); then
  echo "::error title=Tests failed::${FAILED[*]}"
  exit 1
fi
