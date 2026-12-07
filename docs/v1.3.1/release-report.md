# Tawalla (تولّا) v1.3.1 — release report

Date: 6 December 2026. Repository `Muhammad-Alam12/holy-quran`, branch `v1.3.1-final`.
App code head: `4e15fe6` (content corrections) on top of `42e757d` (v1.3.1 code). CI/report head at the time of writing:
`9480ecc`; the docs commit that adds this report follows it (see `test-results.md` for the run on the final head).
Package `com.shiacompanion.shia_companion`, versionName 1.3.1, versionCode 14 (per-ABI 1014/2014/4014 by Flutter's split
scheme), minSdk 24, targetSdk 36. Untouched: `main`, `v1.3.0-redesign`, tag `v1.3.0` and its release, package id, signing key.

## Status at a glance

| Area | Status |
|---|---|
| Analyzer | Pass — no issues |
| Unit/widget tests | Pass — 1,275 passed, 0 failed |
| Release build (universal, arm64-v8a, armeabi-v7a, x86_64 APKs; AAB) | Pass |
| Signing | Same certificate as v1.3.0 (SHA-256 `592f3571f99774a20c39c19ea0bb2946f1a76584ff0b8d4f50947132339c2d21`) |
| No INTERNET permission | Pass (CI `aapt` check + manifest scan) |
| Size | Universal APK −1,672,737 B (−2.26 %); arm64 APK −1,656,349 B (−4.77 %); AAB −1,724,931 B |
| Device tests (Android 14/15 emulators) | **Infrastructure failure**: emulator process exits as Home draws; install, splash and 7-page introduction verified on device; alarms/reboot, upgrade, cold start, adhan preview **not run** |
| Cold start v1.3.0 vs v1.3.1 | **Not measured** |
| GitHub release v1.3.1 (prerelease) | **Not published** — the workflow's release job requires green device tests |
| Content corrections | 30 of 34 audited Arabic corrections applied (4 missing passages documented, not inserted) |
| Name check "Tawalla" | No conflicting app found; formal trademark search still recommended |

## 1. What changed in v1.3.1
* **Name**: Tawalla / تولّا everywhere (title, splash, introduction, Home app bar, About, share text, launcher label;
  Arabic-script label for Urdu/Arabic phones). New adaptive icon with monochrome layer.
* **Splash and introduction**: Android 12+ system splash plus a short Flutter splash; a 7-page introduction (English and
  Urdu RTL) shown only on a fresh install; upgrades from 1.3.0 go straight to Home; no permission asked in the introduction.
* **Size**: adhan recordings bundled once (`res/raw`), preview through MainActivity; `audioplayers` removed; Latin fonts
  subset; R8/resource shrinking with keep rules.
* **Stability**: start-up guarded against bad events file, unopenable database (in-memory fallback, file untouched) and bad
  Masoom data; endless-spinner fix; R8 keep rules for scheduled-notification restore after reboot.
* **Content**: 30 Arabic text corrections (letter/word typos, Latin letters inside Arabic, duplicated words, split words,
  detached vowel signs) — each listed with source in `content-corrections-applied.md`; Disclaimer gains Tanzil terms and
  Wikimedia Commons links.

## 2. Content verification (summary of `content-verification.md`)
* Qur'an Arabic: 114 surahs / 6,236 ayahs; consonantal text identical to Tanzil Uthmani in every ayah; juz boundaries match.
  Low finding: open-tanween marks normalised to ordinary tanween in 3,518 ayahs (letters unchanged).
* Qur'an Urdu (Maududi, Tanzil `ur.maududi`): verified for all 114 surahs.
* Duas/ziyarat/munajat Arabic (418 records): Verified 322, Unverified 73, Corrected-proposed 20 (34 corrections), Incomplete 3.
* Monthly a'mal 164, 14 Masumeen dates/places 14, Shia calendar events 74: all verified.
* Of the 34 proposed corrections, 30 are applied in v1.3.1; the 4 "missing passage" items are documented, not inserted.

## 3. Size (`size-comparison.md`)

| Artifact | v1.3.0 (bytes) | v1.3.1 (bytes) | Change |
|---|---:|---:|---:|
| Universal APK | 74,150,337 | 72,477,600 | −1,672,737 (−2.26 %) |
| arm64-v8a APK | 34,706,148 | 33,049,799 | −1,656,349 (−4.77 %) |
| armeabi-v7a APK | 32,670,182 | 30,931,891 | −1,738,291 (−5.32 %) |
| x86_64 APK | 36,072,618 | 34,350,723 | −1,721,895 (−4.77 %) |
| AAB | 72,253,329 | 70,528,398 | −1,724,931 (−2.39 %) |

Both built in CI run 47692873145 with the same toolchain. The saving is mostly the duplicate adhan audio (≈1.48 MB) and the
Latin font subset (≈0.31 MB), partly offset by new icon/splash resources (+51 KB) and code.

## 4. Tests (`test-results.md`)
* CI run 47692873145 (head 9480ecc): build ✔, baseline ✔, device-test 34 ✘ (infra), device-test 35 ✘ (infra), release skipped.
* `flutter analyze`: no issues. `flutter test`: 1,275 passed.
* On the emulators (3 runs × 2 API levels): fresh install ✔, versionCode 14 ✔, launcher activity ✔, splash ✔, introduction
  shown on fresh install ✔, all 7 pages ✔, Get Started → Home drawn ✔ — then the emulator process exits. No app crash in any log.

## 5. Performance (`performance.md`)
Cold start v1.3.0 vs v1.3.1 was **not measured** (blocked by the emulator issue). First-launch-after-install "Displayed"
times on the emulators: 1.1–3.1 s (n = 3 per API level, v1.3.1 only, noisy; not a comparison). Start-up code changes are
listed; their effect is unmeasured.

## 6. Crash audit (`crash-and-bugfix.md`)
Six fixes (start-up guards, database fallback, Masoom loader, endless spinner, R8 keep rules for notifications, adhan preview
via `res/raw`). Device verification of the notification-restore and adhan-preview fixes is still open.

## 7. Naming (`naming-check.md`)
No app named Tawalla found on Google Play/App Store via search results; the word is a general religious term — a formal
trademark search is recommended before store publication.

## 8. Open items
1. **Device tests**: find why the emulator (37.3.10, SwiftShader, ubuntu-26.04 runner) exits when Home draws — inherited
   from v1.3.0, passed on 2026-12-05 before the Home redesign. Next steps: run `tool/ci/device_test.sh` against a physical
   phone over adb, or a local emulator with `-verbose -show-kernel`; or try a different system image (e.g. `default`
   instead of `google_apis`, or API 33).
2. **Release**: once the device jobs pass, dispatch "Release APK + emulator test" on `v1.3.1-final` with `publish=true`; it
   creates prerelease v1.3.1 with the four APKs, the AAB and SHA256SUMS. Then attach the reports zip.
3. Cold start, frame timing and memory measurements on a phone.
4. Play Store: `USE_EXACT_ALARM` declaration; formal trademark search for "Tawalla".

## 9. Screenshots

Device (Android 14 emulator): splash, introduction page 1 (EN), Home.

![splash](screenshots/device-api34/02-flutter-splash-light.png) ![introduction EN](screenshots/device-api34/03-onboarding-1-en-light.png) ![home device](screenshots/device-api34/05-home-en-light.png)

Widget-test renders: introduction page 1 (Urdu), Home light, Home dark, Qur'an reader.

![introduction UR](screenshots/v131-renders/onboarding-1-ur-light-360x800.png) ![home light](screenshots/v131-renders/home-en-light-360x800.png) ![home dark](screenshots/v131-renders/home-en-dark-360x800.png) ![reader](screenshots/key-screens/surah-reader_1-en-light.png)

## 10. Files
`docs/v1.3.1/` in the repository: this report, `test-results.md`, `size-comparison.md`, `performance.md`,
`crash-and-bugfix.md`, `content-verification.md` (+ `.csv`, `.pdf`), `content-corrections-applied.md`, `naming-check.md`,
`ci-evidence/`, `screenshots/`.
