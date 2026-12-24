#!/usr/bin/env bash
# Stops an app file that must not reach people: wrong name or version, open to
# debugging, asking for more than it should, or built for other phones.
#
# Usage: VERSION=1.2.3 BUILD=1050 check_apk.sh HalalPal.apk
set -euo pipefail
APK=$1

# The website promises that the app asks for nothing else. A new permission
# (an updated package can add one) has to be a decision, not an accident.
ALLOWED_PERMISSIONS="android.permission.ACCESS_NETWORK_STATE
android.permission.CAMERA
android.permission.INTERNET
com.intelisenselabs.halalpal.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"

# The newest Android tools of the build machine, or the installed ones.
tool() {
  local found
  found=$(find "${ANDROID_HOME:-/none}/build-tools" -maxdepth 2 -name "$1" 2>/dev/null | sort -V | tail -n 1) || true
  echo "${found:-$1}"
}

FAILED=0
check() { # what, expected, found
  if [[ "$2" == "$3" ]]; then
    echo "ok    $1: ${3//$'\n'/, }"
  else
    echo "::error title=The app file is wrong::$1 is '${3//$'\n'/, }', expected '${2//$'\n'/, }'"
    FAILED=1
  fi
}

BADGING=$("$(tool aapt2)" dump badging "$APK")
MANIFEST=$("$(tool aapt2)" dump xmltree --file AndroidManifest.xml "$APK")
FILES=$(unzip -Z1 "$APK")
field() { sed -n "s/^package:.* $1='\([^']*\)'.*/\1/p" <<< "$BADGING"; }

check "app id" com.intelisenselabs.halalpal "$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<< "$BADGING")"
check "version" "$VERSION" "$(field versionName)"
check "build" "$BUILD" "$(field versionCode)"
check "permissions" "$ALLOWED_PERMISSIONS" \
  "$(sed -n "s/^uses-permission.*: name='\([^']*\)'.*/\1/p" <<< "$BADGING" | sort -u)"
check "open to debugging" no "$(grep -q '^application-debuggable' <<< "$BADGING" && echo yes || echo no)"
check "cloud backup" false "$(sed -n 's/.*:allowBackup([^)]*)=\(.*\)/\1/p' <<< "$MANIFEST")"

# A phone the app has no engine for must refuse the install, not crash.
check "processor types" arm64-v8a "$(sed -n 's#^lib/\([^/]*\)/.*#\1#p' <<< "$FILES" | sort -u)"
check "app engine" "libapp.so libflutter.so" \
  "$(sed -n 's#^lib/arm64-v8a/\(libapp\.so\|libflutter\.so\)$#\1#p' <<< "$FILES" | sort | xargs)"

# Newer phones only start an app whose libraries sit on 16 KB boundaries.
ZIPALIGN=$(tool zipalign)
USAGE=$("$ZIPALIGN" 2>&1) || true
PAGES=(-P 16)
# Tools older than 2024 only know 4 KB.
[[ "$USAGE" == *"-P"* ]] || PAGES=(-p)
check "alignment" fine "$("$ZIPALIGN" -c "${PAGES[@]}" 4 "$APK" >/dev/null 2>&1 && echo fine || echo broken)"

exit "$FAILED"
