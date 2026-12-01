# Shia Islamic Companion (Flutter)

Offline-first Shia Islamic companion app: Holy Quran, duas, Mafatih al-Jinan,
ziyarat, Islamic calendar, 14 Masumeen (A.S.), prayer times, tasbeeh.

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
