# Changelog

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
