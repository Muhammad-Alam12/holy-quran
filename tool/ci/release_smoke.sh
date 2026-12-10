#!/usr/bin/env bash
# Installs each release APK fresh and cold-starts it several times.
# Fails when the process dies or logcat's crash buffer has an entry.
set -u
OUT=${OUT:-smoke}
mkdir -p "$OUT"
PKG=com.shiacompanion.shia_companion
R=0
for apk in apks/*.apk; do
  n=$(basename "$apk" .apk)
  adb uninstall $PKG >/dev/null 2>&1 || true
  adb install -r "$apk" > "$OUT/$n-install.txt" 2>&1 || { echo "$n install FAILED"; R=1; continue; }
  for i in 1 2 3 4; do
    adb logcat -c; adb logcat -b crash -c 2>/dev/null || true
    adb shell am force-stop $PKG
    adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
    sleep 25
    adb exec-out screencap -p > "$OUT/$n-launch$i.png" 2>/dev/null
    adb logcat -d > "$OUT/$n-launch$i-logcat.txt"
    adb logcat -b crash -d > "$OUT/$n-launch$i-crash.txt" 2>/dev/null
    pid=$(adb shell pidof $PKG | tr -d '\r')
    if [ -z "$pid" ] || grep -q "FATAL EXCEPTION\|Fatal signal\|$PKG" "$OUT/$n-launch$i-crash.txt"; then
      echo "$n launch $i: CRASH (pid='$pid')" | tee -a "$OUT/summary.md"; R=1
      grep -A40 "FATAL EXCEPTION\|Fatal signal\|AndroidRuntime" "$OUT/$n-launch$i-logcat.txt" | head -80
    else
      echo "$n launch $i: running pid $pid" | tee -a "$OUT/summary.md"
    fi
    # Second launch onward: also send the app to background and back
    # (resume App Open path).
    if [ $i -ge 2 ] && [ -n "$pid" ]; then
      adb shell input keyevent KEYCODE_HOME; sleep 5
      adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 10
      p2=$(adb shell pidof $PKG | tr -d '\r')
      [ -n "$p2" ] && echo "$n launch $i resume: ok" | tee -a "$OUT/summary.md" || { echo "$n launch $i resume: CRASH" | tee -a "$OUT/summary.md"; R=1; }
    fi
  done
done
# Firebase: did the app fetch Remote Config from the real project?
grep -h "TAWALLA_RC\|Remote Config" "$OUT"/*-logcat.txt | sort -u | tee "$OUT/firebase.txt"
grep -q "TAWALLA_RC status=success" "$OUT/firebase.txt" && echo "Firebase fetch: OK" | tee -a "$OUT/summary.md" || echo "Firebase fetch: NOT CONFIRMED" | tee -a "$OUT/summary.md"
exit $R
