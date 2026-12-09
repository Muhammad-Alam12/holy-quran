import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'remote_config_service.dart';

/// The four AdMob formats. Each placement key (banner_home, inter_qibla,
/// app_open_splash, ...) in the Firebase `app_config` JSON is one format on
/// one screen, switched with 1 / 0; `all_ads` turns every one off.
///
/// Placement follows the Google Play / AdMob policies:
/// * banners sit at the bottom of a screen, never over content and with a
///   gap from the navigation buttons;
/// * native ads are inline cards, clearly labelled as sponsored;
/// * interstitials only at a natural break (leaving a screen, finishing
///   the introduction), never while reading, and frequency-capped;
/// * the splash app open ad only as the splash ends, the resume one only
///   when the user comes back, never after the e-mail / share sheet the
///   app itself opened;
/// * nothing is requested before the user's consent (Google UMP) where
///   consent is required.
enum AdFormat {
  banner(RcKeys.unitBanner),
  native(RcKeys.unitNative),
  inter(RcKeys.unitInterstitial),
  appOpen(RcKeys.unitAppOpen);

  const AdFormat(this.unitKey);
  final String unitKey;
}

class AdsService extends GetxService {
  AdsService(this._rc);
  final RemoteConfigService _rc;

  /// Test builds: `flutter build apk --dart-define=ADS_TEST=true` shows
  /// Google's test ads in every slot (never ship such a build to Play).
  static const testAds = bool.fromEnvironment('ADS_TEST');

  /// Google's public test units, used in debug and ADS_TEST builds when the
  /// console has no unit ID yet. Store release builds never fall back to
  /// them.
  static const _testUnits = {
    RcKeys.unitBanner: (
      'ca-app-pub-3940256099942544/9214589741',
      'ca-app-pub-3940256099942544/2435281174',
    ),
    RcKeys.unitNative: (
      'ca-app-pub-3940256099942544/2247696110',
      'ca-app-pub-3940256099942544/3986624511',
    ),
    RcKeys.unitInterstitial: (
      'ca-app-pub-3940256099942544/1033173712',
      'ca-app-pub-3940256099942544/4411468910',
    ),
    RcKeys.unitAppOpen: (
      'ca-app-pub-3940256099942544/9257395921',
      'ca-app-pub-3940256099942544/5575463023',
    ),
  };

  /// True once the Mobile Ads SDK is initialised and consent allows ads.
  final ready = false.obs;

  /// How many full-screen ads were shown (read by the integration tests).
  @visibleForTesting
  int interstitialsShown = 0;
  @visibleForTesting
  int appOpensShown = 0;

  @visibleForTesting
  bool get interstitialLoaded => _interstitial != null;
  @visibleForTesting
  bool get appOpenLoaded => _appOpen != null;

  /// Integration tests: what a return to the app does.
  @visibleForTesting
  void debugOnAppForeground() => _showAppOpenIfAvailable();

  InterstitialAd? _interstitial;
  bool _loadingInterstitial = false;
  int _screenExits = 0;

  AppOpenAd? _appOpen;
  DateTime? _appOpenLoadedAt;
  bool _loadingAppOpen = false;

  bool _fullScreenShowing = false;
  DateTime _lastFullScreen = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _suppressAppOpenUntil;
  StreamSubscription<AppState>? _appState;
  Worker? _configWorker;

  /// Rebuilds ad widgets when Remote Config or consent changes.
  int get revision => _rc.revision.value + (ready.value ? 1 : 0);

  bool get _platformSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Master switch from Firebase (`all_ads`).
  bool get adsEnabled => _rc.getBool(RcKeys.allAds);

  String unitFor(AdFormat format) {
    String test() {
      final t = _testUnits[format.unitKey]!;
      return Platform.isAndroid ? t.$1 : t.$2;
    }

    if (!_platformSupported) return '';
    // ADS_TEST builds always use test units, so testing never clicks the
    // developer's real ads (an AdMob policy violation).
    if (testAds) return test();
    final id = _rc.getString(format.unitKey);
    if (id.isNotEmpty) return id;
    return kDebugMode ? test() : '';
  }

  /// Whether the placement [key] (e.g. banner_qibla) may show right now:
  /// all_ads, its own switch, a unit ID, and consent / SDK ready.
  bool isOn(String key, AdFormat format) =>
      ready.value &&
      adsEnabled &&
      _rc.getBool(key) &&
      unitFor(format).isNotEmpty;

  /// Any interstitial placement switched on (worth preloading one).
  bool get _anyInterOn {
    if (!ready.value || !adsEnabled || unitFor(AdFormat.inter).isEmpty) {
      return false;
    }
    if (_rc.getBool(RcKeys.interOnboarding)) return true;
    return AdScreens.byRoute.values.any((n) => _rc.getBool('inter_$n'));
  }

  bool get _anyAppOpenOn =>
      isOn(RcKeys.appOpenSplash, AdFormat.appOpen) ||
      isOn(RcKeys.appOpenResume, AdFormat.appOpen);

  /// Starts the SDK after the first frame (never delays the app opening).
  Future<void> start() async {
    if (!_platformSupported) return;
    _configWorker = ever(_rc.revision, (_) => _onConfigChanged());
    if (!adsEnabled) return;
    await _initialise();
  }

  Future<void> _initialise() async {
    if (ready.value) return;
    final canRequest = await _gatherConsent();
    if (!canRequest) return;
    await MobileAds.instance.initialize();
    ready.value = true;
    _preloadFullScreen();
    AppStateEventNotifier.startListening();
    _appState ??= AppStateEventNotifier.appStateStream.listen((s) {
      if (s == AppState.foreground) _showAppOpenIfAvailable();
    });
  }

  /// Google UMP: shows the consent form where the law requires it (EEA,
  /// UK, Switzerland) and tells whether ads may be requested.
  Future<bool> _gatherConsent() async {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        if (!done.isCompleted) done.complete();
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future.timeout(const Duration(seconds: 15), onTimeout: () {});
    try {
      return await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      return false;
    }
  }

  /// Whether the "Privacy options" (change ad consent) entry must be shown.
  Future<bool> privacyOptionsRequired() async {
    if (!_platformSupported) return false;
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((_) {});
  }

  void _onConfigChanged() {
    if (adsEnabled && !ready.value) {
      unawaited(_initialise());
      return;
    }
    if (!_anyInterOn) {
      _interstitial?.dispose();
      _interstitial = null;
    }
    if (!_anyAppOpenOn) {
      _appOpen?.dispose();
      _appOpen = null;
    }
    _preloadFullScreen();
  }

  void _preloadFullScreen() {
    _loadInterstitial();
    _loadAppOpen();
  }

  // ---------------------------------------------------------------- Interstitial

  void _loadInterstitial() {
    if (!_anyInterOn || _interstitial != null || _loadingInterstitial) {
      return;
    }
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: unitFor(AdFormat.inter),
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (e) {
          _loadingInterstitial = false;
          debugPrint('Interstitial failed: $e');
        },
      ),
    );
  }

  /// The user left [screen] (a name from [AdScreens]): shows an
  /// interstitial when `inter_<screen>` is on, at most once every
  /// `inter_every_n` exits and never sooner than `inter_gap_seconds`
  /// after the last full-screen ad.
  void onScreenClosed(String screen) {
    final key = 'inter_$screen';
    if (!isOn(key, AdFormat.inter)) return;
    _screenExits++;
    final everyN = _rc.getInt(RcKeys.interEveryN).clamp(1, 100);
    final minGap = Duration(
      seconds: _rc.getInt(RcKeys.interGapSeconds).clamp(30, 86400),
    );
    if (_interstitial == null) {
      _loadInterstitial();
      return;
    }
    if (_screenExits % everyN != 0) return;
    if (DateTime.now().difference(_lastFullScreen) < minGap) return;
    _showInterstitial();
  }

  /// The introduction is finishing: shows the `inter_onboarding` ad once
  /// (waits up to a few seconds for it to load) and completes when it is
  /// closed or when there is none, so the app then moves on to Home.
  Future<void> showOnboardingInterstitial() async {
    if (!_platformSupported || !adsEnabled) return;
    if (!_rc.getBool(RcKeys.interOnboarding)) return;
    await _waitUntil(
      () => !ready.value || _interstitial != null || !_anyInterOn,
      const Duration(seconds: 4),
    );
    if (!isOn(RcKeys.interOnboarding, AdFormat.inter)) return;
    await _showInterstitial();
  }

  Future<void> _showInterstitial() async {
    final ad = _interstitial;
    if (ad == null || _fullScreenShowing) return;
    _interstitial = null;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _fullScreenShowing = true;
        interstitialsShown++;
      },
      onAdDismissedFullScreenContent: (a) {
        _fullScreenShowing = false;
        _lastFullScreen = DateTime.now();
        a.dispose();
        _loadInterstitial();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        _fullScreenShowing = false;
        a.dispose();
        _loadInterstitial();
        if (!closed.isCompleted) closed.complete();
      },
    );
    await ad.show();
    await closed.future;
  }

  /// Polls [done] until true or [max] passes.
  Future<void> _waitUntil(bool Function() done, Duration max) async {
    final end = DateTime.now().add(max);
    while (!done() && DateTime.now().isBefore(end)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }

  // ---------------------------------------------------------------- App open

  void _loadAppOpen() {
    if (!_anyAppOpenOn || _appOpen != null || _loadingAppOpen) return;
    _loadingAppOpen = true;
    AppOpenAd.load(
      adUnitId: unitFor(AdFormat.appOpen),
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAppOpen = false;
          _appOpen = ad;
          _appOpenLoadedAt = DateTime.now();
        },
        onAdFailedToLoad: (e) {
          _loadingAppOpen = false;
          debugPrint('App open failed: $e');
        },
      ),
    );
  }

  /// The app is about to open another app (e-mail, share sheet) for the
  /// user: do not greet them with an ad when they come back.
  void suppressAppOpen([Duration d = const Duration(minutes: 3)]) {
    _suppressAppOpenUntil = DateTime.now().add(d);
  }

  /// The splash is ending: shows the `app_open_splash` ad (waits up to
  /// `app_open_splash_wait` seconds for consent, the SDK and the ad) and
  /// completes when it is closed or when there is none.
  Future<void> showSplashAppOpen() async {
    if (!_platformSupported || !adsEnabled) return;
    if (!_rc.getBool(RcKeys.appOpenSplash)) return;
    final wait = Duration(
      seconds: _rc.getInt(RcKeys.splashAdWaitSeconds).clamp(1, 10),
    );
    await _waitUntil(
      () => _appOpen != null || (ready.value && !_anyAppOpenOn),
      wait,
    );
    if (!isOn(RcKeys.appOpenSplash, AdFormat.appOpen)) return;
    await _showAppOpen();
  }

  void _showAppOpenIfAvailable() {
    if (!isOn(RcKeys.appOpenResume, AdFormat.appOpen) || _fullScreenShowing) {
      return;
    }
    final until = _suppressAppOpenUntil;
    if (until != null && DateTime.now().isBefore(until)) {
      _suppressAppOpenUntil = null;
      return;
    }
    // Not while a dialog / sheet is up, and not right after another ad.
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) return;
    if (DateTime.now().difference(_lastFullScreen) <
        const Duration(minutes: 2)) {
      return;
    }
    unawaited(_showAppOpen());
  }

  Future<void> _showAppOpen() async {
    if (_fullScreenShowing) return;
    final ad = _appOpen;
    final loadedAt = _appOpenLoadedAt;
    if (ad == null || loadedAt == null) {
      _loadAppOpen();
      return;
    }
    // App open ads expire after four hours.
    if (DateTime.now().difference(loadedAt) > const Duration(hours: 4)) {
      ad.dispose();
      _appOpen = null;
      _loadAppOpen();
      return;
    }
    _appOpen = null;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _fullScreenShowing = true;
        appOpensShown++;
      },
      onAdDismissedFullScreenContent: (a) {
        _fullScreenShowing = false;
        _lastFullScreen = DateTime.now();
        a.dispose();
        _loadAppOpen();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        _fullScreenShowing = false;
        a.dispose();
        _loadAppOpen();
        if (!closed.isCompleted) closed.complete();
      },
    );
    await ad.show();
    await closed.future;
  }

  @override
  void onClose() {
    _appState?.cancel();
    _configWorker?.dispose();
    _interstitial?.dispose();
    _appOpen?.dispose();
    super.onClose();
  }
}

/// The service when it is running (null in tests / unsupported platforms).
AdsService? adsService() =>
    Get.isRegistered<AdsService>() ? Get.find<AdsService>() : null;

/// Tracks the screen on top (for the per-screen banner) and shows the
/// screen's interstitial, when one is due, as the user leaves it.
class AdsRouteObserver extends NavigatorObserver {
  /// The route name of the page on top (dialogs and sheets ignored).
  static final current = RxnString();

  void _top(Route<dynamic>? r) {
    if (r is PageRoute) current.value = r.settings.name;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _top(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _top(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (route is! PageRoute) return;
    _top(previousRoute);
    final screen = AdScreens.forRoute(route.settings.name);
    // The introduction has its own inter_onboarding moment.
    if (screen == null || screen == 'onboarding') return;
    // After the pop animation, so the ad never covers the page.
    Future<void>.delayed(
      const Duration(milliseconds: 450),
      () => adsService()?.onScreenClosed(screen),
    );
  }
}
