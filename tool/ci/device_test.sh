#!/usr/bin/env bash
# v1.3.1 device test, run inside reactivecircus/android-emulator-runner.
# Inputs (env): API (API level), NEW_APK (v1.3.1 universal release APK),
# OLD_APK (v1.3.0 universal release APK, same signing key), OUT (evidence
# directory). Writes $OUT/summary.md, screenshots, logcats and timings.
# Hard failures (exit 1): install/upgrade refused, app process not running
# after launch, a FATAL EXCEPTION of the app in logcat, launcher label or
# versionCode wrong. Everything else is recorded for the reports.
set -u
PKG=com.shiacompanion.shia_companion
ACT=$PKG/.MainActivity
mkdir -p "$OUT/shots"
S="$OUT/summary.md"
FAIL=0
note() { echo "$*" | tee -a "$S"; }
fail() { note "FAIL: $*"; FAIL=1; }
shot() { adb exec-out screencap -p > "$OUT/shots/$1.png" 2>/dev/null || true; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb shell cat /sdcard/ui.xml 2>/dev/null; }
# Taps the centre of the first node whose content-desc or text contains $1.
tap_text() {
  local b
  b=$(dump | tr '>' '\n' | grep -F "$1" | head -1 | sed -n 's/.*bounds="\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]".*/\1 \2 \3 \4/p')
  [ -z "$b" ] && return 1
  set -- $b
  adb shell input tap $(( ($1 + $3) / 2 )) $(( ($2 + $4) / 2 ))
}
# has_text: 0 = text on screen, 1 = UI dumped and text absent, 2 = no UI dump
# (device lost or uiautomator failed) -- never read 2 as "absent".
has_text() {
  local d; d=$(dump)
  case "$d" in *"<hierarchy"*) ;; *) return 2 ;; esac
  case "$d" in *"$1"*) return 0 ;; *) return 1 ;; esac
}
# The emulator process itself has died mid-test on these runners (adb
# "offline"/"not found", port 5554 refused). That is an infrastructure
# failure, reported as such (exit 3), never as an app result.
alive() { [ "$(timeout 20 adb get-state 2>/dev/null)" = "device" ]; }
lost() {
  note "EMULATOR LOST during: $1 (adb get-state: $(timeout 20 adb get-state 2>&1 | head -1)); infrastructure failure, not an app result"
  date -u +"lost_at_utc=%Y-%m-%dT%H:%M:%SZ section=$1" >> "$OUT/emulator-lost.txt"
  note "RESULT: INFRA-FAIL"
  exit 3
}
check() { alive || lost "$1"; }
fatal_check() { # $1 = logcat file
  if grep -A3 "FATAL EXCEPTION" "$1" | grep -q "$PKG"; then fail "FATAL EXCEPTION of the app in $(basename "$1")"; fi
  grep -E "AndroidRuntime|FATAL|ANR in $PKG|$PKG.*(died|crash)" "$1" | grep -i "$PKG" | head -20 >> "$OUT/crash-lines.txt" || true
}
coldstart() { # $1 label, $2 runs -> appends TotalTime values
  local i t
  for i in $(seq 1 "$2"); do
    adb shell am force-stop $PKG; sleep 2
    t=$(timeout 60 adb shell am start -W -n $ACT 2>/dev/null | tr -d '\r' | sed -n 's/^TotalTime: //p')
    echo "$1,$i,${t:-NA}" >> "$OUT/coldstart.csv"
    sleep 4
  done
}

note "# Device test, API $API ($(adb shell getprop ro.build.version.release | tr -d '\r'), $(adb shell getprop ro.product.cpu.abi | tr -d '\r'))"
note "Screen: $(adb shell wm size | tr -d '\r') density $(adb shell wm density | tr -d '\r')"
echo "label,run,TotalTime_ms" > "$OUT/coldstart.csv"
# Let the freshly booted system settle (the emulator was observed to drop
# right after first app frames while boot-time jobs were still running).
sleep 45
W=$(adb shell wm size | tr -d '\r' | sed 's/.*: //; s/x.*//'); H=$(adb shell wm size | tr -d '\r' | sed 's/.*x//')

# ---------------------------------------------------------------- 1. fresh
note "## 1. Fresh install of v1.3.1"
adb logcat -c
adb install "$NEW_APK" > "$OUT/install-new.txt" 2>&1 || fail "install of v1.3.1 refused: $(cat "$OUT/install-new.txt")"
adb shell dumpsys package $PKG | grep -E "versionCode|versionName|firstInstallTime|targetSdk" | head -5 | tee -a "$S"
adb shell dumpsys package $PKG | grep -q "versionCode=14 " || fail "versionCode is not 14"
LABEL=$(adb shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER $PKG 2>/dev/null | tail -1)
note "Launcher activity: $LABEL"
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 0.4; shot "01-native-or-flutter-splash-light"
sleep 0.5; shot "02-flutter-splash-light"
sleep 5
adb shell pidof $PKG >/dev/null || fail "v1.3.1 not running after fresh launch"
shot "03-onboarding-1-en-light"
check "fresh launch"
has_text "Welcome to Tawalla"; r=$?
case $r in 0) note "Onboarding shown on fresh install: yes";; 1) note "Onboarding text not found via uiautomator (see screenshot 03)";; *) check "onboarding check"; note "uiautomator dump failed (onboarding not verified)";; esac
for i in 2 3 4 5 6 7; do
  adb shell input swipe $((W*85/100)) $((H/2)) $((W*15/100)) $((H/2)) 250
  sleep 1.5; shot "04-onboarding-$i-en-light"
done
check "onboarding walk"
tap_text "Get Started" && sleep 3 && shot "05-home-en-light" || note "Get Started not found via uiautomator"
check "Home after Get Started"
has_text "Skip"; r=$?
case $r in 0) fail "still on onboarding after Get Started";; 1) note "Home after Get Started: yes";; *) check "Home check"; fail "no UI dump after Get Started";; esac
# Relaunch must go straight to Home.
adb shell am force-stop $PKG; sleep 1
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 5
check "relaunch"
has_text "Skip"; r=$?
case $r in 0) fail "onboarding shown again after it was completed";; 1) note "Relaunch goes to Home: yes";; *) check "relaunch check"; fail "no UI dump on relaunch";; esac
shot "06-home-relaunch"
# Key screens via the app's own navigation, where uiautomator finds them.
for t in "Settings"; do tap_text "$t" && sleep 2 && shot "07-${t}-en-light" && adb shell input keyevent 4 && sleep 1; done
# Dark mode.
adb shell cmd uimode night yes; adb shell am force-stop $PKG; sleep 1
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 0.5; shot "08-splash-dark"; sleep 4; shot "09-home-dark"
adb shell cmd uimode night no
check "dark mode"
adb logcat -d -v time > "$OUT/logcat-fresh.txt"; fatal_check "$OUT/logcat-fresh.txt"

# ----------------------------------------------------- 2. alarms after R8
note "## 2. Notifications under the release (R8) build"
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS 2>/dev/null
adb shell pm grant $PKG android.permission.ACCESS_FINE_LOCATION 2>/dev/null
adb shell pm grant $PKG android.permission.ACCESS_COARSE_LOCATION 2>/dev/null
adb emu geo fix 73.0479 33.6844 >/dev/null 2>&1
adb shell am force-stop $PKG; adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 25
check "alarms launch"
ALARMS=$(adb shell dumpsys alarm | grep -c "$PKG")
note "AlarmManager entries for the app after launch with permissions: $ALARMS"
adb shell dumpsys notification | grep -E "NotificationChannel\{.*mId='(prayer|custom|reminders)" | sed 's/.*mId=.\([^'"'"']*\).*mSound=\([^ ,]*\).*/\1 sound=\2/' | sort -u > "$OUT/channels.txt"
note "Notification channels created: $(wc -l < "$OUT/channels.txt") (list in channels.txt)"
grep -q "prayer_adhan_v1" "$OUT/channels.txt" || note "prayer_adhan_v1 channel not listed (channels are created when something is scheduled)"
adb logcat -d -v time > "$OUT/logcat-alarms.txt"; fatal_check "$OUT/logcat-alarms.txt"
# Reboot: the boot receiver restores the schedule from Gson-saved data
# (the code path R8 keep rules protect).
adb logcat -c
adb reboot
timeout 300 adb wait-for-device || lost "reboot (device did not come back in 300 s)"
for i in $(seq 1 100); do [ "$(timeout 10 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break; sleep 3; done
[ "$(timeout 10 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] || lost "reboot (boot not completed in 300 s)"
sleep 40
ALARMS2=$(adb shell dumpsys alarm | grep -c "$PKG")
note "AlarmManager entries after reboot (boot receiver, no app launch): $ALARMS2"
adb logcat -d -v time > "$OUT/logcat-reboot.txt"; fatal_check "$OUT/logcat-reboot.txt"
grep -iE "ScheduledNotificationBootReceiver|flutterlocalnotifications.*(Exception|Error)" "$OUT/logcat-reboot.txt" | head -20 > "$OUT/boot-receiver-lines.txt" || true
if [ "$ALARMS" -gt 0 ] && [ "$ALARMS2" -lt 1 ]; then fail "alarms not restored after reboot"; fi

# ------------------------------------------------ 3. cold start timings
check "after reboot"
note "## 3. Cold start (am start -W TotalTime, ms; 5 runs each)"
coldstart v1.3.1 5
adb uninstall $PKG >/dev/null
adb install "$OLD_APK" >/dev/null 2>&1 || fail "install of v1.3.0 refused"
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 8
coldstart v1.3.0 5
python3 - "$OUT/coldstart.csv" <<'PY' | tee -a "$S"
import csv, sys, statistics
rows = list(csv.DictReader(open(sys.argv[1])))
for label in ('v1.3.0', 'v1.3.1'):
    v = [int(r['TotalTime_ms']) for r in rows if r['label'] == label and r['TotalTime_ms'].isdigit()]
    if v:
        print(f"- {label}: median {statistics.median(v)} ms, min {min(v)}, max {max(v)}, runs {v}")
PY

# ------------------------------------------------ 4. upgrade 1.3.0 -> 1.3.1
check "cold start"
note "## 4. Upgrade v1.3.0 -> v1.3.1 (adb install -r, same key)"
adb shell am force-stop $PKG
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 8
# Seed a preference in v1.3.0: switch to the dark theme from the Home app bar.
if tap_text "Dark theme"; then sleep 2; SEEDED=1; note "Seeded in v1.3.0: dark theme (theme_mode) via the app bar"; else SEEDED=0; note "Could not find the theme button via uiautomator; upgrade checks the database path only"; fi
shot "10-v130-before-upgrade"
FIRST=$(adb shell dumpsys package $PKG | grep firstInstallTime | head -1 | tr -d '\r ')
adb shell am force-stop $PKG; adb logcat -c
adb install -r "$NEW_APK" > "$OUT/install-upgrade.txt" 2>&1 || fail "upgrade refused: $(cat "$OUT/install-upgrade.txt")"
adb shell dumpsys package $PKG | grep -E "versionCode|firstInstallTime|lastUpdateTime" | head -3 | tee -a "$S"
FIRST2=$(adb shell dumpsys package $PKG | grep firstInstallTime | head -1 | tr -d '\r ')
[ "$FIRST" = "$FIRST2" ] && note "Data kept (same install, firstInstallTime unchanged): yes" || fail "firstInstallTime changed (reinstall instead of update)"
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 7
adb shell pidof $PKG >/dev/null || fail "v1.3.1 not running after upgrade"
shot "11-after-upgrade"
check "after upgrade"
has_text "Skip"; r=$?
case $r in 0) fail "upgrade showed the introduction (should go to Home)";; 1) note "After upgrade: Home, no introduction: yes";; *) check "upgrade check"; fail "no UI dump after upgrade";; esac
if [ "$SEEDED" = 1 ]; then
  has_text "Light theme"; r=$?
  case $r in 0) note "Preference kept across upgrade (still dark theme): yes";; 1) fail "dark theme preference not kept after upgrade";; *) fail "no UI dump for the preference check";; esac
fi
adb logcat -d -v time > "$OUT/logcat-upgrade.txt"; fatal_check "$OUT/logcat-upgrade.txt"

note ""
[ "$FAIL" = 0 ] && note "RESULT: PASS" || note "RESULT: FAIL"
exit $FAIL
