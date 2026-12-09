# Firebase setup (Tawalla 1.6)

Everything the developer controls is in **one** Remote Config parameter,
`app_config`. Its value is the JSON in `app_config.json`: change a `1` to
`0` (or back) and press **Publish changes**. Open apps update within
seconds (real-time Remote Config); otherwise on the next launch.

## One-time setup

1. Firebase console → Add project (or open yours) → Add app → Android,
   package `com.shiacompanion.shia_companion`.
2. Download `google-services.json` into `android/app/`. (Without it the app
   still builds and runs; every switch then uses the defaults in the code.)
3. Remote Config → Create configuration → Parameter name `app_config`,
   Data type **JSON**, Default value: paste `app_config.json` → Save →
   Publish changes. (Or: ⋮ menu → Publish from a template →
   `remoteconfig.template.json`.)
4. AdMob → your app → copy the **App ID** and build with
   `flutter build apk --release -PadmobAppId=ca-app-pub-XXXX~YYYY`
   (or set `admobAppId=...` in `android/gradle.properties`). Without it the
   Google sample App ID is used, which only serves test ads.
5. AdMob → Ad units: create Banner (adaptive), Native advanced,
   Interstitial and App open units; paste their IDs into
   `ad_unit_banner`, `ad_unit_native`, `ad_unit_interstitial`,
   `ad_unit_app_open` in `app_config`.

## The keys (1 = on, 0 = off)

Every ad placement is its own key, named `format_screen`:

| Key | What it controls |
| --- | --- |
| `all_ads` | Master switch: 0 turns every ad off at once |
| `app_open_splash` | App open ad as the splash screen ends (the app moves on when it is closed) |
| `app_open_resume` | App open ad when the user comes back to the app |
| `banner_onboarding` | Banner under the introduction screens |
| `inter_onboarding` | Interstitial once, as the introduction finishes |
| `banner_home`, `native_home` | Home tab: bottom banner, "Sponsored" card in the feed |
| `banner_quran` | Quran tab bottom banner |
| `banner_duas`, `native_duas` | Duas tab: bottom banner, "Sponsored" card in the list |
| `banner_prayer`, `banner_tasbeeh` | Bottom banner on the Prayer / Tasbeeh tab and screen |
| `banner_<screen>` | Bottom banner on that screen |
| `inter_<screen>` | Interstitial when the user leaves that screen |
| `inter_every_n` | All `inter_<screen>` together: at most once per this many screen exits (default 3) |
| `inter_gap_seconds` | …and at least this many seconds after the last full-screen ad (default 180, min 30) |
| `app_open_splash_wait` | Longest the splash waits for its ad, in seconds (default 5, max 10) |
| `ad_unit_banner`, `ad_unit_native`, `ad_unit_inter`, `ad_unit_app_open` | Your AdMob ad unit IDs |
| `donate_enabled` | Shows the "Donate now" card on Home and in Settings |
| `donate_email` | Where the donate e-mail goes |
| `donate_message` | Optional text on the donate card (empty = built-in text) |

`<screen>` is one of: quran, surah_reader, quran_search, bookmarks, duas,
dua_list, dua_reader, by_masum, masumeen, masum_detail, calendar, prayer,
tasbeeh, qibla, library, nahj, kafi, library_saved, nahj_reader,
kafi_reader, alarms, alarm_edit, amal, amal_month, amal_entry, ai_chat,
search, settings.

Banners on the reading / counting screens (surah_reader, dua_reader,
nahj_reader, kafi_reader, tasbeeh, alarm_edit, ai_chat) start at 0 so the
text keeps the whole screen; set them to 1 if you want them.

A key you leave out keeps its default. If the JSON has a mistake, the app
ignores it and uses the defaults (nothing breaks).

## Ad placement (Google Play / AdMob policy)

* Banners are anchored at the bottom: they never cover content, the page
  shrinks above them, and they keep a gap from the navigation buttons.
* Native ads are labelled "Sponsored".
* Interstitials only at natural breaks (leaving a screen, finishing the
  introduction), never while reading or on app exit; one shared cap
  (inter_every_n, inter_gap_seconds) so users are not flooded.
* The splash app open ad is Google's recommended cold-start format: the
  splash stays behind it and the app continues when it is closed; it never
  waits more than app_open_splash_wait seconds.
* The resume app open ad never shows right after the app opened the e-mail
  app (Donate / Contact Us), over a dialog, or within 2 minutes of another
  full-screen ad.
* No ads on the splash itself (other than its app open ad), legal pages,
  sheets or dialogs.
* Google UMP consent is asked before any ad where the law requires it;
  Settings shows "Ad privacy options" there.
* Privacy policy (in the app) now declares AdMob and Firebase. In Play
  Console update **Data safety** (Device or other IDs, App interactions,
  Approximate location — collected by AdMob for advertising) and answer
  **Contains ads: Yes**.

## Test build

`flutter build apk --release --dart-define=ADS_TEST=true` shows Google's
test ads in every slot (never upload it to Play; never click your real ads).
