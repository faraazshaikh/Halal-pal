#!/usr/bin/env bash
# Runs the smoke test on the Android emulator started by the CI action, and
# collects evidence: screenshots every few seconds, a screen recording, the
# test's own log and everything Android says.
# Exits with the test's result.
set -uo pipefail

export PATH="$PATH:${ANDROID_HOME:-$ANDROID_SDK_ROOT}/platform-tools"
export ORG_GRADLE_PROJECT_minSdk=26

APP_ID=com.intelisenselabs.halalpal
EVID="$GITHUB_WORKSPACE/evidence"
mkdir -p "$EVID"

note() { echo "$(date +%H:%M:%S) $*" | tee -a "$EVID/events.txt"; }

adb wait-for-device
adb shell input keyevent 82 || true
adb logcat -G 16M || true
adb logcat -c || true
DEVICE=$(adb devices | awk '/^emulator-/{print $1; exit}')
echo "Emulator: $DEVICE"
adb -s "$DEVICE" shell getprop ro.build.version.sdk > "$EVID/android_sdk.txt" || true

# Some stages need Open Food Facts. This tells its problems from ours.
for url in \
  'https://world.openfoodfacts.org/api/v2/product/3017620422003.json?fields=code' \
  'https://world.openfoodfacts.org/cgi/search.pl?search_terms=nutella&json=1&page_size=1&fields=code'; do
  code=$(curl -sS -m 40 -o /dev/null -w '%{http_code}' \
    -A 'HalalPal release test (hello@intelisenselabs.com)' "$url")
  note "Open Food Facts answers $code to $url"
done

# The app was built before the emulator started. Installing it with -g allows
# the camera, so the Scan screen takes the same path as on a phone. flutter test
# installs its own build over it, and the permission stays.
APK=packages/smooth_app/build/app/outputs/flutter-apk/app-debug.apk
if [[ -f "$APK" ]]; then
  adb -s "$DEVICE" install -r -g "$APK" | tee -a "$EVID/events.txt"
fi

# In case that did not work: allow the camera as soon as the app is there.
(
  for _ in $(seq 1 900); do
    if [[ "$(adb -s "$DEVICE" shell pm list packages 2>/dev/null)" == *"$APP_ID"* ]]; then
      if adb -s "$DEVICE" shell pm grant "$APP_ID" android.permission.CAMERA; then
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
    adb -s "$DEVICE" exec-out screencap -p > "$EVID/shot_$(date +%H%M%S).png" 2>/dev/null
    sleep 4
  done
) &
SHOT_PID=$!

# Animations must be ON: the motion is what is being tested.
for k in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb -s "$DEVICE" shell settings put global $k 1.0
done
note "animation scales: $(adb -s "$DEVICE" shell settings get global animator_duration_scale) $(adb -s "$DEVICE" shell settings get global transition_animation_scale)"

# The test has started when its first line is in the log.
started() { until grep -q "SMOKE" "$EVID/test.log" 2>/dev/null; do sleep 1; done; }

# A screen recording of the test itself (so the motion can be checked frame
# by frame), in 170-second pieces.
(
  started
  note "recording started"
  for i in 1 2 3 4 5 6; do
    adb -s "$DEVICE" shell screenrecord --time-limit 170 --size 540x1170 "/sdcard/rec_$i.mp4"
  done
) &
REC_PID=$!

cd packages/smooth_app || exit 1
# "expanded" shows every line at once. The default on GitHub shows nothing
# until the test has ended, so a crash of the app would leave no trace.
timeout --signal=TERM --kill-after=30 30m \
  flutter test integration_test/halalpal_smoke_test.dart -d "$DEVICE" --reporter expanded \
  > >(tee "$EVID/test.log") 2>&1 &
TEST_PID=$!

# If the app stops, because it crashed or closed itself, the tool would wait
# for it until the time is up.
(
  started
  gone=0
  while ((gone < 6)); do
    sleep 5
    if adb -s "$DEVICE" shell pidof "$APP_ID" > /dev/null 2>&1; then gone=0; else gone=$((gone + 1)); fi
  done
  note "THE APP STOPPED before the end of the test"
  kill -TERM "$TEST_PID"
) &
WATCH_PID=$!

wait "$TEST_PID"
RESULT=$?

kill "$SHOT_PID" "$GRANT_PID" "$REC_PID" "$WATCH_PID" 2>/dev/null || true
# Stop the recorder cleanly so the video file is complete, then collect it.
adb -s "$DEVICE" shell "pkill -SIGINT screenrecord" || true
sleep 4
mkdir -p "$EVID/recordings"
for i in 1 2 3 4 5 6; do
  adb -s "$DEVICE" pull "/sdcard/rec_$i.mp4" "$EVID/recordings/" > /dev/null 2>&1 || true
done
adb -s "$DEVICE" logcat -d -s flutter:V AndroidRuntime:E libc:F DEBUG:F > "$EVID/app_log.txt" || true
adb -s "$DEVICE" logcat -d -b main,system,crash > "$EVID/android_log.txt" || true
adb -s "$DEVICE" logcat -d -b events | grep -E " (am|wm)_" > "$EVID/android_events.txt" || true
adb -s "$DEVICE" shell dumpsys activity exit-info "$APP_ID" > "$EVID/app_exits.txt" || true
note "test exit code: $RESULT"
exit "$RESULT"
