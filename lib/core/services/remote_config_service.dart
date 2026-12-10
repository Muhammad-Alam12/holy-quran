import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../constants/app_info.dart';

/// v1.6: switches the developer controls from the Firebase console
/// (Remote Config).
///
/// The app keeps working with no Firebase at all (no google-services.json,
/// offline, a failed fetch): every value then falls back to the defaults
/// below, and with no ad unit ID in a release build no ad is ever
/// requested.
///
/// Two Remote Config parameters, each a JSON object:
///
/// * `ads` — every ad switch (firebase/ads.json). The global keys first,
///   exactly as the developer named them:
///
///     all, allads           master switches: ads show only if neither is 0
///     banner, interstitial, native, app_open, rewarded
///                           per-format switches
///     interstitial_interval an interstitial on every Nth eligible screen
///                           close (default 3)
///     app_open_interval     minimum SECONDS between app open ads (30)
///     banner_refresh        seconds between banner reloads (min 30,
///                           0 = no reload by the app)
///     test_mode             1 = Google's test ad units, even in the store
///                           build
///
///   then every placement, by screen, named `<place>_<format>`:
///   splash_app_open, splash_inter (no-op: no interstitial on app load), resume_app_open,
///   onboarding_banner, onboarding_inter, home_banner, home_native,
///   exit_inter, `<screen>_banner`, `<screen>_native` (duas),
///   `<screen>_inter`, rewarded_support. A placement shows only when all,
///   allads, its format switch and its own key are all 1. The old names
///   (all_ads, banner_home, inter_onboarding, app_open_splash, …) are still
///   read as aliases: an alias set to 0 also turns its placement off.
///
/// * `app_config` — everything else: ad unit IDs, the interstitial time
///   gap, the splash wait, and "Donate now".
class RcKeys {
  RcKeys._();

  /// The Remote Config parameter holding the ad switches (JSON).
  static const ads = 'ads';

  /// The Remote Config parameter holding the other settings (JSON).
  static const appConfig = 'app_config';

  // ---- Ads: global switches and numbers (the `ads` JSON).
  static const all = 'all';
  static const allAds = 'allads';
  static const banner = 'banner';
  static const interstitial = 'interstitial';
  static const native = 'native';
  static const appOpen = 'app_open';
  static const rewarded = 'rewarded';
  static const interstitialInterval = 'interstitial_interval';
  static const appOpenInterval = 'app_open_interval';
  static const bannerRefresh = 'banner_refresh';
  static const testMode = 'test_mode';

  // ---- Ads: placements outside the per-screen list.
  static const splashAppOpen = 'splash_app_open';

  /// Older name of [splashAppOpen] (the developer's first JSON).
  static const splashInter = 'splash_inter';
  static const resumeAppOpen = 'resume_app_open';
  static const onboardingBanner = 'onboarding_banner';
  static const onboardingInter = 'onboarding_inter';
  static const homeBanner = 'home_banner';
  static const homeNative = 'home_native';

  /// The "Exit app?" dialog on Home (with a native ad when `native` is on;
  /// AdMob does not allow an interstitial on app exit).
  static const exitInter = 'exit_inter';
  static const quranBanner = 'quran_banner';
  static const duasBanner = 'duas_banner';
  static const duasNative = 'duas_native';
  static const prayerBanner = 'prayer_banner';
  static const tasbeehBanner = 'tasbeeh_banner';

  /// The "Support us by watching an ad" button (rewarded ad).
  static const rewardedSupport = 'rewarded_support';

  // ---- Ad unit IDs (AdMob › Apps › Ad units), in `app_config`.
  static const unitBanner = 'ad_unit_banner';
  static const unitNative = 'ad_unit_native';
  static const unitInterstitial = 'ad_unit_inter';
  static const unitAppOpen = 'ad_unit_app_open';
  static const unitRewarded = 'ad_unit_rewarded';

  /// Never an interstitial sooner than this many seconds after the last
  /// full-screen ad (in `app_config`; min 30).
  static const interGapSeconds = 'inter_gap_seconds';

  /// Longest the splash waits for its app open ad (seconds).
  static const splashAdWaitSeconds = 'app_open_splash_wait';

  // ---- Donate now.
  static const donateEnabled = 'donate_enabled';
  static const donateEmail = 'donate_email';
  static const donateMessage = 'donate_message';
}

/// The screens other than Home's tabs, by route: `<name>_banner` and
/// `<name>_inter` switch their ads. Pages opened with Get.to() are named
/// after their class by GetX.
class AdScreens {
  AdScreens._();

  static const Map<String, String> byRoute = {
    '/onboarding': 'onboarding',
    '/quran': 'quran',
    '/quran/reader': 'surah_reader',
    '/quran/search': 'quran_search',
    '/quran/bookmarks': 'bookmarks',
    '/duas': 'duas',
    '/duas/list': 'dua_list',
    '/duas/reader': 'dua_reader',
    '/duas/by-masum': 'by_masum',
    '/masumeen': 'masumeen',
    '/masumeen/detail': 'masum_detail',
    '/calendar': 'calendar',
    '/prayer': 'prayer',
    '/tasbeeh': 'tasbeeh',
    '/qibla': 'qibla',
    '/library': 'library',
    '/library/nahj': 'nahj',
    '/library/kafi': 'kafi',
    '/library/saved': 'library_saved',
    '/NahjItemPage': 'nahj_reader',
    '/KafiChapterPage': 'kafi_reader',
    '/alarms': 'alarms',
    '/alarms/edit': 'alarm_edit',
    '/amal': 'amal',
    '/amal/month': 'amal_month',
    '/amal/entry': 'amal_entry',
    '/ai': 'ai_chat',
    '/search': 'search',
    '/SettingsPage': 'settings',
  };

  /// Screens with a native ad card (Home's own is home_native).
  static const nativeScreens = {'duas'};

  /// Screen name for a route, or null for screens that never show ads
  /// (splash, Home itself, legal pages, sheets and dialogs).
  static String? forRoute(String? route) {
    if (route == null) return null;
    final path = route.split('?').first;
    return byRoute[path];
  }

  /// Every screen name, in order, without repeats.
  static List<String> get names => byRoute.values.toSet().toList();
}

/// The in-app defaults of the `ads` JSON — the same object as
/// firebase/ads.json: the developer's global keys first, then every
/// placement by screen, all on (test_mode off).
class AdsDefaults {
  AdsDefaults._();

  /// Reading screens start with no banner (developer's choice, 2026-12-09).
  static const readerBannersOff = {
    'surah_reader',
    'dua_reader',
    'tasbeeh',
    'nahj_reader',
    'kafi_reader',
  };

  static final Map<String, Object> values = {
    RcKeys.all: 1,
    RcKeys.allAds: 1,
    RcKeys.banner: 1,
    RcKeys.interstitial: 1,
    RcKeys.native: 1,
    RcKeys.appOpen: 1,
    RcKeys.rewarded: 1,
    RcKeys.interstitialInterval: 3,
    RcKeys.appOpenInterval: 30,
    RcKeys.bannerRefresh: 60,
    RcKeys.testMode: 0,
    RcKeys.splashAppOpen: 1,
    // Kept for the developer's JSON; no interstitial is ever shown at
    // app load (AdMob policy), so this switch does nothing on its own.
    RcKeys.splashInter: 0,
    RcKeys.resumeAppOpen: 1,
    RcKeys.onboardingBanner: 1,
    RcKeys.onboardingInter: 1,
    RcKeys.homeBanner: 1,
    RcKeys.homeNative: 1,
    RcKeys.exitInter: 1,
    for (final n in AdScreens.names)
      if (n != 'onboarding') ...{
        '${n}_banner': readerBannersOff.contains(n) ? 0 : 1,
        '${n}_inter': 1,
        if (AdScreens.nativeScreens.contains(n)) '${n}_native': 1,
      },
    RcKeys.rewardedSupport: 1,
  };

  /// Old key names still read for [key] (a 0 there turns it off too).
  static List<String> aliases(String key) {
    switch (key) {
      case RcKeys.all:
        return const ['all_ads', 'ads_enabled'];
      // v1.6.1: unit-ID parameters already in the developer's console.
      case RcKeys.unitBanner:
        return const ['admob_banner_unit_id'];
      case RcKeys.unitNative:
        return const ['admob_native_unit_id'];
      case RcKeys.unitInterstitial:
        return const ['admob_interstitial_unit_id'];
      case RcKeys.unitAppOpen:
        return const ['admob_app_open_unit_id'];
      case RcKeys.unitRewarded:
        return const ['admob_rewarded_unit_id'];
      case RcKeys.splashAppOpen:
        return const ['app_open_splash'];
      case RcKeys.resumeAppOpen:
        return const ['app_open_resume'];
      case RcKeys.interstitialInterval:
        return const ['inter_every_n'];
    }
    for (final (suffix, old) in const [
      ('_banner', 'banner_'),
      ('_native', 'native_'),
      ('_inter', 'inter_'),
    ]) {
      if (key.endsWith(suffix) && key.length > suffix.length) {
        return ['$old${key.substring(0, key.length - suffix.length)}'];
      }
    }
    return const [];
  }

  /// Seconds between banner reloads: 0 (or less) = the app never reloads
  /// a banner itself; otherwise at least 30 (AdMob's minimum).
  static int bannerRefreshSeconds(int v) => v <= 0 ? 0 : (v < 30 ? 30 : v);
}

class RemoteConfigService extends GetxService {
  /// `app_config` values used until (or unless) Firebase answers. Ads need
  /// unit IDs; donate is off so a store review never sees it unless the
  /// developer turns it on.
  static final Map<String, Object> appDefaults = {
    RcKeys.unitBanner: '',
    RcKeys.unitNative: '',
    RcKeys.unitInterstitial: '',
    RcKeys.unitAppOpen: '',
    RcKeys.unitRewarded: '',
    RcKeys.interGapSeconds: 180,
    RcKeys.splashAdWaitSeconds: 5,
    RcKeys.donateEnabled: 0,
    RcKeys.donateEmail: AppInfo.contactEmail,
    RcKeys.donateMessage: '',
  };

  /// Every default (`ads` and `app_config`).
  static Map<String, Object> get defaults => {
    ...AdsDefaults.values,
    ...appDefaults,
  };

  /// Bumped every time new values are activated, so Obx widgets rebuild.
  final revision = 0.obs;

  /// True once Firebase initialised (false in tests and without config).
  bool firebaseReady = false;

  /// Test-only values that win over Firebase (integration tests flip the
  /// switches with this; the app itself never writes it).
  @visibleForTesting
  final Map<String, Object> debugOverrides = {...debugStartupOverrides};

  /// Integration tests: switches in force from the very first frame (the
  /// splash and introduction ads run before a test could flip them).
  @visibleForTesting
  static Map<String, Object> debugStartupOverrides = {};

  @visibleForTesting
  void debugSet(String key, Object value) {
    debugOverrides[key] = value;
    revision.value++;
  }

  FirebaseRemoteConfig? _rc;
  StreamSubscription<RemoteConfigUpdate>? _sub;

  Future<RemoteConfigService> init() async {
    try {
      await Firebase.initializeApp();
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          // Short in debug so console changes show up while testing.
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 1)
              : const Duration(hours: 1),
        ),
      );
      await rc.setDefaults({
        RcKeys.ads: jsonEncode(AdsDefaults.values),
        RcKeys.appConfig: jsonEncode(appDefaults),
      });
      _rc = rc;
      _parse();
      firebaseReady = true;
      // Last fetched values are active at once; the network fetch runs in
      // the background so start-up never waits for it.
      unawaited(_fetch());
      // Real-time updates: a switch flipped in the console reaches open
      // apps within seconds.
      _sub = rc.onConfigUpdated.listen((_) async {
        await rc.activate();
        revision.value++;
      }, onError: (_) {});
    } catch (e) {
      debugPrint('Remote Config unavailable, using defaults: $e');
    }
    return this;
  }

  Future<void> _fetch() async {
    try {
      await _rc?.fetchAndActivate();
      _parse();
      revision.value++;
      // One logcat line so a device test can see what Firebase sent.
      final rc = _rc;
      if (rc != null) {
        final remote = rc.getAll().entries
            .where((e) => e.value.source == ValueSource.valueRemote)
            .map((e) => e.key)
            .toList();
        // ignore: avoid_print
        print('TAWALLA_RC status=${rc.lastFetchStatus.name} '
            'remote=${remote.join("|")} ads_keys=${_ads.length} '
            'all=${getString(RcKeys.all)} allads=${getString(RcKeys.allAds)}');
      }
    } catch (e) {
      debugPrint('Remote Config fetch failed: $e');
    }
  }

  /// The parsed `ads` and `app_config` JSON (empty until Firebase answers).
  Map<String, dynamic> _ads = const {};
  Map<String, dynamic> _config = const {};

  void _parse() {
    final rc = _rc;
    if (rc == null) return;
    _config = parseJson(rc.getString(RcKeys.appConfig), RcKeys.appConfig);
    final console = <String, String>{};
    try {
      rc.getAll().forEach((k, v) {
        if (v.source == ValueSource.valueRemote) console[k] = v.asString();
      });
    } catch (_) {}
    _ads = mergeConsole(rc.getString(RcKeys.ads), console);
  }

  /// v1.6.1: the ads JSON is read however it was entered in the console:
  /// as the `ads` JSON parameter, as a JSON parameter with any other name,
  /// or as one parameter per key (all = 1, home_banner = 0, …).
  @visibleForTesting
  static Map<String, dynamic> mergeConsole(
    String adsJson,
    Map<String, String> console,
  ) {
    final out = <String, dynamic>{...parseJson(adsJson, RcKeys.ads)};
    console.forEach((k, v) {
      if (k == RcKeys.ads || k == RcKeys.appConfig) return;
      final t = v.trim();
      if (t.startsWith('{')) {
        out.addAll(parseJson(t, k));
      } else {
        out[k] = t;
      }
    });
    // A remote `ads` parameter wins over loose copies of the same keys.
    final remoteAds = console[RcKeys.ads];
    if (remoteAds != null) out.addAll(parseJson(remoteAds, RcKeys.ads));
    return out;
  }

  /// A JSON object from the console; empty (defaults) when it is missing
  /// or has a typo, so a mistake never breaks the app.
  static Map<String, dynamic> parseJson(String raw, [String name = 'json']) {
    final t = raw.trim();
    if (t.isEmpty) return const {};
    try {
      final v = jsonDecode(t);
      return v is Map<String, dynamic> ? v : const {};
    } catch (e) {
      debugPrint('$name is not valid JSON, using defaults: $e');
      return const {};
    }
  }

  /// Tests: the console values without Firebase.
  @visibleForTesting
  void debugSetConsole(Map<String, String> console) {
    _ads = mergeConsole(jsonEncode(AdsDefaults.values), console);
    revision.value++;
  }

  @visibleForTesting
  void debugSetJson({String? ads, String? appConfig}) {
    if (ads != null) _ads = parseJson(ads, RcKeys.ads);
    if (appConfig != null) _config = parseJson(appConfig, RcKeys.appConfig);
    revision.value++;
  }

  Object? _find(String key) => debugOverrides[key] ?? _ads[key] ?? _config[key];

  Object? _value(String key) {
    bool empty(Object? x) => x == null || (x is String && x.trim().isEmpty);
    final v = _find(key);
    if (!empty(v)) return v;
    for (final a in AdsDefaults.aliases(key)) {
      final old = _find(a);
      if (!empty(old)) return old;
    }
    return v ?? defaults[key];
  }

  static bool _truthy(Object? v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      return const {'1', 'true', 'yes', 'on'}.contains(v.trim().toLowerCase());
    }
    return false;
  }

  /// 1 / 0, true / false, "1" / "0", "on" / "off" all work.
  bool getBool(String key) => _truthy(_value(key));

  /// An ad switch: on only when its key AND every old alias that is set
  /// are on (a test override of the key itself wins).
  bool switchOn(String key) {
    if (debugOverrides.containsKey(key)) return _truthy(debugOverrides[key]);
    final found = [
      for (final k in [key, ...AdsDefaults.aliases(key)]) ?_find(k),
    ];
    if (found.isEmpty) return _truthy(defaults[key] ?? 1);
    return found.every(_truthy);
  }

  /// Ads at all: `all` and `allads` both on.
  bool get adsMasterOn => switchOn(RcKeys.all) && switchOn(RcKeys.allAds);

  /// A placement shows only when all & allads & its format switch & its
  /// own key are on.
  bool placementOn(String key, String formatKey) =>
      adsMasterOn && switchOn(formatKey) && switchOn(key);

  /// An interstitial on every Nth eligible screen close (1–100).
  int get interstitialInterval {
    final v = getInt(RcKeys.interstitialInterval);
    return v < 1 ? 1 : (v > 100 ? 100 : v);
  }

  /// Minimum time between app open ads.
  Duration get appOpenInterval {
    final v = getInt(RcKeys.appOpenInterval);
    return Duration(seconds: v < 0 ? 0 : (v > 86400 ? 86400 : v));
  }

  /// Seconds between banner reloads (0 = no reload by the app, else ≥ 30).
  int get bannerRefreshSeconds =>
      AdsDefaults.bannerRefreshSeconds(getInt(RcKeys.bannerRefresh));

  /// Google's test ad units, even in the store build.
  bool get testMode => getBool(RcKeys.testMode);

  int getInt(String key) {
    final v = _value(key);
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? 0;
    return 0;
  }

  String getString(String key) {
    final v = _value(key);
    return v == null ? '' : '$v'.trim();
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}

/// The service when it is running (null in tests or before start-up).
RemoteConfigService? remoteConfig() => Get.isRegistered<RemoteConfigService>()
    ? Get.find<RemoteConfigService>()
    : null;
