# Tawalla v1.3.1 — size comparison (v1.3.0 vs v1.3.1)

Measured by CI, not estimated. Both versions built in the same workflow run with the same toolchain
(GitHub-hosted ubuntu runner, Flutter stable 3.50.2, `flutter build apk --release`,
`--split-per-abi`, `flutter build appbundle --release`):

* v1.3.1: branch `v1.3.1-final`, commit `9480eccfaecc25ad0c97d0d6002e8f1e5101e7e0`, job `build`
* v1.3.0: tag `v1.3.0` (commit 95738ca) rebuilt in job `baseline` of the same run
* Run: https://github.com/Muhammad-Alam12/holy-quran/actions/runs/47692873145
* Raw data: `ci-evidence/sizes-v1.3.0.csv`, `ci-evidence/sizes-v1.3.1.csv` (`stat -c %s`, bytes)

## File sizes (bytes)

| Artifact | v1.3.0 | v1.3.1 | Change |
|---|---:|---:|---:|
| Universal APK | 74,150,337 (70.72 MiB) | 72,477,600 (69.12 MiB) | -1,672,737 (-2.26%) |
| arm64-v8a APK | 34,706,148 (33.10 MiB) | 33,049,799 (31.52 MiB) | -1,656,349 (-4.77%) |
| armeabi-v7a APK | 32,670,182 (31.16 MiB) | 30,931,891 (29.50 MiB) | -1,738,291 (-5.32%) |
| x86_64 APK | 36,072,618 (34.40 MiB) | 34,350,723 (32.76 MiB) | -1,721,895 (-4.77%) |
| App Bundle (AAB) | 72,253,329 (68.91 MiB) | 70,528,398 (67.26 MiB) | -1,724,931 (-2.39%) |

Download size from Google Play (per-device split APKs generated from the AAB) was not measured:
that needs a Play Console upload or `bundletool get-size total` with a device spec, which was not run.

## Where the bytes went (universal APK, every entry, compressed bytes)

Computed from the two universal APKs themselves (zip central directory, compressed size), grouped; only groups that changed are listed.

| Entry / group | v1.3.0 | v1.3.1 | Change |
|---|---:|---:|---:|
| `assets/flutter_assets/assets/audio/adhan_sobhdel.ogg` | 1,310,721 | 0 | -1,310,721 |
| `assets/flutter_assets/assets/audio/adhan_sobhdel_short.ogg` | 172,881 | 0 | -172,881 |
| `assets/flutter_assets/assets/fonts/Inter-Bold.ttf` | 166,472 | 103,724 | -62,748 |
| `assets/flutter_assets/assets/fonts/Inter-Regular.ttf` | 162,213 | 100,153 | -62,060 |
| `assets/flutter_assets/assets/fonts/Poppins-Regular.ttf` | 71,868 | 17,196 | -54,672 |
| `assets/flutter_assets/assets/fonts/Poppins-Bold.ttf` | 71,000 | 16,962 | -54,038 |
| `assets/flutter_assets/assets/fonts/Roboto-Bold.ttf` | 94,999 | 55,542 | -39,457 |
| `assets/flutter_assets/assets/fonts/Roboto-Regular.ttf` | 92,606 | 54,587 | -38,019 |
| `lib/armeabi-v7a/libapp.so` | 9,421,384 | 9,405,000 | -16,384 |
| `assets/flutter_assets/NOTICES.Z` | 108,110 | 107,942 | -168 |
| `assets/duas/ (other files)` | 2,159,702 | 2,159,677 | -25 |
| `assets/data/ (other files)` | 197,240 | 197,248 | +8 |
| `(other)` | 225,063 | 225,278 | +215 |
| `resources.arsc` | 240,044 | 245,036 | +4,992 |
| `classes.dex` | 620,360 | 627,161 | +6,801 |
| `res/ (other resources)` | 132,250 | 183,557 | +51,307 |
| `lib/arm64-v8a/libapp.so` | 8,520,664 | 8,586,200 | +65,536 |
| **all entries (compressed)** | 73,834,685 | 72,152,371 | -1,682,314 |

Reading the table:
* `assets/flutter_assets/assets/audio/adhan_sobhdel.ogg` (1,310,721 B) and `adhan_sobhdel_short.ogg` (172,881 B) are gone:
  the adhan recordings now ship once, as Android `res/raw` (shrunk names `res/SI.ogg`, `res/VW.ogg`), and the in-app
  preview plays those through MainActivity. This is the bulk of the saving (≈1.48 MB per APK).
* Inter / Roboto / Poppins are smaller after the Latin subset (together about −311 KB compressed, see table).
* The `audioplayers` package was removed (its Java classes and Dart code are gone); `classes.dex` still grows slightly with the
  new splash, sound channel and R8 keep rules; `libapp.so` (Dart AOT) changes per ABI with the new screens (splash, introduction).
* `res/` grows by about 51 KB (new adaptive launcher icon, monochrome layer, Android 12+ splash and launch-screen drawables in light and night variants); `resources.arsc` +5 KB for the new strings (Arabic-script launcher label, splash themes).
* Package id `com.shiacompanion.shia_companion` unchanged; signing certificate identical: the v2 signer certificate SHA-256 is
  `592f3571f99774a20c39c19ea0bb2946f1a76584ff0b8d4f50947132339c2d21` in the v1.3.0 universal APK and in all four v1.3.1 APKs
  (read from the APK Signing Block with `tool/ci/apk_cert.py`). No `android.permission.INTERNET` in either manifest.
* Arabic, Urdu and Qur'an fonts and all religious data files are byte-identical in size (unchanged except the 30 committed text corrections, which are a few bytes).
