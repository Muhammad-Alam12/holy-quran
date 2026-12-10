# Changelog

## 1.7.0+19 — Fixes only: Dua reader style, AI language, TTS, action ads, one banner, no ads while reading (December 2026)

Installs over 1.6.0 (same package and signing key, versionCode 19). No data,
database or content change.

- Dua / Ziyarat reader lines use the Quran reader's card style (number pill,
  listen button, gold rule, translation panel, same Arabic size and line
  height, RTL). Text, bookmarks, favourites and navigation unchanged. The
  Quran reader itself is untouched.
- Ask Noor al-Guide answers in the selected language: the language is sent
  to Groq with every request (Urdu → whole answer in Urdu; English →
  English); Arabic source text is kept as is.
- Text to speech: pause / resume / stop, no overlapping playback (each
  reading is a session), long texts split, missing voices reported.
- Interstitials after actions (when the screen's `<screen>_inter` switch is
  on and pacing allows, after the action is done): Search ayahs, Bookmark,
  Add to favourites, Prayer times → My alarms, Add alarm, Save alarm, Create
  / Save tasbeeh. Counted once per tap; an action that also closes its
  screen counts once.
- One banner in the whole app at a time (Home's tab banner only while Home
  is on top; a global banner registry pauses and releases hidden banners).
- No ads while reading the Quran or a dua / ziyarat, or in an active AI chat
  (these win over Remote Config). `ads_excluded_routes` adds more screens.
- Home: the four large shortcut cards (Holy Quran, Duas & Ziyarat, Qibla,
  14 Masumeen) removed; 14 Masumeen gets its own icon in Knowledge.
- Onboarding banner: the ads SDK now starts alongside (not after) location
  and alarm scheduling, so the introduction's banner can appear.
- One centralized Remote Config JSON (`firebase/remote_config.json`, into
  the `ads` parameter) with `ads_enabled`, `interstitial_enabled`,
  `app_open_*`, `interstitial_min_seconds`, `ads_max_content_rating`, AI and
  link keys. `all`, `allads` and `ads_enabled` must all be 1 for any ad.
- No Groq key in the source any more: build-time CI secret, Remote Config,
  or (recommended) a backend proxy URL in `groq_api_url`.
- CI: `.github/workflows/v170-shia.yml`.

## 1.6.0+18 — Ads with Firebase switches, Donate now, new Home shortcuts (December 2026)

Installs over 1.5.0 (same package and signing key, versionCode 18).

- **Ads (Google AdMob)**, placed by the Play / AdMob policies: app open
  ad on the splash and on return to the app; banner and interstitial on the
  introduction; a bottom banner on every screen and tab; "Sponsored"
  native cards on Home and Duas; an interstitial when leaving a screen
  (one shared frequency cap). Google UMP consent where required, with "Ad
  privacy options" in Settings.
- **Firebase switches**: one Remote Config JSON parameter `ads`
  (firebase/ads.json) with the global keys `all`, `allads` (master),
  `banner`, `interstitial`, `native`, `app_open`, `rewarded` (formats),
  `interstitial_interval` (an interstitial on every Nth screen close, 3),
  `app_open_interval` (seconds between app open ads, 30), `banner_refresh`
  (seconds between banner reloads, min 30, 0 = none, 60) and `test_mode`
  (Google test units even in the store build), then every placement by
  screen as `<place>_<format>`: `splash_app_open` (alias `splash_inter`),
  `resume_app_open`, `onboarding_banner`, `onboarding_inter`,
  `home_banner`, `home_native`, `exit_inter`, `<screen>_banner`,
  `duas_native`, `<screen>_inter` for all 28 screens, `rewarded_support`.
  A placement shows only when all, allads, its format and its own key are
  1. Old names (`all_ads`, `banner_<screen>`, `inter_onboarding`, ...) are
  read as aliases. Ad unit IDs and Donate stay in `app_config`. See
  firebase/README.md. Works with no Firebase at all (defaults = ads.json).
- **Exit dialog**: back on Home asks "Exit app?" with a native ad
  (`exit_inter`; AdMob does not allow an interstitial on exit).
- **Rewarded**: "Support us by watching an ad" in Settings and on the
  Donate card shows a rewarded ad only when tapped, then thanks the user.
- **Donate now**: a card on Home and an entry in Settings that open an
  e-mail to the developer (no payment in the app). Hidden unless
  `donate_enabled` is 1.
- **Duas**: the four entry tiles (14 Masumeen, Islamic Calendar, By Masoom,
  A'mal of the months) are now exactly the same size.
- **Home**: four large gradient shortcuts (Quran, Duas & Ziyarat, Qibla,
  14 Masumeen) under the search bar.
- Privacy policy declares AdMob and Firebase Remote Config.
- **Pure voice per language**: Arabic is read only with the Arabic voice,
  Urdu only with the Urdu voice (Arabic words inside an Urdu translation
  are no longer switched to the Arabic voice; honorifics and Muqatta'at
  are still read in full in Urdu) and English only with the English voice.
  If a voice is missing the app says how to install it instead of using
  another language's voice. Every listen button passes the language of its
  field (Arabic text, Urdu or English translation) instead of guessing.
- **Listen and Ask AI in every reader**: a headphones "Listen" button in
  the top bar plays the whole text in Arabic / Urdu / English (only the
  languages it has), with stop, in the dua & ziyarat reader, Nahj
  al-Balagha, Al-Kafi chapters (and on each hadith), the a'mal of the
  months and the 14 Masumeen pages. A visible sparkle "Ask AI" button
  next to it opens the AI chat about that text. Long-press on a line still
  opens the line's listen sheet.
- Tests: emulator tests for every placement and its key, all / allads, the
  interstitial cap, the splash / resume app open ads, the introduction ads
  and the donate card; unit tests for the pure-voice plan (Arabic, Urdu,
  English), the whole-text listen items, and the `ads` JSON (parsing,
  master switches, aliases, intervals, test_mode, banner_refresh clamp,
  ads.json = in-app defaults).

## 1.5.0+17 — Muqatta'at read correctly, natural Urdu/Arabic voice, modern UI (December 2026)

Installs over 1.4.1 (same package and signing key, versionCode 17).

- **Huroof al-Muqatta'at are recited letter by letter**: الٓمٓ is read
  "Alif Laam Meem" (not "alam"), and likewise الٓر، الٓمٓصٓ، الٓمٓر، كٓهيعٓصٓ،
  طه، طسٓمٓ، طسٓ، يسٓ، صٓ، حمٓ، عٓسٓقٓ، قٓ، نٓ, in the ayah, word-by-word chips
  and selected text. Ordinary words (أَلَمْ) are untouched.
- **Urdu translation reads properly**: the Muqatta'at in the translation
  (ح م، ک، ہ، ی، ع، ص، طٰہٰ، یٰس، ا ل ر…) are spelled with letter names;
  honorific signs are read in full (ؐ / ﷺ → صلی اللہ علیہ وآلہ وسلم,
  ؑ → علیہ السلام, ؓ, ؒ, ﷻ); Arabic words inside the Urdu are read with the
  Arabic voice; short Urdu lines (الف لام میم) are no longer sent to the
  Arabic voice by mistake (ی / ک now count as Urdu letters).
- **More human voice**: picks the highest-quality installed voice for each
  language (Google neural voices), default speed is the natural pace,
  Quran Arabic a little slower (tarteel), shorter pauses when the voice
  switches language mid-sentence. Uthmani small waw / yaa (ۥ ۦ) are read as
  long vowels, open tanween (ٗ ٘ ٖ) as tanween.
- **Modern UI refresh**: rounder corners, pill buttons, chips and segmented
  controls, softer floating shadows, lighter hairlines, emerald nav pill;
  redesigned ayah card (gradient number pill, grouped actions, tinted
  translation panel) and a gradient "now playing" Listen sheet.
- Tests: Muqatta'at, Urdu speech planning and voice choice.

## 1.4.1+16 — AI chat works out of the box, Quran listening follows waqf (December 2026)

Installs over 1.4.0 (same package and signing key, versionCode 16).

- **Ask Noor works without setup**: the developer's free Groq key is built
  in (stored masked in `lib/features/ai_chat/groq_default_key.dart` so secret
  scanners do not revoke it). Priority: a key the user saves in AI settings,
  then `--dart-define=GROQ_API_KEY` (CI secret / untracked
  `dart_defines.json`), then the built-in key.
- **Listening follows the rules of stopping (waqf)**: before Arabic is
  spoken, the last word of every ayah / phrase is put in its pausal form
  (ٱلرَّحِيمِ → "ar-raheem", ٱلۡعَٰلَمِينَ → "al-aalameen", عَلِيمًا → "aleemaa",
  رَحْمَةً → "rahmah"); ayah-end markers, ayah numbers and waqf signs
  (ۖ ۗ ۚ ۛ …) are removed so the voice never reads them; Uthmani letters the
  engines do not know are normalised (ٱ, Quranic sukun); several ayat or
  sentences are read with a short pause between them. Applies to the
  long-press sheet, single words and selected text.
- Tests: pausal-form unit tests with real examples; an opt-in live Groq test
  (`flutter test test/groq_live_test.dart --dart-define=GROQ_API_KEY=...`).

## 1.4.0+15 — AI guide, search everything, listen & learn, Qibla styles, new icon (December 2026)

Installs over 1.3.1 (same package, same signing key, versionCode 15). Every
1.3.1 screen, route, setting, SharedPreferences key, database table,
notification channel, alarm and bundled text is kept unchanged.

### New
- **Ask Noor (AI chat)**: ask about any ayah, surah, dua, ziyarat or Islamic
  practice in English, Urdu or Arabic. Uses Groq's free API with streaming
  answers (GPT-OSS 120B by default, automatic fallback to other models).
  Quran references in a question (e.g. 2:255, Ayat al-Kursi) and dua names are
  looked up in the bundled data and given to the model as exact context.
  "Ask AI" on every ayah card and in every dua's menu. The Groq key is entered
  once in the app (AI settings) or built in with
  `--dart-define=GROQ_API_KEY=...`. Chat history is kept on the phone.
- **Search everything**: offline full-text search across the Quran, every
  line of every dua / ziyarat / Sahifa text (Arabic, English, Urdu,
  transliteration, titles), Nahj al-Balagha and Al-Kafi, with filters and
  highlighted matches. A dua result opens at the matching line.
- **Long-press to listen** (for new learners): long-press any ayah, dua line,
  search result or AI answer to hear the Arabic at normal / slow / very slow
  speed, tap single words to hear them one by one, or listen to the English
  or Urdu translation. In selectable texts (duas, Nahj, Kafi), select a word
  or phrase and tap **Speak**. Uses the phone's own text-to-speech voices.
- **Qibla**: five styles to choose from (Classic, Arrow, Kaaba, Golden,
  Minimal), remembered between visits; 50 Hz sensor fusion with a filtered
  magnetometer and adaptive smoothing (fast on real turns, steady when still),
  continuous dial rotation (never spins the long way), and a bundled World
  Magnetic Model 2025 (NOAA, checked against the official test values) for
  true north when the phone's own model is unavailable. Drawn Kaaba marker
  (no emoji).
- **New app icon** (golden shrine with the open Quran), adaptive and round.

### UI
- Home: search bar and Ask Noor card; feature tiles now line up (fixed label
  and count rows, so every tile in a row matches); app icon in the app bar.
- Equal-height cards in the 14 Masumeen and Islamic Library lists; Qibla
  metric values never wrap.

## 1.3.1+14 — Tawalla (تولّا): new name, splash, introduction, smaller and sturdier (December 2026)

Installs over 1.3.0 (same package `com.shiacompanion.shia_companion`, same
signing key, versionCode 14). Every 1.3.0 screen, route, setting,
SharedPreferences key, database table, notification channel and alarm id is
kept.

### Name
- The app is now **Tawalla** («تولّا»: love, loyalty and devotion to the Ahl
  al-Bayt, peace be upon them). One constant (`AppInfo.name`,
  `AppInfo.nameArabic`, generated by `tool/gen_app_info.py`) feeds the app
  title, splash, introduction, Home app bar, About, share text and contact
  e-mail subject; the Urdu interface shows «تولّا». Android launcher label
  from `res/values*/strings.xml` (Arabic script for Urdu/Arabic phones), iOS
  `CFBundleDisplayName`.
- New adaptive launcher icon (vector eight-point star in emerald and gold,
  with a monochrome layer for themed icons) and matching small PNGs.

### Splash and introduction
- Android 12+ system splash (`values-v31`, light and night) and a branded
  launch screen for older Android, followed by a short Flutter splash (mark,
  Arabic name in Amiri, geometric pattern drawn in code, 0.75 s, never waits
  on data).
- Introduction on a new install only: seven pages (Welcome; Quran; duas and
  ziyarat; a'mal and calendar; prayer times and adhan; Qibla and tasbeeh;
  notifications and alarms), illustrations drawn in code, English and Urdu
  (right-to-left), Skip / Next / Get Started, page indicators, language
  switch. It asks for no permission. Stored under the new key
  `onboarding_completed_v1`. People upgrading from 1.3.0 never see it (any
  saved setting or the existing database file counts as an earlier
  install). Settings > Introduction > View introduction again.

### Size
- The adhan recordings are bundled once (Android `res/raw`); the in-app
  preview now plays them through a small platform channel in MainActivity,
  so the duplicate `assets/audio` copy and the `audioplayers` package were
  removed.
- Inter, Roboto and Poppins trimmed to Latin/punctuation/symbol ranges with
  `tool/fonts/subset_latin.py` (every code point the app's text uses is
  proven kept; Lato and Merriweather — Reserved Font Names — and all Arabic,
  Urdu and Quran fonts untouched).
- R8 and resource shrinking stated explicitly, with keep rules for
  flutter_local_notifications/Gson (alarm restore after reboot), sqflite,
  geolocator, sensors_plus and share_plus. Measurements:
  `docs/v1.3.1/size-comparison.md`.

### Performance and stability
- Start-up: settings, calendar data, notifications and the database check
  run in parallel; the time-zone database loads only when something is
  scheduled.
- Typography styles are reused while the font settings are unchanged
  (fewer allocations per ayah / line while scrolling).
- A damaged events file, a database that cannot be opened (falls back to a
  temporary database, the file is left untouched) or a damaged Masoom data
  file no longer stop the app or leave an endless spinner.
- Details: `docs/v1.3.1/performance.md`, `docs/v1.3.1/crash-and-bugfix.md`.

### Content corrections (from the independent content audit)
30 objective Arabic corrections applied exactly as audited (garbled words,
stray Latin characters/punctuation, doubled words, split words, detached
diacritics, small letter fixes); each old text was checked before replacing.
Only the Arabic of these rows changed. Full table with sources and reasons:
`docs/v1.3.1/content-corrections-applied.md`.
  1. #129 Dua Arafah - Imam Hussain, $.rows[89].a: «سِمَاخِ» → «صِمَاخِ» (letter_typo; https://mafatih.duas.co/dua-arafa)
  2. #129 Dua Arafah - Imam Hussain, $.rows[122].a: «طَاعَتِيْ» → «طَاقَتِيْ» (letter_typo; https://mafatih.duas.co/dua-arafa)
  3. #15 Ziarat Waritha, $.rows[59].a: «يا ياوَليَّ» → «يا وَليَّ» (duplication_typo; https://mafatih.duas.co/ziarat-warisa)
  4. #15 Ziarat Waritha, $.rows[13].a: «اَتيكَ» → «اَتاكَ» (letter_typo; https://mafatih.duas.co/ziarat-warisa)
  5. #111 Dua Abu Hamza Thumali, $.rows[291].a: «عَنِ ٱلَّذِي لْقُنُوطِ» → «عَنِ ٱلْقُنُوطِ» (corruption; https://mafatih.duas.co/dua-thumali)
  6. #112 Dua Jawshan Kabeer, $.rows[69].a: «يَا سُبْحَانَُا مُسْتَعَانُ» → «يَا سُبْحَانُ يَا مُسْتَعَانُ» (corruption; https://mafatih.duas.co/dua-joshan-kabir)
  7. #130 Dua 47 - Sahifat Sajjadiyyah, $.rows[54].a: «Sُبُوغَ» → «سُبُوغَ» (encoding_typo; https://github.com/WWGTX/sahifa_sajjadiyya)
  8. #209 Dua 7 - Sahifat Sajjadiyyah, $.rows[10].a: «الْمَفzَعُ» → «الْمَفْزَعُ» (encoding_typo; https://github.com/WWGTX/sahifa_sajjadiyya)
  9. #130 Dua 47 - Sahifat Sajjadiyyah, $.rows[20].a: «وَآلِهِ وَآلِهِ صَلاَةً» → «وَآلِهِ صَلاَةً» (duplication_typo; https://github.com/WWGTX/sahifa_sajjadiyya)
  10. #441 Du'a Arafah, $.rows[342].a: «إِخْلا!صِي» → «إِخْلاصِي» (encoding_typo; https://mafatih.duas.co/dua-arafa)
  11. #445 Dua al-Iftitah, $.rows[33].a: «خَطِ يئَتِى» → «خَطِيئَتِى» (whitespace; https://mafatih.duas.co/dua-iftatah)
  12. #445 Dua al-Iftitah, $.rows[127].a: «الَّذِ ى» → «الَّذِى» (whitespace; https://mafatih.duas.co/dua-iftatah)
  13. #403 Dhikr of Sajdah, $.rows[1].a: «تَوَكَّلْتٌ» → «تَوَكَّلْتُ» (diacritic_typo; https://mafatih.duas.co/adaab-namaz)
  14. #112 Dua Jawshan Kabeer, $.rows[929].a: «يَّا مَن» → «يَا مَن» (diacritic_typo; https://mafatih.duas.co/dua-joshan-kabir)
  15. #14 Dua Nudba, $.rows[43].a: «فَهُو َلَكُمْ» → «فَهُوَ لَكُمْ» (detached_diacritic; https://mafatih.duas.co/dua-nudba)
  16. #14 Dua Nudba, $.rows[100].a: «و َالسُّنَنِ» → «وَالسُّنَنِ» (detached_diacritic; https://mafatih.duas.co/dua-nudba)
  17. #14 Dua Nudba, $.rows[185].a: «كَشّافُ ْالكُرَبِ» → «كَشّافُ الْكُرَبِ» (detached_diacritic; https://mafatih.duas.co/dua-nudba)
  18. #15 Ziarat Waritha, $.rows[12].a: «بـاُلمِعروف ِوَنَهَيتَ» → «بـاُلمِعروفِ وَنَهَيتَ» (detached_diacritic; https://mafatih.duas.co/ziarat-warisa)
  19. #15 Ziarat Waritha, $.rows[31].a: «و َاَلجمـَتْ» → «وَاَلجمـَتْ» (detached_diacritic; https://mafatih.duas.co/ziarat-warisa)
  20. #15 Ziarat Waritha, $.rows[63].a: «السَّلام ُعـَلَيكُم» → «السَّلامُ عـَلَيكُم» (detached_diacritic; https://mafatih.duas.co/ziarat-warisa)
  21. #16 Hadith e Kisa, $.rows[2].a: «رَسُول ِاللّه» → «رَسُولِ اللّه» (detached_diacritic; https://mafatih.duas.co/hadeese-kisa)
  22. #16 Hadith e Kisa, $.rows[20].a: «لَكَ ِ فَدَخَلَ» → «لَكَ فَدَخَلَ» (detached_diacritic; https://mafatih.duas.co/hadeese-kisa)
  23. #16 Hadith e Kisa, $.rows[63].a: «السَّلام َوَيَخُصُّكَ» → «السَّلامَ وَيَخُصُّكَ» (detached_diacritic; https://mafatih.duas.co/hadeese-kisa)
  24. #443 Takbeeraat, $.rows[1].a: «اكْبَر ُاللَّهُ» → «اكْبَرُ اللَّهُ» (detached_diacritic; https://mafatih.duas.co/shawal-night1)
  25. #458 Dua in the Occultation of Imam al-Asr (Allahumma Arrifni Nafsak), $.rows[176].a: «نَفْسَك َ -» → «نَفْسَكَ -» (detached_diacritic; https://mafatih.duas.co/dua-in-ghaibat-hujjat)
  26. #458 Dua in the Occultation of Imam al-Asr (Allahumma Arrifni Nafsak), $.rows[176].a: «تُعَرِّ فْنِىْ» → «تُعَرِّفْنِىْ» (detached_diacritic; https://mafatih.duas.co/dua-in-ghaibat-hujjat)
  27. #10 Dua Ahad, $.rows[0].a: «ِبسْمِ» → «بِسْمِ» (detached_diacritic; https://mafatih.duas.co/dua-ehed)
  28. #110 Dua Makarimul Akhlaq, $.rows[40].a: «الْمُلاَبِسِينَ َكَرَمَ» → «الْمُلاَبِسِينَ كَرَمَ» (detached_diacritic; https://mafatih.duas.co/dua-makarem)
  29. #130 Dua 47 - Sahifat Sajjadiyyah, $.rows[45].a: «لا َ يُرْضِيْكَ» → «لاَ يُرْضِيْكَ» (detached_diacritic; https://github.com/WWGTX/sahifa_sajjadiyya)
  30. #107 Munajat of Imam Ali, $.rows[1].a: «مُحَمَّد َللّـهُمَّ» → «مُحَمَّد اَللّـهُمَّ» (missing_letter; https://mafatih.duas.co/munajat-kufa)

The 4 missing passages found by the audit (Sahifa 3, 12, 34; closing dua of
Ziyarat Aal-Yasin) are documented, not inserted: the data has no
"translation pending" state and published, licensed English/Urdu for them is
not in hand. Findings-only items (Eid night dua, Simaat, Ahd, Sahifa 43,
Khadija, Eid ziyarat) are unchanged.

### Attribution
- Disclaimer: the Quran translations (Saheeh International, Abul A'la
  Maududi) are now credited to Tanzil.net with Tanzil's terms
  (non-commercial use, credit Tanzil.net, no modification) instead of being
  covered by the quran-json CC BY-SA 4.0 line; the adhan credit links the
  Wikimedia Commons file page and the CC BY-SA 4.0 licence.

### Tests and CI
- New: `test/v131_test.dart` (name, introduction decision incl. upgrade,
  splash routing, introduction in English and Urdu, renders at 360×800 and
  411×891 in light/dark/Urdu), `test/content_corrections_v131_test.dart`.
- CI builds the v1.3.0 tag as a baseline, then on Android 14 and 15
  emulators: fresh install and introduction, alarm restore after reboot
  (release/R8 build), cold-start timing against v1.3.0, upgrade from v1.3.0
  with data kept, and the integration test (now also covering the
  introduction, the adhan preview and scheduling).

## 1.3.0+13 — Adhan, My alarms, A'mal of the months, By Masoom (December 2026)

New features on top of the 1.3.0 redesign. Everything in 1.2.2 is kept: no
bundled asset was changed (only new files were added), all routes and storage
keys are the same, and existing prayer alerts keep the sound the user had.

### Adhan sound
- Bundled adhan by Hussein Sobhdel (Wikimedia Commons, CC BY-SA 4.0; trimmed
  to the adhan, mono Ogg Vorbis, loudness-normalised): full (4:53) and short
  (opening takbirs, 0:37). Attribution in SOURCES.md, the Disclaimer page and
  prayer settings.
- Prayer settings: choose the alert sound (adhan, short adhan, phone
  notification sound, alarm sound, vibrate only) with a play/stop preview.
  Each sound has its own Android notification channel (`prayer_adhan_v1`,
  `prayer_adhan_short_v1`; earlier channels unchanged).
- New installs start with the adhan; an existing user who never chose a
  sound keeps the phone notification sound (migration under the same
  `alarm_sound` key).

### My alarms
- Create, edit, switch on/off and delete your own alarms (title, time, once /
  every day / chosen weekdays, sound). Stored under the new key
  `custom_alarms_v1`; notification ids 20000+ so they never collide with
  prayer or reminder ids. Reached from Home and from Prayer settings.

### A'mal of the months
- 12 Hijri months, 164 sections from Mafatih al-Jinan (Shaykh Abbas Qummi)
  with the published Urdu translation (Allama Riaz Hussain Najafi et al.,
  via mafatih.duas.co): 75 already in the app (linked, not duplicated),
  25 completed with their missing lines, 64 added. Each entry shows day or
  night, an English summary, the recited text (Arabic + Urdu), links to the
  library texts and surahs, and its Mafatih reference. The current Hijri
  month is highlighted. Reached from Home (A'maal by month) and Duas.

### Duas & ziyarat by Masoom
- New view listing the library's ziyarat, narrated duas and texts recited for
  each of the 14 Masumeen (only where the source says so); every text also
  stays in its own section. Also on each Masoom's page.
- Fixed: texts opened right after a cold start showed "#id" until the dua
  index finished loading; the list now updates when it arrives.

### Urdu
- All new screens translated (lib/core/i18n/urdu_v130.dart) and checked in
  RTL.

### Tests
- `test/v130_features_test.dart` (24 tests): data integrity of the a'mal and
  By-Masoom files, adhan files and channels, sound migration, custom alarm
  planning and storage, and the new screens.
- `test/v130_screens_test.dart` renders the new screens (adhan sound
  settings, My alarms, alarm editor, A'mal months, Rajab, an a'mal entry, By
  Masoom, Imam Husayn) in English light, English dark and Urdu.

## 1.3.0+12 — Premium Islamic redesign (December 2026)

A visual redesign on top of 1.2.2. Every screen, button, setting, navigation
destination, religious text, Urdu translation, asset, database table, storage
key and notification/alarm schedule of 1.2.2 is kept unchanged; only the
presentation layer changed.

### Design system
- Refined palette: richer emerald `#0F6B50`, deep green `#08392D`, new
  midnight `#0A2229`, burnished gold `#CDA866` (plus `goldLight` for
  ornaments on emerald and `goldDeep` for readable gold text on light
  surfaces), warm parchment background. New midnight-teal dark theme.
- New tokens: `AppSpacing` (2–32 dp scale), `AppShadows` (soft / raised warm
  elevation), `AppTheme.radiusXs`.
- Component themes: gold-pill navigation indicator, filled-emerald selected
  segments, gold-edged selected chips, rounded gold tab indicator, outlined
  switch tracks, thicker slider track, letter-spaced titles.
- Shared widgets: hero panels with a three-stop gradient, gold corner glow,
  faint mihrab-arch motif (direction aware) and gold hairline border;
  `OrnamentRule` (fading gold rule with diamond); section titles with a
  fading gold rule; tonal gradient icon badges; feature tiles and cards with
  soft elevation.

### Screens
- Home: hero now shows the salam, greeting, Hijri date (Arabic + English),
  Gregorian date and the next prayer with a live countdown (tap opens Prayer
  times). New "Today" heading; prayer card shows the five times with icons and
  the next prayer highlighted; recommended-today and upcoming-occasions cards
  restyled; section grids use 3 columns on phones (no shrunken labels), 4/5/6
  on larger screens. Gold hairline above the bottom navigation.
- Quran reader: full-width surah hero with the Arabic name in gold and an
  ornament rule.
- Dua reader: emerald title hero (Arabic name when bundled) above the source
  card.
- Duas home: library-section headings with a gold bar, elevated cards.
- Prayer times: redesigned next-prayer hero (place chip, prayer icon, gold
  time, countdown under an ornament; also fixes a small-phone Urdu overflow
  of 1.2.2), day switcher pill, prayer rows with icon badges and a gold-edged
  highlight for the next prayer.
- Prayer & azan settings (location, method, adjustments, azan alerts,
  permissions, reminders): same grouped-card style as Settings.

### Tests
- New `test/v130_screens_test.dart`: Home (top and sections), Quran list,
  Quran reader, Duas home, dua reader, Prayer times, Prayer settings and
  Settings rendered at 360×800 in English light, English dark and Urdu (RTL)
  with real fonts; no overflow, correct direction and brightness. PNGs are
  written when `V130_SCREENS_DIR` is set.
