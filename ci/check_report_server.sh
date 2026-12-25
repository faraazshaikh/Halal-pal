#!/usr/bin/env bash
# Does the server that receives the crash reports answer, and does it accept
# this app? The app itself stays silent when a report gets lost, so nobody
# would notice.
#
# Sends an empty report, of which the server counts nothing. A problem is only
# a warning: the app works without the server.
set -uo pipefail

SOURCE="$(dirname "$0")/../packages/smooth_app/lib/helpers/halal_reporting.dart"
url=$(grep -oE "https://[^']+/webhook/[^']+" "$SOURCE" | head -1)
# Not a secret: it is in the public code and in every copy of the app.
key=$(sed -nE "s/.*String appKey = '([^']+)'.*/\1/p" "$SOURCE" | head -1)
if [[ -z "$url" || -z "$key" ]]; then
  echo "::error::No address or key found in halal_reporting.dart. Did the code change?"
  exit 1
fi

report=${1:-'{"kind":"usage","app":"0.0.0","platform":"check","events":[]}'}
code=$(curl -sS -m 30 --retry 2 -o /dev/null -w '%{http_code}' \
  -H 'content-type: application/json' -H "x-halalpal-key: $key" \
  -d "$report" "$url")
if [[ "$code" == 200 ]]; then
  echo "The report server answers and accepts this app."
else
  echo "::warning::The report server answered $code. Crash reports of the app may get lost."
fi
