/// v1.6: every ad switch and number, controlled from Firebase Remote Config.
///
/// The keys below are the Remote Config parameter names. Add any of them in
/// the Firebase console (Remote Config) to change it for every user without
/// a new APK; a key that is not set there keeps the default shown here.
///
/// | Key                              | Type   | Default |
/// |----------------------------------|--------|---------|
/// | ads_enabled                      | bool   | true    | master switch: false turns every ad off
/// | app_open_enabled                 | bool   | true    | both app-open placements
/// | app_open_splash_enabled          | bool   | true    | app-open ad on the splash (cold start)
/// | app_open_resume_enabled          | bool   | true    | app-open ad when the app comes back
/// | app_open_resume_cooldown_seconds | int    | 60      | least time between two resume ads
/// | app_open_min_background_seconds  | int    | 5       | app must be away this long first
/// | app_open_skip_first_launch       | bool   | true    | no ad before the introduction
/// | interstitial_enabled             | bool   | true    | interstitials between screens
/// | interstitial_every_n_taps        | int    | 4       | show on every Nth screen opened
/// | interstitial_min_seconds         | int    | 60      | least time between two interstitials
/// | ads_excluded_routes              | string | /quran/reader | comma-separated screens with no ads
/// | ads_max_content_rating           | string | PG      | G, PG, T or MA
/// | admob_app_open_unit_id           | string | (Google test id) |
/// | admob_interstitial_unit_id       | string | (Google test id) |
class AdsConfig {
  const AdsConfig({
    this.adsEnabled = true,
    this.appOpenEnabled = true,
    this.appOpenSplashEnabled = true,
    this.appOpenResumeEnabled = true,
    this.appOpenResumeCooldown = const Duration(seconds: 60),
    this.appOpenMinBackground = const Duration(seconds: 5),
    this.appOpenSkipFirstLaunch = true,
    this.interstitialEnabled = true,
    this.interstitialEveryNTaps = 4,
    this.interstitialMinGap = const Duration(seconds: 60),
    this.excludedRoutes = const {'/quran/reader'},
    this.maxContentRating = 'PG',
    this.appOpenUnitId = testAppOpenId,
    this.interstitialUnitId = testInterstitialId,
  });

  // Google's public test ad units (safe to click while developing). Replace
  // them in Remote Config with the real units from the AdMob console.
  static const String testAppOpenId = 'ca-app-pub-3940256099942544/9257395921';
  static const String testInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';

  static const String kAdsEnabled = 'ads_enabled';
  static const String kAppOpenEnabled = 'app_open_enabled';
  static const String kAppOpenSplash = 'app_open_splash_enabled';
  static const String kAppOpenResume = 'app_open_resume_enabled';
  static const String kAppOpenCooldown = 'app_open_resume_cooldown_seconds';
  static const String kAppOpenMinBackground = 'app_open_min_background_seconds';
  static const String kAppOpenSkipFirst = 'app_open_skip_first_launch';
  static const String kInterstitialEnabled = 'interstitial_enabled';
  static const String kInterstitialEveryN = 'interstitial_every_n_taps';
  static const String kInterstitialMinSeconds = 'interstitial_min_seconds';
  static const String kExcludedRoutes = 'ads_excluded_routes';
  static const String kMaxRating = 'ads_max_content_rating';
  static const String kAppOpenUnit = 'admob_app_open_unit_id';
  static const String kInterstitialUnit = 'admob_interstitial_unit_id';

  final bool adsEnabled;
  final bool appOpenEnabled;
  final bool appOpenSplashEnabled;
  final bool appOpenResumeEnabled;
  final Duration appOpenResumeCooldown;
  final Duration appOpenMinBackground;
  final bool appOpenSkipFirstLaunch;
  final bool interstitialEnabled;
  final int interstitialEveryNTaps;
  final Duration interstitialMinGap;
  final Set<String> excludedRoutes;
  final String maxContentRating;
  final String appOpenUnitId;
  final String interstitialUnitId;

  bool get splashAdOn => adsEnabled && appOpenEnabled && appOpenSplashEnabled;
  bool get resumeAdOn => adsEnabled && appOpenEnabled && appOpenResumeEnabled;
  bool get interstitialOn => adsEnabled && interstitialEnabled;
  bool get anyAdOn => splashAdOn || resumeAdOn || interstitialOn;

  /// The Remote Config defaults, in the shape `setDefaults` takes.
  static Map<String, dynamic> get defaults {
    const d = AdsConfig();
    return {
      kAdsEnabled: d.adsEnabled,
      kAppOpenEnabled: d.appOpenEnabled,
      kAppOpenSplash: d.appOpenSplashEnabled,
      kAppOpenResume: d.appOpenResumeEnabled,
      kAppOpenCooldown: d.appOpenResumeCooldown.inSeconds,
      kAppOpenMinBackground: d.appOpenMinBackground.inSeconds,
      kAppOpenSkipFirst: d.appOpenSkipFirstLaunch,
      kInterstitialEnabled: d.interstitialEnabled,
      kInterstitialEveryN: d.interstitialEveryNTaps,
      kInterstitialMinSeconds: d.interstitialMinGap.inSeconds,
      kExcludedRoutes: d.excludedRoutes.join(','),
      kMaxRating: d.maxContentRating,
      kAppOpenUnit: d.appOpenUnitId,
      kInterstitialUnit: d.interstitialUnitId,
    };
  }

  /// Builds the config from Remote Config readers. Bad values fall back to
  /// safe ones: interstitials are never more often than every 2nd screen or
  /// 30 seconds apart (AdMob's guidance against frequent interstitials).
  factory AdsConfig.read({
    required bool Function(String) getBool,
    required int Function(String) getInt,
    required String Function(String) getString,
  }) {
    const d = AdsConfig();
    String unit(String key, String fallback) {
      final v = getString(key).trim();
      return v.startsWith('ca-app-pub-') ? v : fallback;
    }

    final routes = getString(kExcludedRoutes)
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final rating = getString(kMaxRating).trim().toUpperCase();
    return AdsConfig(
      adsEnabled: getBool(kAdsEnabled),
      appOpenEnabled: getBool(kAppOpenEnabled),
      appOpenSplashEnabled: getBool(kAppOpenSplash),
      appOpenResumeEnabled: getBool(kAppOpenResume),
      appOpenResumeCooldown: Duration(
        seconds: getInt(kAppOpenCooldown).clamp(15, 86400),
      ),
      appOpenMinBackground: Duration(
        seconds: getInt(kAppOpenMinBackground).clamp(0, 3600),
      ),
      appOpenSkipFirstLaunch: getBool(kAppOpenSkipFirst),
      interstitialEnabled: getBool(kInterstitialEnabled),
      interstitialEveryNTaps: getInt(kInterstitialEveryN).clamp(2, 1000),
      interstitialMinGap: Duration(
        seconds: getInt(kInterstitialMinSeconds).clamp(30, 86400),
      ),
      // The Quran reader never shows ads, whatever the console says.
      excludedRoutes: {...d.excludedRoutes, ...routes},
      maxContentRating: const {'G', 'PG', 'T', 'MA'}.contains(rating)
          ? rating
          : d.maxContentRating,
      appOpenUnitId: unit(kAppOpenUnit, d.appOpenUnitId),
      interstitialUnitId: unit(kInterstitialUnit, d.interstitialUnitId),
    );
  }

  /// Whether [route] (a GetX route name, query string ignored) is ad-free.
  bool isExcluded(String? route) {
    if (route == null) return false;
    final path = route.split('?').first;
    return excludedRoutes.any((r) => path == r || path.startsWith('$r/'));
  }
}

/// Pure frequency rules, kept apart from the SDK so they can be unit-tested.
class AdPacing {
  AdPacing({DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final DateTime Function() _now;
  int _screens = 0;
  DateTime? _lastInterstitial;
  DateTime? _lastAppOpen;
  DateTime? _backgroundedAt;

  /// Any full-screen ad (either kind) was just shown.
  DateTime? get lastFullScreen {
    final a = _lastInterstitial, b = _lastAppOpen;
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  /// Counts a screen the user opened; true when an interstitial is due.
  bool onScreenOpened(AdsConfig c, String? route) {
    if (!c.interstitialOn || c.isExcluded(route)) return false;
    _screens++;
    if (_screens < c.interstitialEveryNTaps) return false;
    final last = lastFullScreen;
    if (last != null && _now().difference(last) < c.interstitialMinGap) {
      return false;
    }
    return true;
  }

  void interstitialShown() {
    _screens = 0;
    _lastInterstitial = _now();
  }

  void appOpenShown() => _lastAppOpen = _now();

  void backgrounded() => _backgroundedAt = _now();

  /// True when a resume app-open ad may show on [route].
  bool resumeAllowed(AdsConfig c, String? route) {
    if (!c.resumeAdOn || c.isExcluded(route)) return false;
    final away = _backgroundedAt;
    _backgroundedAt = null;
    if (away == null || _now().difference(away) < c.appOpenMinBackground) {
      return false;
    }
    final last = lastFullScreen;
    if (last != null && _now().difference(last) < c.appOpenResumeCooldown) {
      return false;
    }
    return true;
  }
}
