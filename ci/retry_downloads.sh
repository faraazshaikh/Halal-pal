#!/usr/bin/env bash
# Runs a build command. If it fails because a download server was busy or could
# not be reached, it waits and tries again. Any other failure is final at once.
#
# Usage: retry_downloads.sh <command> [arguments]
set -uo pipefail

LOG=$(mktemp)
trap 'rm -f "$LOG"' EXIT
BUSY='Too Many Requests|Could not (GET|HEAD) |status code (429|50[0-9])|Connection (reset|refused|timed out)|Read timed out|error while downloading artifacts'

for pause in ${RETRY_PAUSES:-60 180 300} stop; do
  "$@" 2>&1 | tee "$LOG"
  CODE=${PIPESTATUS[0]}
  if [[ "$CODE" == 0 || "$pause" == stop ]] || ! grep -qE "$BUSY" "$LOG"; then
    exit "$CODE"
  fi
  echo "::warning title=A download server was busy::Trying again in $pause seconds"
  sleep "$pause"
done
