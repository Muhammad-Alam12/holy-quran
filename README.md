# Shia Islamic Companion (Flutter)

Offline-first Shia Islamic companion app: Holy Quran, duas, Mafatih al-Jinan,
ziyarat, Islamic calendar, 14 Masumeen (A.S.), prayer times, tasbeeh.

**Status: Phase 1** — architecture, theme, home dashboard, Quran (JSON
integration, surah list, reader, search, bookmarks, last read, progress).

## What's new in 1.1

- **Modern UI**: emerald & gold theme matched to the new app icon, consistent
  typography, equal-height cards and tiles, refreshed home dashboard (light and
  dark).
- **Qibla rebuilt**: smoother 50 Hz tilt-compensated compass, true-north
  correction with the World Magnetic Model 2025 (NOAA), interference and
  "hold flat" warnings, haptic feedback when aligned, distance to Makkah.
  Five styles the user can pick and keep: Classic, Arrow, Kaaba, Golden, Minimal.
- **Ask Noor (AI chat)**: questions about any ayah, surah, dua or ziyarat,
  answered by Groq's free API (streaming). Quran references in a question
  (e.g. 2:255) and dua names are looked up in the bundled data and given to
  the model as context. "Ask AI" buttons on every ayah and in every dua.
- **Search everything**: offline full-text search across the Quran, all
  duas/ziyarat/Sahifa (every line, Arabic/English/Urdu/transliteration),
  Nahj al-Balagha and Al-Kafi, with highlighted matches; opens the dua at the
  matching line.
- **Long-press to listen** (for new learners): long-press any ayah, dua line,
  search result or AI answer to hear the Arabic (normal / slow / very slow),
  tap single words to hear them, or listen to the translation. In selectable
  texts, select a word and tap **Speak**. Uses the phone's own text-to-speech.
- **New app icon** (adaptive + round).

### Groq API key (AI chat)

Create a free key at https://console.groq.com/keys, then either paste it in
the app (Ask Noor → key icon), or build it in:

```bash
flutter build apk --release --dart-define=GROQ_API_KEY=gsk_your_key
```

A key built into an APK can be extracted by anyone who has the APK, so for a
public release prefer the in-app key or a small proxy server.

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

Known limits: the Urdu in duas.pro, Nahj and Kafi reads as machine-assisted and has not been scholar-reviewed (labelled in the app). Texts without a verified source say so on their details card.

Tests: `flutter test` (data integrity + widget tests), `integration_test/app_test.dart` runs on an Android emulator in CI (`release-and-device-test.yml`), which also publishes the release APK as a GitHub release.
