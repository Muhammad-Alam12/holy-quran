# Firebase setup (Tawalla 1.7.0) — one centralized JSON

**v1.7.0:** everything the developer controls (every ad switch, intervals,
AdMob unit IDs, AI and legal settings) is in **one** JSON object:
`remote_config.json`. In the Firebase console create (or edit) the JSON
parameter **`ads`** and paste the whole file as its value, then Publish.
The app reads every key from it; `app_config` is no longer needed (it is
still read, for old consoles). Loose per-key parameters still work too and
win over the JSON.

### Precedence (v1.7.0)

* **Master switches:** ads show only when `all`, `allads` **and**
  `ads_enabled` are all 1. Any one of them at 0 turns off **every** ad
  (banner, native, interstitial, app open, rewarded, exit dialog ad).
* **Formats:** `banner`, `interstitial` (+ `interstitial_enabled`),
  `native`, `app_open` (+ `app_open_enabled`), `rewarded`: any 0 turns that
  format off.
* **Reading screens win over everything:** the Quran reader
  (`surah_reader`), the dua / ziyarat reader (`dua_reader`) and an active
  Ask Noor al-Guide conversation (`ai_chat`) never show an ad while open,
  even if their keys are 1. `ads_excluded_routes` adds more screens (route
  like `"/qibla"` or screen name like `"qibla"`).
* **Interstitial pacing:** every `interstitial_interval`th eligible moment
  (alias `interstitial_every_n_taps`, used only when the first is
  missing), never sooner than `interstitial_min_seconds` (falls back to
  `inter_gap_seconds`; minimum 30) after the last full-screen ad.
* **Actions with an interstitial** (after the action is done, never
  blocking it), each switched by its screen key: Search ayahs
  `quran_search_inter`, Bookmark `bookmarks_inter` (library pages:
  `library_saved_inter`), Add to favourites `dua_list_inter`, Prayer times
  → My alarms `prayer_inter`, Add alarm `alarms_inter`, Save alarm
  `alarm_edit_inter`, Create / Save tasbeeh `tasbeeh_inter`.
* **App open:** `app_open_resume_cooldown_seconds` is an alias of
  `app_open_interval`; a resume ad also needs the app to have been in the
  background `app_open_min_background_seconds`, and
  `app_open_skip_first_launch` = 1 skips resume ads in the first session.
* **Unit IDs:** `ad_unit_*` or `admob_*_unit_id`; `test_mode` = 1 always
  uses Google's test units.
* **AI:** `groq_api_url` = your backend proxy (https) that holds the Groq
  key server-side — recommended for production. `groq_api_key` works but
  any value fetched by the app can be read by a user, so prefer the proxy;
  never commit a key. `groq_model` sets the default model.
* **Links:** `contact_email`, `privacy_policy_url`, `terms_url` (empty =
  built-in).

> Note: the file ships with `all: 0` and `test_mode: 1` as given in the
> v1.7.0 instructions, which turns every ad off. Set `all` to 1 to show ads.

---

# Firebase setup (Tawalla 1.6)

Everything the developer controls is in **two** Remote Config parameters,
each a JSON object:

* `ads` — every ad switch: the JSON in `ads.json`.
* `app_config` — ad unit IDs, the interstitial time gap, the splash wait and
  "Donate now": the JSON in `app_config.json`.

Change a `1` to `0` (or back) and press **Publish changes**. Open apps
update within seconds (real-time Remote Config); otherwise on the next
launch.

## One-time setup

1. Firebase console → Add project (or open yours) → Add app → Android,
   package `com.shiacompanion.shia_companion`.
2. Download `google-services.json` into `android/app/`. (Without it the app
   still builds and runs; every switch then uses the defaults in the code,
   which are the same as `ads.json` and `app_config.json`.)
3. Remote Config → Create configuration → Parameter name `ads`, Data type
   **JSON**, Default value: paste `ads.json` → Save. Add a second parameter
   `app_config` (JSON) with `app_config.json` → Save → Publish changes.
   (Or: ⋮ menu → Publish from a template → `remoteconfig.template.json`,
   which has both.)
4. AdMob → your app → copy the **App ID** and build with
   `flutter build apk --release -PadmobAppId=ca-app-pub-XXXX~YYYY`
   (or set `admobAppId=...` in `android/gradle.properties`). Without it the
   Google sample App ID is used, which only serves test ads.
5. AdMob → Ad units: create Banner (adaptive), Native advanced,
   Interstitial, App open and Rewarded units; paste their IDs into
   `ad_unit_banner`, `ad_unit_native`, `ad_unit_inter`, `ad_unit_app_open`,
   `ad_unit_rewarded` in `app_config`.

## The `ads` keys

Global keys first (1 = on, 0 = off unless a number):

| Key | What it controls |
| --- | --- |
| `all`, `allads` | Master switches: ads show only if neither is 0 |
| `banner` | Every banner |
| `interstitial` | Every interstitial |
| `native` | Every native ("Sponsored") ad, including the one in the exit dialog |
| `app_open` | Every app open ad (splash and return to the app) |
| `rewarded` | The "Support us by watching an ad" button |
| `interstitial_interval` | An interstitial on every Nth eligible screen close (default 3) |
| `app_open_interval` | Minimum **seconds** between app open ads (default 30); also the minimum time after any other full-screen ad |
| `banner_refresh` | Seconds between banner reloads by the app (default 60; less than 30 counts as 30; 0 = the app never reloads a banner) |
| `test_mode` | 1 = Google's test ad units at runtime, even in the store build (for testing; set back to 0 before real users see it) |

Then every placement, by screen, named `<place>_<format>`. A placement
shows only when `all`, `allads`, its format switch and its own key are all
1:

| Key | What it controls |
| --- | --- |
| `splash_app_open` | App open ad as the splash screen ends. AdMob does not allow an interstitial on app load, so this is the App open format. `splash_inter` is kept in the JSON but shows nothing (no interstitial on app load), so `splash_inter: 0` with `splash_app_open: 1` still shows the splash App Open ad |
| `resume_app_open` | App open ad when the user comes back to the app |
| `onboarding_banner` | Banner under the introduction screens |
| `onboarding_inter` | Interstitial once, as the introduction finishes |
| `home_banner`, `home_native` | Home tab: bottom banner, "Sponsored" card in the feed |
| `exit_inter` | Back on Home asks "Exit app?" with a native ad (when `native` is 1). AdMob does not allow an interstitial on app exit, so this is a dialog. 0 = back leaves the app at once, as before |
| `<screen>_banner` | Bottom banner on that screen (the Quran, Duas, Prayer and Tasbeeh tabs use `quran_banner`, `duas_banner`, `prayer_banner`, `tasbeeh_banner`) |
| `duas_native` | "Sponsored" card in the Duas list |
| `<screen>_inter` | Interstitial when the user leaves that screen |
| `rewarded_support` | The "Support us by watching an ad" button (Settings and the Donate card) |

`<screen>` is one of: quran, surah_reader, quran_search, bookmarks, duas,
dua_list, dua_reader, by_masum, masumeen, masum_detail, calendar, prayer,
tasbeeh, qibla, library, nahj, kafi, library_saved, nahj_reader,
kafi_reader, alarms, alarm_edit, amal, amal_month, amal_entry, ai_chat,
search, settings. `ads.json` lists every one of them explicitly.

Older key names are still understood as aliases (`all_ads`,
`banner_<screen>`, `native_<screen>`, `inter_<screen>`, `app_open_splash`,
`app_open_resume`, `inter_every_n`): an alias set to 0 turns its placement
off too.

## The `app_config` keys

| Key | What it controls |
| --- | --- |
| `ad_unit_banner`, `ad_unit_native`, `ad_unit_inter`, `ad_unit_app_open`, `ad_unit_rewarded` | Your AdMob ad unit IDs |
| `inter_gap_seconds` | Never an interstitial sooner than this many seconds after the last full-screen ad (default 180, min 30) |
| `app_open_splash_wait` | Longest the splash waits for its ad, in seconds (default 5, max 10) |
| `donate_enabled` | Shows the "Donate now" card on Home and in Settings |
| `donate_email` | Where the donate e-mail goes |
| `donate_message` | Optional text on the donate card (empty = built-in text) |

A key you leave out keeps its default. If a JSON has a mistake, the app
ignores it and uses the defaults (nothing breaks).

## Ad placement (Google Play / AdMob policy)

* Banners are anchored at the bottom: they never cover content, the page
  shrinks above them, and they keep a gap from the navigation buttons.
* Native ads are labelled "Sponsored".
* Interstitials only at natural breaks (leaving a screen, finishing the
  introduction), never while reading or on app exit; one shared cap
  (interstitial_interval, inter_gap_seconds) so users are not flooded.
* App exit: an "Exit app?" dialog with a labelled native ad (exit_inter),
  never an interstitial.
* Rewarded ads only when the user taps "Support us by watching an ad".
* The splash app open ad is Google's recommended cold-start format: the
  splash stays behind it and the app continues when it is closed; it never
  waits more than app_open_splash_wait seconds.
* The resume app open ad never shows right after the app opened the e-mail
  app (Donate / Contact Us), over a dialog, or within app_open_interval
  seconds of the last app open (or other full-screen) ad.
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
Or set `test_mode` to 1 in the `ads` JSON: the installed store build then
shows Google's test ads until you set it back to 0.
