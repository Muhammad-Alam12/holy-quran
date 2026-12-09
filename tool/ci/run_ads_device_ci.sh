#!/usr/bin/env bash
# v1.6: on the emulator, run the existing full-app integration test (every
# feature still works), then the three ads tests (Google test units), with a
# screenshot every 3 s as evidence. Fails if any test fails.
set -u
OUT=${OUT:-device-evidence}
mkdir -p "$OUT/shots"
nohup adb logcat -v time > "$OUT/logcat.txt" 2>&1 &
( i=0; while true; do
    adb exec-out screencap -p > "$OUT/shots/$(printf %04d $i).png" 2>/dev/null
    i=$((i+1)); sleep 3
  done ) &
SHOTS=$!
R=0
for t in ${DEVICE_TESTS:-ads_interstitial_test ads_app_open_test ads_splash_test ads_onboarding_test ads_slots_test app_test}; do
  adb uninstall com.shiacompanion.shia_companion >/dev/null 2>&1 || true
  timeout 1500 flutter test "integration_test/$t.dart" -d emulator-5554 \
    2>&1 | tee "$OUT/$t.log"
  S=${PIPESTATUS[0]}
  echo "$t=$S" | tee -a "$OUT/summary.md"
  [ "$S" = 0 ] || R=1
done
kill $SHOTS 2>/dev/null || true
# Keep the shots small enough to download.
find "$OUT/shots" -size 0 -delete
exit $R
