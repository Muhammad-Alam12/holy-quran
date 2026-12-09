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
/// value is a JSON object: switches are 1 (on) or 0 (off), the rest are
/// text / numbers. firebase/app_config.json in the repo is the full
/// object, ready to paste; a key left out keeps its default below.
///
///   {"ads_enabled": 1, "ad_banner_home": 1, ..., "donate_enabled": 0}
class RcKeys {
  RcKeys._();

  /// The single Remote Config parameter holding the JSON.
  static const appConfig = 'app_config';

  // ---- Ads: master switch, then one switch per slot.
  static const adsEnabled = 'ads_enabled';
  static const adBannerHome = 'ad_banner_home';
  static const adBannerQuran = 'ad_banner_quran';
  static const adBannerDuas = 'ad_banner_duas';
  static const adNativeHome = 'ad_native_home';
  static const adNativeDuas = 'ad_native_duas';
  static const adInterstitial = 'ad_interstitial';
  static const adAppOpen = 'ad_app_open';

  // ---- Ad unit IDs (AdMob › Apps › Ad units).
  static const unitBanner = 'ad_unit_banner';
  static const unitNative = 'ad_unit_native';
  static const unitInterstitial = 'ad_unit_interstitial';
  static const unitAppOpen = 'ad_unit_app_open';

  // ---- Interstitial frequency cap.
  /// Show an interstitial at most once per this many reader exits.
  static const interstitialEveryN = 'interstitial_every_n';

  /// …and never sooner than this many seconds after the last full-screen ad.
  static const interstitialMinSeconds = 'interstitial_min_seconds';

  // ---- Donate now.
  static const donateEnabled = 'donate_enabled';
  static const donateEmail = 'donate_email';
  static const donateMessage = 'donate_message';
}

class RemoteConfigService extends GetxService {
  /// Values used until (or unless) Firebase answers. Ads are on but need
  /// unit IDs; donate is off so a store review never sees it unless the
  /// developer turns it on.
  static const Map<String, Object> defaults = {
    RcKeys.adsEnabled: 1,
    RcKeys.adBannerHome: 1,
    RcKeys.adBannerQuran: 1,
    RcKeys.adBannerDuas: 1,
    RcKeys.adNativeHome: 1,
    RcKeys.adNativeDuas: 1,
    RcKeys.adInterstitial: 1,
    RcKeys.adAppOpen: 1,
    RcKeys.unitBanner: '',
    RcKeys.unitNative: '',
    RcKeys.unitInterstitial: '',
    RcKeys.unitAppOpen: '',
    RcKeys.interstitialEveryN: 3,
    RcKeys.interstitialMinSeconds: 180,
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
  final Map<String, Object> debugOverrides = {};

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
