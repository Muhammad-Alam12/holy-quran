#!/usr/bin/env bash
# Runs the release-APK device test, then the Flutter integration test, and
# fails if either failed (both always run while the emulator is alive).
# Exit 3 = the emulator process was lost (infrastructure), reported apart
# from app results.
set -u
mkdir -p "$OUT"
nohup adb logcat -v time > "$OUT/logcat-live.txt" 2>&1 &
# Host-side evidence for the emulator dying: memory and the emulator
# process every 2 s (the job's dmesg is kept by the workflow).
( while true; do
    echo "$(date -u +%T) $(free -m | awk '/Mem:/{print "used="$3"MB avail="$7"MB"}') $(ps -eo rss=,comm= | awk '/qemu|emulator/{printf "%s_rss=%dMB ", $2, $1/1024}')"
    sleep 2
  done ) > "$OUT/host-mem.txt" 2>&1 &
bash tool/ci/device_test.sh; A=$?
if [ "$A" = 3 ] || [ "$(timeout 20 adb get-state 2>/dev/null)" != "device" ]; then
  echo "device_test=$A integration_test=not-run (emulator lost)" | tee -a "$OUT/summary.md"
  exit 3
fi
adb uninstall com.shiacompanion.shia_companion >/dev/null 2>&1 || true
timeout 1500 flutter test integration_test/app_test.dart -d emulator-5554 2>&1 | tee "$OUT/integration-test.log"; B=${PIPESTATUS[0]}
echo "device_test=$A integration_test=$B" | tee -a "$OUT/summary.md"
[ "$A" = 0 ] && [ "$B" = 0 ]
