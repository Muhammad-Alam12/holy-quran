# Tawalla — تولّا (Flutter)

**Tawalla** («تولّا»: love, loyalty and devotion to the Ahl al-Bayt, peace be
upon them) is an offline-first Shia Islamic app: Holy Quran, duas, Mafatih
al-Jinan, ziyarat, a'mal of the months, Islamic calendar, 14 Masumeen (A.S.),
prayer times with adhan, Qibla, tasbeeh. Formerly "Shia Islamic Companion";
the package id `com.shiacompanion.shia_companion` is unchanged so updates
install over earlier versions.

Current version: **1.3.1+14** (see CHANGELOG.md; release notes and reports in
`docs/v1.3.1/`). The name lives in one place: `AppInfo.name` /
`AppInfo.nameArabic` (generated with the version by `tool/gen_app_info.py`).

**Status: Phase 1** — architecture, theme, home dashboard, Quran (JSON
integration, surah list, reader, search, bookmarks, last read, progress).

## Run

```bash
flutter pub get
flutter run
flutter test
flutter build apk --release --split-per-abi
```

Requires a recent stable Flutter (built and checked with Flutter 3.50.1 / Dart 3.14).
Every push to `main` builds APKs in GitHub Actions (Actions tab → latest run → Artifacts).

## Quran data (assets/quran)

| File | Contents |
|---|---|
| `surahs_index.json` | 114 entries: `id`, `name` (Arabic), `transliteration`, `type` (meccan/medinan), `total_verses` |
| `chapters/{1-114}.json` | Primary source. Surah fields + `verses[]` of `{id, text (Arabic), transliteration, translation (English)}` |
| `chapters/en/index.json` | Surah list with English meaning (`translation`) |
| `chapters/ur/{1-114}.json`, `chapters/ur/index.json` | Same Arabic + Urdu `translation` |

Verified: 114 surahs, 6,236 ayahs, verse ids sequential, no empty fields, and
the Arabic is identical in every language folder. The app reads Arabic and
transliteration from `chapters/{n}.json` and only the `translation` field from
the language folder. Arabic text is never modified (search uses a separate
normalised key).

Source of this dataset: [quran-json v3.1.2](https://github.com/risan/quran-json/tree/v3.1.2) (CC BY-SA 4.0):
- Uthmani Arabic text: The Noble Qur'an Encyclopedia (quranenc.com)
- English transliteration: Tanzil.net
- English translation: Saheeh International (via Tanzil.net)
- Urdu translation: Abul A'la Maududi (via Tanzil.net)

Other languages in the original data (bn, es, fr, id, ru, sv, tr, zh) can be
added by copying `chapters/<code>/` into `assets/quran/chapters/`, declaring it
in `pubspec.yaml`, and adding an entry in `lib/core/constants/quran_languages.dart`.

Fonts: Amiri Quran, Amiri, Noto Naskh Arabic (SIL Open Font License, see `assets/fonts`).

## Architecture

```
lib/
  main.dart
  app/            routes (GetX pages) + initial binding (DI)
  core/           theme, constants, services (settings, SQLite), utils, shared widgets
  features/
    quran/
      data/         models (JSON), datasources (assets, SQLite/prefs), repository impl
      domain/       entities + repository contract
      presentation/ GetX controllers, bindings, pages, widgets
    home/presentation/
```

## Content rules
No Quranic text, dua, hadith, date or biography is generated. Sections not yet
built show an honest "arrives in Phase N" screen, never sample religious text.

## Phase 2–4: Shia content and tools (Dec 2026)

| Section | Data (bundled, offline) | Source / licence |
|---|---|---|
| Duas, Ziyarat, Sahifa Sajjadiya, Ramadan, weekly, daily | `assets/duas/` (≈410 texts) | Ahlul Bayt Treasures v1.0.1 (MIT); 135 texts replaced by duas.pro Shia Duas API (Arabic, English, transliteration, Urdu). Built by `tool/build_duas.py` + `tool/merge_duas_pro.py` |
| Per-text attribution, occasion, source book | `meta` in `assets/duas/index.json` | en.wikishia.net / duas.org pages, URL kept per entry; "partial" entries say so |
| 14 Masumeen | `assets/data/masumeen.json` | wikishia / al-islam.org references in `assets/data/SOURCES.md` |
| Shia calendar (74 events) | `assets/data/shia_events.json` | duas.org calendar, wikishia; disputed dates noted |
| Nahj al-Balagha (800 sermons/letters/sayings) | `assets/library/nahj.json` | ThaqalaynData (CC0). Human English: Sayed Ali Raza; others machine-translated and labelled |
| Al-Kafi hadith (2,245 with human English) | `assets/library/kafi.json` | ThaqalaynData (CC0). Gradings quoted from al-Majlisi / al-Behbudi |
| Prayer times, Qibla | `lib/core/utils/prayer_calc.dart` | Ja'fari method (Fajr 16°, Maghrib 4°, Isha 14°), great-circle Qibla |

Known limits: Urdu provenance is per line (`us`) and per text (`ur_status`); duas.pro Urdu is unattributed and Kafi Urdu is machine translation (labelled). See assets/data/SOURCES.md.

Tests: `flutter test` (data integrity + widget tests), `integration_test/app_test.dart` runs on an Android emulator in CI (`release-and-device-test.yml`), which also publishes the release APK as a GitHub release.

## UI polish, Paras, fonts, legal pages (Dec 2026, branch ui-polish-juz)

- **Design system**: `lib/core/theme/app_theme.dart` (light + dark ColorScheme,
  type scale, every component theme), palette in `app_colors.dart`
  (emerald #145A46, deep green #0B382E, gold #D4AF6E, warm #F8F6EF), shared
  widgets in `lib/core/widgets/ui_kit.dart` (AppCard, SectionCard,
  SectionTitle, AppButton, LoadingView, EmptyState, SheetSurface, SheetHandle).
- **Paras**: Quran screen has Surah | Para tabs. `lib/features/quran/domain/entities/juz.dart`
  holds the 30 Tanzil (Hafs) juz boundaries; a para opens the reader at its
  first ayah (mid-surah too) with a para banner (range, previous/next) and
  "Para N begins" markers.
- **Fonts**: Settings > Typography > Fonts & text size. Independent Urdu,
  English and Quran fonts and sizes (`lib/core/theme/app_typography.dart`),
  bundled OFL fonts listed in `assets/fonts/FONTS.md`.
- **Legal pages**: About, Privacy Policy, Terms, Disclaimer, Contact Us,
  Share App, App Version (`lib/features/legal/legal_pages.dart`). The version
  comes from `lib/core/constants/app_info.dart`, generated from pubspec by
  `python3 tool/gen_app_info.py` (a test fails if they disagree).


## Groq key for the AI chat (Ask Noor)

The key is never committed. Build with it in one of two ways:

```bash
flutter build apk --release --split-per-abi --dart-define=GROQ_API_KEY=gsk_...
# or, with an untracked file (listed in .gitignore):
echo '{"GROQ_API_KEY":"gsk_..."}' > dart_defines.json
flutter build apk --release --split-per-abi --dart-define-from-file=dart_defines.json
```

CI (`.github/workflows/build-apk.yml`) reads the repository secret
`GROQ_API_KEY`. A key typed in the app (Ask Noor → key icon) overrides the
built-in one.
