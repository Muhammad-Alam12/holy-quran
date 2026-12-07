# Tawalla v1.3.1 — performance

Short version: the planned cold-start comparison (v1.3.1 vs v1.3.0, `adb shell am start -W` TotalTime, 5 runs each on
Android 14 and 15 emulators) **was not measured**. The CI emulator process exits as soon as Home is drawn (see
`test-results.md`), which happens before the cold-start section of `tool/ci/device_test.sh` runs, in all three CI runs on
this branch. No physical device was available. Nothing below is a cold-start number.

## What was measured

### First launch right after a fresh install (v1.3.1 only, not a comparison)
`ActivityTaskManager: Displayed com.shiacompanion.shia_companion/.MainActivity` from the device logcat, one sample per job,
x86_64 emulator with software rendering (SwiftShader), 2 vCPU, 4 GB, launched by `monkey` straight after `adb install`
(includes first-run profile installation and the first-ever Dart/engine start, so it is slower than a normal cold start):

| Run | API 34 (Android 14) | API 35 (Android 15) |
|---|---:|---:|
| 47681144732 (42e757d) | 1,382 ms | 3,146 ms |
| 47690695912 (2f054ec) | 1,866 ms | 2,601 ms |
| 47692873145 (9480ecc) | 2,228 ms | 1,115 ms |

n = 3 per API level; range 1.1–3.1 s. The spread (×2–3 between identical builds) shows emulator noise dominates; these
numbers say nothing about v1.3.1 vs v1.3.0 and should not be quoted as an improvement. "Displayed" is the first frame of
the activity (the Android splash window hands over), not "Home is usable".

### Size (measured, see `size-comparison.md`)
Universal APK 74,150,337 → 72,477,600 bytes (−1,672,737, −2.26 %); arm64-v8a APK −1,656,349 bytes (−4.77 %); AAB −1,724,931 bytes.

### Tests that guard performance-related behaviour (executed, passed in CI)
`flutter test` 1,275 passed (run 47692873145). They cover behaviour, not timing: e.g. the Flutter splash never waits on
data, the introduction asks for no permission, reused typography styles produce the same rendering (golden renders in
`renders-v130/` and `renders-v131/`). No benchmark or frame-timing test exists in the suite.

## Start-up changes in v1.3.1 (code, not measured)
* Settings, calendar data and notification set-up are started together before `runApp` (`lib/main.dart`) instead of one
  after another, overlapping with the orientation call and the database-exists check; the database opens once settings are
  ready. The time-zone database (`initializeTimeZones`) now loads only before the first schedule (`NotificationService._ensureTimeZones`).
* A missing/damaged events file, a database that cannot be opened (falls back to an in-memory database for the session) or
  a damaged Masoom data file no longer block the first frame or leave an endless spinner (see `crash-and-bugfix.md`).
* Android 12+ system splash plus a 0.75 s Flutter splash drawn in code (no image decode); it never waits on data.
* Typography styles are cached while font settings are unchanged (fewer `TextStyle` allocations per ayah/line while scrolling).
* One fewer plugin at start-up (`audioplayers` removed; the adhan preview uses a small `MethodChannel` in MainActivity).

Expected effect: the first frame should not be slower than v1.3.0 and may be slightly faster on slow storage; this is a
code-reading expectation only.

## Unmeasured (open)
* Cold start v1.3.1 vs v1.3.0 (`am start -W` TotalTime, ≥5 runs each) — blocked by the emulator issue; measure on a phone:
  `adb shell am force-stop com.shiacompanion.shia_companion; adb shell am start -W -n com.shiacompanion.shia_companion/.MainActivity`
  repeated 10× per version.
* Frame timings while scrolling the Qur'an / dua readers (`flutter run --profile`, DevTools) — not run.
* Memory use — not measured.
