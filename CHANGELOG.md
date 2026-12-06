# Changelog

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
