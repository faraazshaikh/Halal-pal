#!/usr/bin/env bash
# Runs the smoke test on the Android emulator started by the CI action, and
# collects evidence: screenshots every few seconds, a screen recording, the
# test's own log and everything Android says.
# Exits with the test's result.
set -uo pipefail

export PATH="$PATH:${ANDROID_HOME:-$ANDROID_SDK_ROOT}/platform-tools"
export ORG_GRADLE_PROJECT_minSdk=26

APP_ID=com.intelisenselabs.halalpal
TEST=integration_test/halalpal_smoke_test.dart
EVID="$GITHUB_WORKSPACE/evidence"
mkdir -p "$EVID/recordings"
cd packages/smooth_app || exit 1

note() { echo "$(date +%H:%M:%S) $*" | tee -a "$EVID/events.txt"; }

adb wait-for-device
adb shell input keyevent 82 || true
adb logcat -G 16M || true
adb logcat -c || true
DEVICE=$(adb devices | awk '/^emulator-/{print $1; exit}')
echo "Emulator: $DEVICE"
device() { adb -s "$DEVICE" "$@"; }
device shell getprop ro.build.version.sdk > "$EVID/android_sdk.txt" || true

# Some stages need Open Food Facts. This tells its problems from ours: the first
# two must be 200, and the made-up products of the test must be 404.
ask_server() {
  local code
  code=$(curl -sS -m 40 -o /dev/null -w '%{http_code}' \
    -A 'HalalPal release test (hello@intelisenselabs.com)' "https://world.openfoodfacts.org$1")
  note "Open Food Facts answers $code to $1"
}
ask_server '/cgi/search.pl?search_terms=nutella&json=1&page_size=1&fields=code'
for barcode in 3017620422003 $(grep -oE "'952[0-9]{10}'" "$TEST" | tr -d "'"); do
  ask_server "/api/v2/product/$barcode.json?fields=code"
done

# The app was built before the emulator started. Installing it with -g allows
# the camera, so the Scan screen takes the same path as on a phone. flutter test
# installs its own build over it, and the permission stays.
APK=build/app/outputs/flutter-apk/app-debug.apk
if [[ -f "$APK" ]]; then
  device install -r -g "$APK" | tee -a "$EVID/events.txt"
fi

# In case that did not work: allow the camera as soon as the app is there.
(
  for _ in $(seq 1 900); do
    if [[ "$(device shell pm list packages 2>/dev/null)" == *"$APP_ID"* ]]; then
      if device shell pm grant "$APP_ID" android.permission.CAMERA; then
        note "camera permission granted"
        break
      fi
    fi
    sleep 2
  done
) &
GRANT_PID=$!

# A screenshot every few seconds, named with the time so it matches the log.
(
  while true; do
    device exec-out screencap -p > "$EVID/shot_$(date +%H%M%S).png" 2>/dev/null
    sleep 4
  done
) &
SHOT_PID=$!

# "Pixel Launcher isn't responding" says that this computer is slow, and hides
# the app on every screenshot.
device shell settings put global hide_error_dialogs 1

# Animations must be ON: the motion is what is being tested.
for k in window_animation_scale transition_animation_scale animator_duration_scale; do
  device shell settings put global $k 1.0
done
note "animation scales: $(device shell settings get global animator_duration_scale) $(device shell settings get global transition_animation_scale)"

# The test has started when its first line is in the log.
started() { until grep -q "SMOKE" "$1" 2>/dev/null; do sleep 1; done; }

# A screen recording of the test itself (so the motion can be checked frame
# by frame), in 170-second pieces.
record() {
  started "$1"
  for i in 1 2 3 4 5 6; do
    device shell screenrecord --time-limit 170 --size 540x1170 "/sdcard/rec_$i.mp4"
  done
}

# The test asks for the internet to go and to come back by writing a line. An
# app cannot switch it off itself.
serve_internet() {
  local asked state=on
  started "$1"
  while sleep 1; do
    asked=$(grep -oE 'INTERNET (off|on) please' "$1" | tail -1 | cut -d' ' -f2)
    if [[ -n "$asked" && "$asked" != "$state" ]]; then
      if [[ "$asked" == off ]]; then
        device shell cmd connectivity airplane-mode enable
      else
        device shell cmd connectivity airplane-mode disable
      fi
      state=$asked
      note "internet $state"
    fi
  done
}

# If the app stops, because it crashed or was closed, the tool would wait for it
# until the time is up.
watch_app() {
  local gone=0
  started "$1"
  while ((gone < 6)); do
    sleep 5
    if device shell pidof "$APP_ID" > /dev/null 2>&1; then gone=0; else gone=$((gone + 1)); fi
  done
  note "THE APP STOPPED before the end of the test"
  kill -TERM "$2"
}

# "expanded" shows every line at once. The default on GitHub shows nothing until
# the test has ended, so a crash of the app would leave no trace.
run_test() {
  local log=$1 test_pid helpers
  timeout --signal=TERM --kill-after=30 30m \
    flutter test "$TEST" -d "$DEVICE" --reporter expanded > >(tee "$log") 2>&1 &
  test_pid=$!
  record "$log" &
  helpers=$!
  serve_internet "$log" &
  helpers="$helpers $!"
  watch_app "$log" "$test_pid" &
  helpers="$helpers $!"
  wait "$test_pid"
  RESULT=$?
  # shellcheck disable=SC2086
  kill $helpers 2>/dev/null
  device shell cmd connectivity airplane-mode disable || true
}

run_test "$EVID/test.log"

# Android stops every app that uses Google's services while it updates them,
# which happens on a new emulator. That says nothing about ours: once more.
KILLED=$(device logcat -d -b events | grep -E "am_kill.*$APP_ID.*com.google.android.gms" | tail -1)
if ((RESULT != 0)) && [[ -n "$KILLED" ]]; then
  note "Android stopped the app to update Google's services, so the test runs again: $KILLED"
  mv "$EVID/test.log" "$EVID/test_first_try.log"
  run_test "$EVID/test.log"
fi

kill "$SHOT_PID" "$GRANT_PID" 2>/dev/null || true
# Stop the recorder cleanly so the video file is complete, then collect it.
device shell "pkill -SIGINT screenrecord" || true
sleep 4
for i in 1 2 3 4 5 6; do
  device pull "/sdcard/rec_$i.mp4" "$EVID/recordings/" > /dev/null 2>&1 || true
done
device logcat -d -s flutter:V AndroidRuntime:E libc:F DEBUG:F > "$EVID/app_log.txt" || true
device logcat -d -b main,system,crash > "$EVID/android_log.txt" || true
device logcat -d -b events | grep -E " (am|wm)_" > "$EVID/android_events.txt" || true
device shell dumpsys activity exit-info "$APP_ID" > "$EVID/app_exits.txt" || true
note "test exit code: $RESULT"
exit "$RESULT"
