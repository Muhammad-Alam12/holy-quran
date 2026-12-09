import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../app/routes/app_routes.dart';
import 'remote_config_service.dart';

/// Every place an ad can appear. Each one has its own Remote Config
/// switch, and `ads_enabled` turns all of them off at once.
///
/// Placement follows the Google Play / AdMob policies:
/// * banners sit at the bottom of list screens (Home, Quran list, Duas),
///   never over content, never inside the Quran or dua reader;
/// * native ads are inline cards, clearly labelled as sponsored;
/// * interstitials only at a natural break (leaving a reader), never on
///   launch, exit, or while reading, and frequency-capped;
/// * the app-open ad only when the user comes back to the app, never on
///   the very first launch and never after returning from the e-mail or
///   share sheet the app itself opened;
/// * nothing is requested before the user's consent (Google UMP) where
///   consent is required.
enum AdSlot {
  bannerHome(RcKeys.adBannerHome, RcKeys.unitBanner),
  bannerQuran(RcKeys.adBannerQuran, RcKeys.unitBanner),
  bannerDuas(RcKeys.adBannerDuas, RcKeys.unitBanner),
  nativeHome(RcKeys.adNativeHome, RcKeys.unitNative),
  nativeDuas(RcKeys.adNativeDuas, RcKeys.unitNative),
  interstitial(RcKeys.adInterstitial, RcKeys.unitInterstitial),
  appOpen(RcKeys.adAppOpen, RcKeys.unitAppOpen);

  const AdSlot(this.switchKey, this.unitKey);
  final String switchKey;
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
  int _readerExits = 0;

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

  /// Master switch from Firebase.
  bool get adsEnabled => _rc.getBool(RcKeys.adsEnabled);

  String unitFor(AdSlot slot) {
    String test() {
      final t = _testUnits[slot.unitKey]!;
      return Platform.isAndroid ? t.$1 : t.$2;
    }

    if (!_platformSupported) return '';
    // ADS_TEST builds always use test units, so testing never clicks the
    // developer's real ads (an AdMob policy violation).
    if (testAds) return test();
    final id = _rc.getString(slot.unitKey);
    if (id.isNotEmpty) return id;
    return kDebugMode ? test() : '';
  }

  /// Whether [slot] may show right now: master switch, the slot's own
  /// switch, a unit ID, and consent / SDK ready.
  bool isOn(AdSlot slot) =>
      ready.value &&
      adsEnabled &&
      _rc.getBool(slot.switchKey) &&
      unitFor(slot).isNotEmpty;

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
    if (!isOn(AdSlot.interstitial)) {
      _interstitial?.dispose();
      _interstitial = null;
    }
    if (!isOn(AdSlot.appOpen)) {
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
    if (!isOn(AdSlot.interstitial) ||
        _interstitial != null ||
        _loadingInterstitial) {
      return;
    }
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: unitFor(AdSlot.interstitial),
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

  /// Called when the user leaves the Quran or dua reader: a natural break.
  /// Shows at most once every `interstitial_every_n` exits and never
  /// sooner than `interstitial_min_seconds` after the last full-screen ad.
  void onReaderClosed() {
    if (!isOn(AdSlot.interstitial)) return;
    _readerExits++;
    final everyN = _rc.getInt(RcKeys.interstitialEveryN).clamp(1, 100);
    final minGap = Duration(
      seconds: _rc.getInt(RcKeys.interstitialMinSeconds).clamp(30, 86400),
    );
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    if (_readerExits % everyN != 0) return;
    if (DateTime.now().difference(_lastFullScreen) < minGap) return;
    if (_fullScreenShowing) return;
    _interstitial = null;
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
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        _fullScreenShowing = false;
        a.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  // ---------------------------------------------------------------- App open

  void _loadAppOpen() {
    if (!isOn(AdSlot.appOpen) || _appOpen != null || _loadingAppOpen) return;
    _loadingAppOpen = true;
    AppOpenAd.load(
      adUnitId: unitFor(AdSlot.appOpen),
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

  void _showAppOpenIfAvailable() {
    if (!isOn(AdSlot.appOpen) || _fullScreenShowing) return;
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
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        _fullScreenShowing = false;
        a.dispose();
        _loadAppOpen();
      },
    );
    ad.show();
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

/// Shows an interstitial (when one is due) as the user leaves a reader.
class AdsRouteObserver extends NavigatorObserver {
  static const _readers = {AppRoutes.duaReader, AppRoutes.surahReader};

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (route is PageRoute && _readers.contains(route.settings.name)) {
      // After the pop animation, so the ad never covers the reader.
      Future<void>.delayed(
        const Duration(milliseconds: 450),
        () => adsService()?.onReaderClosed(),
      );
    }
  }
}
