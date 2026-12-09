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

## The switches (1 = on, 0 = off)

| Key | What it controls |
| --- | --- |
| `ads_enabled` | Master switch: 0 turns every ad off at once |
| `ad_banner_home` | Banner at the bottom of the Home tab |
| `ad_banner_quran` | Banner at the bottom of the Quran (surah list) tab |
| `ad_banner_duas` | Banner at the bottom of the Duas tab |
| `ad_native_home` | Native ad card in the Home feed ("Sponsored") |
| `ad_native_duas` | Native ad card in the Duas list ("Sponsored") |
| `ad_interstitial` | Full-screen ad when leaving the Quran or dua reader |
| `ad_app_open` | Full-screen ad when the user comes back to the app |
| `interstitial_every_n` | Interstitial at most once per this many reader exits (default 3) |
| `interstitial_min_seconds` | …and at least this many seconds apart (default 180, minimum 30) |
| `donate_enabled` | Shows the "Donate now" card on Home and in Settings |
| `donate_email` | Where the donate e-mail goes (default: the contact e-mail) |
| `donate_message` | Optional text on the donate card (empty = built-in text) |

A key you leave out keeps its default. If the JSON has a mistake, the app
ignores it and uses the defaults (nothing breaks).

## Ad placement (Google Play / AdMob policy)

* No ads inside the Quran or dua reader, on the splash/intro, on app exit,
  or on the Prayer and Tasbeeh tabs.
* Banners never cover content and keep a gap from the navigation bar.
* Native ads are labelled "Sponsored".
* Interstitials only at a natural break (leaving a reader), frequency-capped.
* App open ads only when returning to the app, never right after the app
  opened the e-mail app (Donate / Contact Us), never twice within 2 minutes.
* Google UMP consent is asked before any ad where the law requires it;
  Settings shows "Ad privacy options" there.
* Privacy policy (in the app) now declares AdMob and Firebase. In Play
  Console update **Data safety** (Device or other IDs, App interactions,
  Approximate location — collected by AdMob for advertising) and answer
  **Contains ads: Yes**.

## Test build

`flutter build apk --release --dart-define=ADS_TEST=true` shows Google's
test ads in every slot (never upload it to Play; never click your real ads).
