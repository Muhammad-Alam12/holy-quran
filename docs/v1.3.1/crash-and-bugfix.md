# v1.3.1 crash audit and bug fixes

Scope: start-up, navigation, readers, JSON loading, sqflite, audio, notifications/alarms, location/sensors, lifecycle, SDK levels. Method: code review of every service and loader in `lib/`, plus device evidence from the CI emulators (logcat, see `test-results.md`). Nothing below is called an app crash without a stack trace; emulator problems are reported separately.

## Fixed in v1.3.1
| Area | Problem (v1.3.0) | Fix | Evidence |
|---|---|---|---|
| Start-up | `CalendarService.init()` runs before `runApp`; a missing or malformed `shia_events.json` threw and the app never drew its first frame | Load guarded; a bad event entry is skipped, a bad file leaves the calendar empty (`lib/features/calendar/calendar.dart`) | Code review; covered by existing calendar tests (data unchanged) |
| Start-up / sqflite | `DatabaseService.init()` before `runApp`; an `openDatabase` failure (full storage, damaged file) stopped start-up | Falls back to an in-memory database for the session; the file is left untouched so nothing is deleted (`lib/core/services/database_service.dart`, `persistent` flag) | Code review |
| Masumeen list | `MasumeenController._load` had `try/finally` without `catch`: a JSON error became an unhandled async error | Caught and logged; list stays empty | Code review |
| Duas & ziyarat by Masoom | A load error left an endless spinner (`FutureBuilder` checked only `hasData`) | Shows the standard error state "Could not load this section." (English + Urdu) | Code review |
| Notifications under R8 | flutter_local_notifications saves scheduled notifications with Gson and restores them from the boot receiver; the app had no keep rules of its own (relied on Gson's bundled rules) | `android/app/proguard-rules.pro`: keep FLN model classes + Gson `TypeToken`/`Signature` rules; shrinking stated in `build.gradle.kts` | Code review; release build verified to keep `drawable/ic_stat_notify` and both adhan raw resources (CI `aapt` check). **The on-device reboot check (alarms counted before/after reboot) did not run** — emulator lost first, see below |
| Adhan preview | Depended on `audioplayers` playing a Flutter-asset copy | Plays the `res/raw` file with `MediaPlayer` (USAGE_MEDIA) via `shia_companion/sound`; every failure returns `false` and resets the play button; player released on stop, completion and `onDestroy` | Code review. **The integration test that asserts playback starts and stops on a device did not run** (emulator lost first) |

## Reviewed, no change needed
- **Notification permission (Android 13+)**: requested only from the Home setup card / Settings (`requestNotificationPermission`); the introduction asks for nothing (asserted in `test/v131_test.dart`). Scheduling checks `areNotificationsEnabled()` and schedules nothing when denied.
- **Exact alarms (Android 12–16)**: `SCHEDULE_EXACT_ALARM` (maxSdk 32) + `USE_EXACT_ALARM`; `canScheduleExactNotifications()` decides between `exactAllowWhileIdle` and `inexactAllowWhileIdle`, so a missing grant degrades instead of throwing. Note for Play publication: Google Play restricts `USE_EXACT_ALARM` to alarm/calendar apps; an adhan app usually qualifies, but the declaration form must be filled (owner action).
- **Boot / update**: `ScheduledNotificationBootReceiver` handles BOOT_COMPLETED, MY_PACKAGE_REPLACED, QUICKBOOT_POWERON; the app also re-plans all alerts on every start.
- **Foreground services (Android 14+)**: the app starts none. geolocator declares a `location`-type service but it is only bound, never started in the foreground (no foreground notification config is passed), so no FOREGROUND_SERVICE_* permission is needed.
- **Location / sensors (Qibla)**: every geolocator call is in try/catch with a 20 s timeout; denied/disabled states map to results shown in the UI; no sensor → compass shows its fallback (existing tests in `test/prayer_qibla_test.dart`).
- **JSON readers**: Quran chapter parsing runs in `compute()`; dua repository, a'mal and library loaders already catch and show error states.
- **Lifecycle**: `PrayerService` observer removed in `onClose`; ticker cancelled; resume refreshes permissions and reschedules.
- **SDK levels**: compileSdk 37, targetSdk 36 (Android 16), minSdk 24 (Flutter defaults; verified with `aapt dump badging` in CI). Edge-to-edge (enforced from target 35) is handled by Flutter's SafeArea usage; predictive back: the introduction uses `PopScope` (back goes to the previous page).
- **No INTERNET permission**: checked on every APK in CI (`aapt dump permissions`).

## Device evidence (CI emulators, v1.3.1 release APK)

Runs 47681144732, 47690695912, 47692873145 on `v1.3.1-final` (API 34 and 35, x86_64, release APK). Logs, screenshots and
host data: `work/ci/run1|run2|run3/device-api34|35/`.

* Fresh install, launch, splash, the 7-page introduction and the tap on "Get Started" worked on both API levels in all three
  runs; Home was drawn (`05-home-en-light.png`). **No app crash**: no `FATAL EXCEPTION`, ANR, `Fatal signal` or tombstone
  for `com.shiacompanion.shia_companion` in any logcat (`grep` in `logcat-live.txt`, 6 jobs).
* Everything after Home (relaunch, dark mode, alarms + reboot, cold start, upgrade from v1.3.0, integration test with the adhan
  preview) **was not executed**, because the emulator process exited within ~1–2 s of Home appearing.

## Known emulator issue (not an app crash, cause not established)
* Symptom: adb `offline` → `device not found`; `adb emu kill` → port 5554 refused (qemu gone). The streamed logcat just stops.
* Host data (run 47692873145): qemu RSS steady ~4.6 GB with ~10.4 GB host memory free up to its exit; no OOM kill,
  segfault or trap in `dmesg`; no minidump from the emulator's crash handler. So it is neither host memory pressure nor a
  crash the emulator recorded.
* Not changed by: 4 GB guest RAM, `-no-snapshot`, a 45 s settle wait after boot, `-gpu guest` (v1.3.0 run 47665780169) or
  turning host Vulkan off (`-feature -Vulkan`, runs 47690695912/47692873145).
* Same emulator 37.3.10.0, runner image and Flutter 3.50.2 passed for commit 3fb1dda on 2026-12-05 (run 47481946371),
  before the v1.3.0 Home redesign; v1.3.0 (95738ca) already showed the failure in three runs. v1.3.1 does not change Home's
  hero card or layout, so this is inherited from v1.3.0, not introduced by v1.3.1.
* Open: reproduce on a physical phone (Home after the introduction; then the reboot/alarm, upgrade and adhan-preview checks
  of `tool/ci/device_test.sh`), or on a local emulator with `-verbose -show-kernel` to see why qemu exits.
