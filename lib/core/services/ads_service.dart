import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../app/routes/app_routes.dart';
import '../../firebase_options.dart';
import 'ads_config.dart';
import 'app_remote_config.dart';

/// v1.6: Google AdMob ads, switched on and off from Firebase Remote Config
/// (see [AdsConfig] for every key).
///
/// * App-open ad on the splash (cold start) and when the app comes back
///   from the background.
/// * Interstitial ad between screens, on every Nth screen the user opens
///   and never more often than [AdsConfig.interstitialMinGap].
/// * Never on a Quran screen (and any screen in `ads_excluded_routes`).
///
/// Play / AdMob policy, applied here:
/// * consent first: Google's UMP consent form runs before any ad request
///   (required for users in the EEA, UK and Switzerland), and Settings has
///   a "Privacy & ad choices" entry when the form says one is needed;
/// * interstitials only at a natural break (opening a screen), never on a
///   plain tap, never twice in a row, and frequency-capped;
/// * no app-open ad on the very first launch or right after another ad;
/// * app-open ads are dropped after 4 hours (Google's expiry);
/// * ad content capped at PG by default for a religious app.
///
/// When Firebase is not set up (no google-services.json yet) the defaults
/// apply, so the app still runs with Google's test ads.
class AdsService extends GetxService {
  AdsService({this.isFirstLaunch = false});

  static AdsService? get maybe =>
      Get.isRegistered<AdsService>() ? Get.find<AdsService>() : null;

  /// True on the launch that shows the introduction.
  final bool isFirstLaunch;

  final Rx<AdsConfig> config = const AdsConfig().obs;
  final RxBool privacyOptionsRequired = false.obs;

  /// The screen on top (for the banner) and whether ads may be requested.
  final RxString currentRoute = ''.obs;
  final RxBool canShowAds = false.obs;
  final AdPacing pacing = AdPacing();

  final Completer<void> _ready = Completer<void>();
  bool _canRequestAds = false;
  bool _showing = false;
  bool _splashHandled = false;

  AppOpenAd? _appOpen;
  DateTime? _appOpenLoadedAt;
  bool _appOpenLoading = false;
  InterstitialAd? _interstitial;
  bool _interstitialLoading = false;
  StreamSubscription<AppState>? _appState;
  StreamSubscription<RemoteConfigUpdate>? _configUpdates;
  FirebaseRemoteConfig? _remote;

  static const Duration _appOpenExpiry = Duration(hours: 4);

  /// Placed on GetMaterialApp.navigatorObservers.
  late final NavigatorObserver observer = _AdsRouteObserver(this);

  /// Starts everything in the background; never throws and never blocks
  /// app start-up.
  AdsService init() {
    unawaited(_start());
    return this;
  }

  Future<void> _start() async {
    try {
      await _initFirebase();
      await _gatherConsent();
      if (!_canRequestAds) return;
      await MobileAds.instance.initialize();
      await _applyRequestConfiguration();
      canShowAds.value = true;
      AppStateEventNotifier.startListening();
      _appState = AppStateEventNotifier.appStateStream.listen(_onAppState);
      _preload();
    } catch (e) {
      debugPrint('AdsService: start failed: $e');
    } finally {
      if (!_ready.isCompleted) _ready.complete();
    }
  }

  Future<void> _initFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        try {
          // lib/firebase_options.dart from `flutterfire configure`.
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        } on UnsupportedError {
          // Not generated yet: android/app/google-services.json.
          await Firebase.initializeApp();
        }
      }
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 8),
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 1)
              : const Duration(hours: 1),
        ),
      );
      await rc.setDefaults({
        ...AdsConfig.defaults,
        ...AppRemoteConfig.defaults,
      });
      _remote = rc;
      _readConfig();
      try {
        await rc.fetchAndActivate().timeout(const Duration(seconds: 8));
      } catch (e) {
        debugPrint('AdsService: Remote Config fetch failed: $e');
      }
      _readConfig();
      // Real-time updates: a change in the console applies within seconds.
      _configUpdates = rc.onConfigUpdated.listen((_) async {
        await rc.activate();
        _readConfig();
      }, onError: (_) {});
    } catch (e) {
      // No google-services.json yet: keep the built-in defaults.
      debugPrint('AdsService: Firebase not configured ($e); using defaults');
    }
  }

  void _readConfig() {
    final rc = _remote;
    if (rc == null) return;
    AppRemoteConfig.update(rc.getString);
    final before = config.value;
    config.value = AdsConfig.read(getInt: rc.getInt, getString: rc.getString);
    final c = config.value;
    if (!c.anyAdOn) {
      _disposeAds();
    } else if (before.appOpenUnitId != c.appOpenUnitId ||
        before.interstitialUnitId != c.interstitialUnitId) {
      _disposeAds();
      _preload();
    } else {
      _preload();
    }
  }

  Future<void> _gatherConsent() async {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((FormError? e) {
          if (!done.isCompleted) done.complete();
        });
      },
      (FormError e) {
        if (!done.isCompleted) done.complete();
      },
    );
    // Never hold the app on a slow consent server.
    await done.future.timeout(const Duration(seconds: 10), onTimeout: () {});
    _canRequestAds = await ConsentInformation.instance.canRequestAds();
    privacyOptionsRequired.value =
        await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  }

  /// Settings > Privacy & ad choices.
  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((FormError? e) async {
      final could = _canRequestAds;
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
      if (!could && _canRequestAds) {
        await MobileAds.instance.initialize();
        canShowAds.value = true;
        await _applyRequestConfiguration();
        _preload();
      }
    });
  }

  Future<void> _applyRequestConfiguration() {
    return MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(maxAdContentRating: config.value.maxContentRating),
    );
  }

  bool get _ok => _canRequestAds && config.value.anyAdOn;

  /// True when the bottom banner may show on [route].
  bool bannerAllowed(String route) =>
      canShowAds.value &&
      config.value.bannerOn &&
      route.isNotEmpty &&
      !_isSplashOrIntro(route) &&
      !config.value.isExcluded(route);

  void _preload() {
    if (!_canRequestAds) return;
    final c = config.value;
    if ((c.splashAdOn || c.resumeAdOn) && !_appOpenAvailable) _loadAppOpen();
    if (c.interstitialOn && _interstitial == null) _loadInterstitial();
  }

  bool get _appOpenAvailable {
    final at = _appOpenLoadedAt;
    if (_appOpen == null || at == null) return false;
    if (DateTime.now().difference(at) > _appOpenExpiry) {
      _appOpen?.dispose();
      _appOpen = null;
      return false;
    }
    return true;
  }

  void _loadAppOpen() {
    if (_appOpenLoading) return;
    _appOpenLoading = true;
    AppOpenAd.load(
      adUnitId: config.value.appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenLoading = false;
          _appOpen = ad;
          _appOpenLoadedAt = DateTime.now();
        },
        onAdFailedToLoad: (e) {
          _appOpenLoading = false;
          debugPrint('AdsService: app-open failed to load: $e');
        },
      ),
    );
  }

  void _loadInterstitial() {
    if (_interstitialLoading) return;
    _interstitialLoading = true;
    InterstitialAd.load(
      adUnitId: config.value.interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (e) {
          _interstitialLoading = false;
          debugPrint('AdsService: interstitial failed to load: $e');
        },
      ),
    );
  }

  void _disposeAds() {
    _appOpen?.dispose();
    _appOpen = null;
    _interstitial?.dispose();
    _interstitial = null;
  }

  /// The splash calls this before opening the next screen. Waits up to
  /// [timeout] for an app-open ad and shows it; completes when the ad is
  /// closed, or at once when no ad is due.
  Future<void> showSplashAd({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    if (_splashHandled) return;
    _splashHandled = true;
    await _ready.future.timeout(timeout, onTimeout: () {});
    final c = config.value;
    if (!_ok || !c.splashAdOn) return;
    if (c.appOpenSkipFirstLaunch && isFirstLaunch) return;
    final deadline = DateTime.now().add(timeout);
    while (!_appOpenAvailable && DateTime.now().isBefore(deadline)) {
      if (!_appOpenLoading) _loadAppOpen();
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    if (!_appOpenAvailable) return;
    await _showAppOpen();
  }

  Future<void> _showAppOpen() {
    final ad = _appOpen;
    if (ad == null || _showing) return Future.value();
    final closed = Completer<void>();
    _showing = true;
    _appOpen = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => pacing.appOpenShown(),
      onAdDismissedFullScreenContent: (ad) {
        _showing = false;
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
        _preload();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        _showing = false;
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
        _preload();
      },
    );
    ad.show();
    return closed.future;
  }

  void _onAppState(AppState state) {
    if (state == AppState.background) {
      if (!_showing) pacing.backgrounded();
      return;
    }
    if (_showing || !_ok) return;
    // Resumes during the cold-start splash are the splash ad's job.
    if (!_splashHandled || _isSplashOrIntro(Get.currentRoute)) return;
    if (!pacing.resumeAllowed(config.value, Get.currentRoute)) return;
    if (_appOpenAvailable) {
      _showAppOpen();
    } else {
      _preload();
    }
  }

  static bool _isSplashOrIntro(String route) =>
      route == AppRoutes.splash || route == AppRoutes.onboarding;

  void _onScreenOpened(String? route, String? from) {
    if (!_ok || _showing) return;
    if (route == null || _isSplashOrIntro(route)) return;
    if (from == null || _isSplashOrIntro(from)) return;
    if (!pacing.onScreenOpened(config.value, route)) return;
    final ad = _interstitial;
    if (ad == null) {
      _preload();
      return;
    }
    // After the page transition, and only if the user is still there.
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      if (Get.currentRoute != route || _showing || _interstitial != ad) {
        return;
      }
      _showing = true;
      _interstitial = null;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdShowedFullScreenContent: (_) => pacing.interstitialShown(),
        onAdDismissedFullScreenContent: (ad) {
          _showing = false;
          ad.dispose();
          _preload();
        },
        onAdFailedToShowFullScreenContent: (ad, e) {
          _showing = false;
          ad.dispose();
          _preload();
        },
      );
      ad.show();
    });
  }

  @override
  void onClose() {
    _appState?.cancel();
    _configUpdates?.cancel();
    _disposeAds();
    super.onClose();
  }
}

/// Counts the screens the user opens (page routes only: dialogs and bottom
/// sheets do not count).
class _AdsRouteObserver extends NavigatorObserver {
  _AdsRouteObserver(this._ads);

  final AdsService _ads;

  void _top(Route<dynamic>? route) {
    if (route is PageRoute) _ads.currentRoute.value = route.settings.name ?? '';
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PageRoute) return;
    _top(route);
    _ads._onScreenOpened(route.settings.name, previousRoute?.settings.name);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _top(previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _top(newRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name == _ads.currentRoute.value) _top(previousRoute);
  }
}
