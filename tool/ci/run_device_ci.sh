#!/usr/bin/env bash
# Runs the release-APK device test, then the Flutter integration test, and
# fails if either failed (both always run).
set -u
mkdir -p "$OUT"
nohup adb logcat -v time > "$OUT/logcat-live.txt" 2>&1 &
bash tool/ci/device_test.sh; A=$?
adb uninstall com.shiacompanion.shia_companion >/dev/null 2>&1 || true
timeout 1500 flutter test integration_test/app_test.dart -d emulator-5554 2>&1 | tee "$OUT/integration-test.log"; B=${PIPESTATUS[0]}
echo "device_test=$A integration_test=$B" | tee -a "$OUT/summary.md"
[ "$A" = 0 ] && [ "$B" = 0 ]
