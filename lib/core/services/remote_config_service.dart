import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../constants/app_info.dart';

/// v1.6: switches the developer controls from the Firebase console
/// (Remote Config): every ad slot on its own, one master switch for all
/// ads, the ad unit IDs, the interstitial frequency cap and the
/// "Donate now" card.
///
/// The app keeps working with no Firebase at all (no google-services.json,
/// offline, a failed fetch): every value then falls back to [defaults],
/// and with no ad unit ID in a release build no ad is ever requested.
///
/// Everything lives in ONE Remote Config parameter, `app_config`, whose
/// value is a JSON object. Every ad placement is its own key, 1 (on) or
/// 0 (off), named format_screen:
///
///   all_ads            master switch: 0 turns every ad off at once
///   app_open_splash    app open ad as the splash screen ends
///   app_open_resume    app open ad when the user comes back to the app
///   banner_onboarding  banner under the introduction
///   inter_onboarding   interstitial as the introduction finishes
///   banner_<screen>    banner at the bottom of that screen
///   native_<screen>    native ad card inside that screen
///   inter_<screen>     interstitial when the user leaves that screen
///
/// firebase/app_config.json in the repo is the full object, ready to
/// paste. A key left out keeps its default below.
class RcKeys {
  RcKeys._();

  /// The single Remote Config parameter holding the JSON.
  static const appConfig = 'app_config';

  // ---- Ads.
  static const allAds = 'all_ads';
  static const appOpenSplash = 'app_open_splash';
  static const appOpenResume = 'app_open_resume';
  static const bannerOnboarding = 'banner_onboarding';
  static const interOnboarding = 'inter_onboarding';
  static const bannerHome = 'banner_home';
  static const bannerQuran = 'banner_quran';
  static const bannerDuas = 'banner_duas';
  static const nativeHome = 'native_home';
  static const nativeDuas = 'native_duas';

  // ---- Ad unit IDs (AdMob › Apps › Ad units).
  static const unitBanner = 'ad_unit_banner';
  static const unitNative = 'ad_unit_native';
  static const unitInterstitial = 'ad_unit_inter';
  static const unitAppOpen = 'ad_unit_app_open';

  // ---- Interstitial frequency cap (all inter_<screen> share it; the
  // onboarding one is shown once and is not counted).
  /// Show an interstitial at most once per this many screen exits.
  static const interEveryN = 'inter_every_n';

  /// …and never sooner than this many seconds after the last full-screen ad.
  static const interGapSeconds = 'inter_gap_seconds';

  /// Longest the splash waits for its app open ad (seconds).
  static const splashAdWaitSeconds = 'app_open_splash_wait';

  // ---- Donate now.
  static const donateEnabled = 'donate_enabled';
  static const donateEmail = 'donate_email';
  static const donateMessage = 'donate_message';
}

/// The screens other than Home's tabs, by route: `banner_<name>` and
/// `inter_<name>` switch their ads. Pages opened with Get.to() are named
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

  /// Screen name for a route, or null for screens that never show ads
  /// (splash, Home itself, legal pages, sheets and dialogs).
  static String? forRoute(String? route) {
    if (route == null) return null;
    final path = route.split('?').first;
    return byRoute[path];
  }

  /// Banner off by default on screens where people read or count, so the
  /// text keeps the whole screen until the developer decides otherwise.
  static const _noBannerByDefault = {
    'surah_reader',
    'dua_reader',
    'nahj_reader',
    'kafi_reader',
    'tasbeeh',
    'alarm_edit',
    'ai_chat',
  };

  static Map<String, Object> get defaults => {
    for (final name in byRoute.values.toSet()) ...{
      'banner_$name': _noBannerByDefault.contains(name) ? 0 : 1,
      'inter_$name': 1,
    },
  };
}

class RemoteConfigService extends GetxService {
  /// Values used until (or unless) Firebase answers. Ads are on but need
  /// unit IDs; donate is off so a store review never sees it unless the
  /// developer turns it on.
  static final Map<String, Object> defaults = {
    ...AdScreens.defaults,
    RcKeys.allAds: 1,
    RcKeys.appOpenSplash: 1,
    RcKeys.appOpenResume: 1,
    RcKeys.bannerOnboarding: 1,
    RcKeys.interOnboarding: 1,
    RcKeys.bannerHome: 1,
    RcKeys.bannerQuran: 1,
    RcKeys.bannerDuas: 1,
    RcKeys.nativeHome: 1,
    RcKeys.nativeDuas: 1,
    RcKeys.unitBanner: '',
    RcKeys.unitNative: '',
    RcKeys.unitInterstitial: '',
    RcKeys.unitAppOpen: '',
    RcKeys.interEveryN: 3,
    RcKeys.interGapSeconds: 180,
    RcKeys.splashAdWaitSeconds: 5,
    RcKeys.donateEnabled: 0,
    RcKeys.donateEmail: AppInfo.contactEmail,
    RcKeys.donateMessage: '',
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
      await rc.setDefaults({RcKeys.appConfig: jsonEncode(defaults)});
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
    } catch (e) {
      debugPrint('Remote Config fetch failed: $e');
    }
  }

  /// The parsed `app_config` JSON (empty until Firebase answers).
  Map<String, dynamic> _config = const {};

  void _parse() {
    final raw = _rc?.getString(RcKeys.appConfig).trim() ?? '';
    if (raw.isEmpty) {
      _config = const {};
      return;
    }
    try {
      final v = jsonDecode(raw);
      _config = v is Map<String, dynamic> ? v : const {};
    } catch (e) {
      // A typo in the console must never break the app: keep defaults.
      debugPrint('app_config is not valid JSON, using defaults: $e');
      _config = const {};
    }
  }

  Object? _value(String key) =>
      debugOverrides[key] ?? _config[key] ?? defaults[key];

  /// 1 / 0, true / false, "1" / "0", "on" / "off" all work.
  bool getBool(String key) {
    final v = _value(key);
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      return const {'1', 'true', 'yes', 'on'}.contains(v.trim().toLowerCase());
    }
    return false;
  }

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
