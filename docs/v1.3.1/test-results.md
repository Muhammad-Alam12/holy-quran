# Tawalla v1.3.1 — test results

Branch `v1.3.1-final`. Reported head for code and CI evidence: **`9480eccfaecc25ad0c97d0d6002e8f1e5101e7e0`**
(app code identical to `4e15fe6`; the two commits after it change only `tool/ci/*` and the workflow).
Nothing below is reported as passed unless a CI job executed it; "not run" means not executed.

## Summary

| Check | Result | Where |
|---|---|---|
| `flutter analyze` | **Pass** — "No issues found!" | run 47692873145, job `build` |
| Latin font subset covers every Latin code point used (`tool/fonts/subset_latin.py --check`) | **Pass** | same job |
| Unit + widget tests (`flutter test --reporter expanded`) | **Pass — 1,275 passed, 0 failed, 0 skipped** | same job, `flutter-test.log` |
| Release build: universal APK, 3 per-ABI APKs, AAB | **Pass** | same job |
| APK checks: signature verifies (v2), label `Tawalla`, package `com.shiacompanion.shia_companion`, universal versionCode 14, no INTERNET permission, adhan raw resources + notification icon kept | **Pass** (the step's `grep -q` assertions) | same job, `ci-evidence/apk-verify.txt` |
| Same signing certificate as v1.3.0 | **Pass** — v2 signer cert SHA-256 `592f3571…9c2d21` in v1.3.0 and all four v1.3.1 APKs | computed locally, `tool/ci/apk_cert.py` |
| v1.3.0 baseline rebuilt from tag `v1.3.0` | **Pass** | run 47692873145, job `baseline` |
| "Build APK" workflow (analyze, test, split APKs) | **Pass** | run 47692873094 |
| Device test API 34 (Android 14) | **Fail — infrastructure (emulator process lost)**; app results partial, see below | run 47692873145, job `device-test (34)` |
| Device test API 35 (Android 15) | **Fail — infrastructure (emulator process lost)**; app results partial | run 47692873145, job `device-test (35)` |
| Integration test on device (`integration_test/app_test.dart`, includes adhan preview play/stop) | **Not run** (emulator gone before it starts) | — |
| Release job | **Skipped** (needs `device-test`) | — |

Test count history on this branch: 1,242 passed at `42e757d` (run 47681144732); 1,275 at `2f054ec` (run 47690695912) and `9480ecc` (run 47692873145) — the +33 are the content-correction tests added in `4e15fe6`.

## Exact commands (from `.github/workflows/release-and-device-test.yml`)

```
flutter pub get
flutter analyze
pip install fonttools && python3 tool/fonts/subset_latin.py --check
V130_SCREENS_DIR=$PWD/evidence/renders-v130 V131_SCREENS_DIR=$PWD/evidence/renders-v131 flutter test --reporter expanded
flutter build apk --release ; flutter build apk --release --split-per-abi ; flutter build appbundle --release
apksigner verify --verbose --print-certs <apk> ; aapt dump badging <apk> ; aapt dump permissions <apk> ; aapt dump resources <apk>
# device-test job (reactivecircus/android-emulator-runner@v2, x86_64 google_apis, 4 GB RAM, 8 GB disk,
#   -no-window -gpu swiftshader_indirect -feature -Vulkan -noaudio -no-boot-anim -camera-back none -no-snapshot)
bash tool/ci/run_device_ci.sh   # = tool/ci/device_test.sh, then flutter test integration_test/app_test.dart -d emulator-5554
```

## CI runs on this branch (all URLs under https://github.com/Muhammad-Alam12/holy-quran/actions/runs/)

| Run | Head | build | baseline | device-test 34 | device-test 35 | release |
|---|---|---|---|---|---|---|
| [47681144732](https://github.com/Muhammad-Alam12/holy-quran/actions/runs/47681144732) | 42e757d | success | success | cancelled at 75-min timeout (emulator lost at Home; old script then waited forever in `adb wait-for-device`) | same | skipped |
| [47690695912](https://github.com/Muhammad-Alam12/holy-quran/actions/runs/47690695912) | 2f054ec (+ host Vulkan off, lost-emulator detection) | success | success | failure: EMULATOR LOST "Home after Get Started" | failure: same | skipped |
| [47692873145](https://github.com/Muhammad-Alam12/holy-quran/actions/runs/47692873145) | 9480ecc (+ host memory / dmesg capture) | success | success | failure: EMULATOR LOST "Home check" | failure: EMULATOR LOST "Home after Get Started" | skipped |

Job links for the reported head: build https://github.com/Muhammad-Alam12/holy-quran/actions/runs/47692873145/job/146219129402 ·
baseline …/job/146219129706 · device-test (34) …/job/146224065234 · device-test (35) …/job/146224065261 · release …/job/146225344703 (skipped).

## Device test, step by step (run 47692873145; runs 47681144732 and 47690695912 identical up to the same point)

| Step | API 34 | API 35 |
|---|---|---|
| Emulator boots | yes | yes |
| Fresh install of v1.3.1 universal APK | **Pass** (`versionCode=14`, `versionName=1.3.1`, targetSdk 36) | **Pass** |
| Launcher resolves `.MainActivity` | **Pass** | **Pass** |
| Splash shown (screenshots 01/02) | **Pass** (device screenshots) | **Pass** |
| Introduction on fresh install ("Welcome to Tawalla" found by uiautomator) | **Pass** | **Pass** |
| Swipe through 7 introduction pages (screenshots 03–04-7) | **Pass** (all 7 pages captured) | **Pass** |
| Tap "Get Started" → Home | Home drawn (screenshot `05-home-en-light.png` in run 47692873145 and run 47681144732 API 35), **then the emulator process exits within ~1–2 s** | same |
| Relaunch goes to Home, dark mode, Settings | **Not run** (emulator gone) | **Not run** |
| Alarms with permissions, notification channels, alarms restored after reboot | **Not run** | **Not run** |
| Cold start v1.3.1 vs v1.3.0 (`am start -W`, 5 each) | **Not run** (coldstart.csv has only its header) | **Not run** |
| Upgrade v1.3.0 → v1.3.1 keeping data / preference | **Not run** | **Not run** |
| Integration test (incl. adhan preview play/stop via `shia_companion/sound`) | **Not run** | **Not run** |

## Why the device jobs fail: emulator infrastructure, triggered when Home draws

Evidence (files in `work/ci/run1|run2|run3/device-api3x/`):
* adb goes `offline`, then `device 'emulator-5554' not found`; the runner's `adb emu kill` gets `could not connect to TCP port 5554: Connection refused` — the qemu process is gone, not just the app.
* No `FATAL EXCEPTION`, `ANR`, `Fatal signal` or tombstone for the app in any logcat; the streamed logcat simply stops.
* Host side (run 47692873145, `host-mem.txt`, 2-s samples): qemu RSS steady at ~4.6 GB, 10.4 GB host memory available until the sample where qemu is absent; `dmesg` has no OOM kill, segfault or trap; the emulator's crash handler wrote no minidump (`emu-crash-37.3.10.db` holds only `settings.dat`); netsim logs only that the emulator's streams closed.
* Deterministic: 6 of 6 device jobs on this branch lose the emulator right as Home draws; the 3 v1.3.0 runs earlier today (47660000292, 47663778073, 47665780169 — the last with `-gpu guest`) lost it within ~4–20 s of launch, where v1.3.0 (no introduction) opens straight on Home. Turning off host Vulkan (`-feature -Vulkan`, meant to move Impeller to OpenGL ES; the backend actually used was not confirmed in logcat) did not change it.
* The same emulator build (37.3.10.0), runner image (ubuntu-26.04) and Flutter 3.50.2 passed install + launch + the integration test on 2026-12-05 for commit 3fb1dda (run 47481946371), whose Home predates the v1.3.0 redesign. So something the redesigned Home does (already in v1.3.0, unchanged in v1.3.1) makes this emulator configuration exit. Which call is not established.

Interpretation: no app crash was observed (no Java/Dart/native crash of the app process). It is not proven that real devices are unaffected; no physical device was available in this session.
