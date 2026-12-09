# Ads setup (v1.6): AdMob + Firebase Remote Config

## 1. Firebase
1. Firebase console > Add project (or open yours) > Add app > Android,
   package name `com.shiacompanion.shia_companion`.
2. Download `google-services.json` and put it in `android/app/`.
   Without it the app still builds and uses the built-in defaults below.

## 2. AdMob
1. AdMob console > Apps > Add app (Android) and create two ad units:
   **App open** and **Interstitial**.
2. Put the app ID in `android/gradle.properties`:
   `admobAppId=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`
3. Put the unit IDs in Remote Config (below). Until then Google's test ads show.
4. Recommended for a religious app: AdMob > Blocking controls > block
   sensitive categories (alcohol, gambling, dating, etc.).

## 3. Remote Config parameters (Firebase console > Remote Config)
| Key | Type | Default | What it does |
|---|---|---|---|
| ads_enabled | Number (1 on, 0 off) | 1 | Master switch: 0 = no ads at all, 1 = ads on |
| app_open_enabled | Number (1 on, 0 off) | 1 | Both app-open placements |
| app_open_splash_enabled | Number (1 on, 0 off) | 1 | App-open ad on the splash |
| app_open_resume_enabled | Number (1 on, 0 off) | 1 | App-open ad when the app returns |
| app_open_resume_cooldown_seconds | Number | 60 | Least time between resume ads (min 15) |
| app_open_min_background_seconds | Number | 5 | App must be away this long first |
| app_open_skip_first_launch | Number (1 on, 0 off) | 1 | No ad before the introduction |
| interstitial_enabled | Number (1 on, 0 off) | 1 | Interstitials between screens |
| interstitial_every_n_taps | Number | 4 | Show on every Nth screen opened (min 2) |
| interstitial_min_seconds | Number | 60 | Least time between interstitials (min 30) |
| ads_excluded_routes | String | /quran | Comma-separated screens with no ads (every Quran screen is always excluded) |
| banner_enabled | Number (1 on, 0 off) | 1 | Banner at the bottom of screens |
| admob_banner_unit_id | String | Google test banner | Your AdMob Banner unit ID |
| ads_max_content_rating | String | PG | G, PG, T or MA |
| admob_app_open_unit_id | String | test unit | Your App open unit ID |
| admob_interstitial_unit_id | String | test unit | Your Interstitial unit ID |

Changes apply in real time on open apps, and on the next launch otherwise.

## 4. Google Play Console
- App content > Ads: **Yes, my app contains ads**.
- Data safety: declare Device or other IDs (advertising ID), approximate
  location and app interactions, collected by the AdMob SDK for advertising,
  shared with Google; Firebase app instance ID for app functionality.
- Target audience: not children only (otherwise Families policy rules apply).
- Privacy policy URL: the in-app policy was updated for AdMob and Firebase.
- AdMob > Privacy & messaging: create the GDPR consent message (the app
  shows it through Google UMP).

## Why not an ad on every tap
AdMob forbids interstitials that appear unexpectedly or on every user
action (accidental clicks). The app shows them at a natural break (when a
new screen opens) with a count and a time cap you control remotely.

## 5. Other Remote Config keys (v1.6)
| Key | Default | What it does |
|---|---|---|
| groq_api_url | https://api.groq.com/openai/v1/chat/completions | Ask Noor endpoint |
| groq_api_key | (empty = built-in key) | Groq key; a key saved in the app wins |
| groq_model | openai/gpt-oss-120b | Default AI model |
| privacy_policy_url | docs/PRIVACY_POLICY.md on GitHub | Shown on the Privacy page; use it in Play Console |
| terms_url | docs/TERMS.md on GitHub | Shown on the Terms page |
| app_download_url | GitHub releases | Download page |
| contact_email | muhammadalamrush044@gmail.com | Support email |

## 6. Import every parameter at once
Firebase console > Remote Config > menu (⋮) > **Publish from a file** and
choose `docs/remote_config_template.json` (groq_api_key left empty in the
repo; never commit a live key, GitHub revokes it).

## 7. Connect the app to Firebase
In the repo folder: `flutterfire configure --project=tawalla-quran-8575d`
(writes lib/firebase_options.dart and android/app/google-services.json),
then commit both files. Or download google-services.json from Project
settings and put it in android/app/.
