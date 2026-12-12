import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'remote_config_service.dart';

/// The AdMob formats. Each placement key (home_banner, qibla_inter,
/// splash_app_open, ...) in the Firebase `ads` JSON is one format on one
/// screen, switched with 1 / 0; it shows only when `all`, `allads` and its
/// format switch (`banner`, `interstitial`, `native`, `app_open`,
/// `rewarded`) are 1 too.
///
/// Placement follows the Google Play / AdMob policies:
/// * banners sit at the bottom of a screen, never over content and with a
///   gap from the navigation buttons;
/// * native ads are inline cards, clearly labelled as sponsored;
/// * interstitials only at a natural break (leaving a screen, finishing
///   the introduction), never while reading or on app exit, and
///   frequency-capped (interstitial_interval + inter_gap_seconds);
/// * the app exit gets an "Exit app?" dialog with a native ad instead;
/// * the rewarded ad is only shown when the user taps "Support us by
///   watching an ad";
/// * the splash app open ad only as the splash ends, the resume one only
///   when the user comes back, never after the e-mail / share sheet the
///   app itself opened;
/// * nothing is requested before the user's consent (Google UMP) where
///   consent is required.
enum AdFormat {
  banner(RcKeys.unitBanner, RcKeys.banner),
  native(RcKeys.unitNative, RcKeys.native),
  inter(RcKeys.unitInterstitial, RcKeys.interstitial),
  appOpen(RcKeys.unitAppOpen, RcKeys.appOpen),
  rewarded(RcKeys.unitRewarded, RcKeys.rewarded);

  const AdFormat(this.unitKey, this.switchKey);

  /// Its ad unit ID key in `app_config`.
  final String unitKey;

  /// Its format switch in the `ads` JSON.
  final String switchKey;
}

/// v1.7.0: the user actions that may be followed by an interstitial, each
/// switched by the existing `<screen>_inter` key of the screen it belongs
/// to (so the one centralized Remote Config JSON controls them).
class AdActions {
  AdActions._();

  /// Search the Quran (submitted search).
  static const searchAyahs = 'quran_search_inter';

  /// Bookmark an ayah (counted in the reader, shown after reading).
  static const bookmark = 'bookmarks_inter';

  /// Save a library page (Nahj al-Balagha, al-Kafi).
  static const libraryBookmark = 'library_saved_inter';

  /// Add a dua / ziyarat to favourites.
  static const favourite = 'dua_list_inter';

  /// Prayer times → My alarms.
  static const prayerToAlarm = 'prayer_inter';

  /// "Add alarm" on My alarms.
  static const addAlarm = 'alarms_inter';

  /// Save an alarm (after it is saved and scheduled).
  static const saveAlarm = 'alarm_edit_inter';

  /// Create / save a tasbeeh (after it is saved).
  static const createTasbeeh = 'tasbeeh_inter';
  static const saveTasbeeh = 'tasbeeh_inter';

  static const all = {
    searchAyahs,
    bookmark,
    libraryBookmark,
    favourite,
    prayerToAlarm,
    addAlarm,
    saveAlarm,
    createTasbeeh,
  };
}

/// Pure pacing rules (unit tested).
class AdPacing {
  AdPacing._();

  /// The [exits]th eligible screen close shows an interstitial when it is
  /// a multiple of [everyN] and the last full-screen ad is [minGap] old.
  static bool interDue({
    required int exits,
    required int everyN,
    required Duration sinceLastFullScreen,
    required Duration minGap,
  }) => exits % (everyN < 1 ? 1 : everyN) == 0 && sinceLastFullScreen >= minGap;

  /// An app open ad may show when the last one (and any full-screen ad)
  /// was at least [interval] ago.
  static bool appOpenDue({
    required DateTime now,
    required DateTime lastAppOpen,
    required DateTime lastFullScreen,
    required Duration interval,
  }) =>
      now.difference(lastAppOpen) >= interval &&
      now.difference(lastFullScreen) >= interval;

  /// Unit ID to use: Google's test unit in test builds / `test_mode`,
  /// else the console's ID, else (debug only) the test unit.
  static String unit({
    required bool testBuild,
    required bool testMode,
    required bool debug,
    required String consoleId,
    required String testId,
  }) {
    if (testBuild || testMode) return testId;
    if (consoleId.isNotEmpty) return consoleId;
    return debug ? testId : '';
  }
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
    RcKeys.unitRewarded: (
      'ca-app-pub-3940256099942544/5224354917',
      'ca-app-pub-3940256099942544/1712485313',
    ),
  };

  /// Google's test unit for [format] on Android (tests read it).
  static String testUnitAndroid(AdFormat format) =>
      _testUnits[format.unitKey]!.$1;

  /// True once the Mobile Ads SDK is initialised and consent allows ads.
  final ready = false.obs;

  /// How many full-screen ads were shown (read by the integration tests).
  @visibleForTesting
  int interstitialsShown = 0;
  @visibleForTesting
  int appOpensShown = 0;
  @visibleForTesting
  int rewardsEarned = 0;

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

  RewardedAd? _rewarded;
  bool _loadingRewarded = false;

  AppOpenAd? _appOpen;
  DateTime? _appOpenLoadedAt;
  bool _loadingAppOpen = false;

  bool _fullScreenShowing = false;
  DateTime _lastFullScreen = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastAppOpen = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _suppressAppOpenUntil;
  StreamSubscription<AppState>? _appState;
  Worker? _configWorker;

  /// Rebuilds ad widgets when Remote Config or consent changes.
  int get revision => _rc.revision.value + (ready.value ? 1 : 0);

  bool get _platformSupported =>
      debugPlatformSupported ??
      (!kIsWeb && (Platform.isAndroid || Platform.isIOS));

  /// Tests: pretend to run on a phone (pacing and switches only).
  @visibleForTesting
  bool? debugPlatformSupported;

  /// Tests: never call the Mobile Ads SDK (no ad is loaded or shown).
  @visibleForTesting
  bool debugNoSdk = false;

  /// Eligible interstitial moments counted so far (screen closes and
  /// configured actions).
  @visibleForTesting
  int get eligibleMoments => _screenExits;

  /// Master switches from Firebase (`all` and `allads`).
  bool get adsEnabled => _rc.adsMasterOn;

  String unitFor(AdFormat format) {
    if (!_platformSupported) return '';
    final t = _testUnits[format.unitKey]!;
    // ADS_TEST builds and `test_mode` = 1 always use test units, so testing
    // never clicks the developer's real ads (an AdMob policy violation).
    return AdPacing.unit(
      testBuild: testAds,
      testMode: _rc.testMode,
      debug: kDebugMode,
      consoleId: _rc.getString(format.unitKey),
      testId: Platform.isAndroid ? t.$1 : t.$2,
    );
  }

  /// Whether the placement [key] (e.g. qibla_banner) may show right now:
  /// all, allads, its format switch, its own key, a unit ID, and consent /
  /// SDK ready.
  bool isOn(String key, AdFormat format) =>
      ready.value &&
      _rc.placementOn(key, format.switchKey) &&
      unitFor(format).isNotEmpty;

  /// The "Exit app?" dialog on Home (`exit_inter`, with all / allads).
  bool get exitDialogOn =>
      _platformSupported && adsEnabled && _rc.switchOn(RcKeys.exitInter);

  /// Seconds between banner reloads (0 = never reloaded by the app).
  int get bannerRefreshSeconds => _rc.bannerRefreshSeconds;

  /// Any interstitial placement switched on (worth preloading one).
  bool get _anyInterOn {
    if (!ready.value || !adsEnabled || unitFor(AdFormat.inter).isEmpty) {
      return false;
    }
    if (!_rc.switchOn(RcKeys.interstitial)) return false;
    if (_rc.switchOn(RcKeys.onboardingInter)) return true;
    return AdScreens.names.any((n) => _rc.switchOn('${n}_inter'));
  }

  bool get _anyAppOpenOn =>
      isOn(RcKeys.splashAppOpen, AdFormat.appOpen) ||
      isOn(RcKeys.resumeAppOpen, AdFormat.appOpen);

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
    await _applyContentRating();
    ready.value = true;
    _preloadFullScreen();
    AppStateEventNotifier.startListening();
    _appState ??= AppStateEventNotifier.appStateStream.listen((s) {
      if (s == AppState.background) {
        _backgroundAt = DateTime.now();
      } else if (s == AppState.foreground) {
        _showAppOpenIfAvailable();
      }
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
    if (!rewardedOn) {
      _rewarded?.dispose();
      _rewarded = null;
    }
    _preloadFullScreen();
  }

  void _preloadFullScreen() {
    _loadInterstitial();
    _loadAppOpen();
    _loadRewarded();
  }

  // ---------------------------------------------------------------- Interstitial

  void _loadInterstitial() {
    if (debugNoSdk) return;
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

  /// v1.7.0: screens where no ad ever shows, whatever Remote Config says
  /// (reading the Quran or a dua / ziyarat). This takes priority over
  /// every `<screen>_banner` / `<screen>_inter` switch while the user is
  /// on the screen; leaving it is not reading any more.
  static const readingScreens = {'surah_reader', 'dua_reader'};

  /// v1.7.0: true while an Ask Noor al-Guide conversation is open on
  /// screen (set by the AI chat page).
  static final aiChatActive = false.obs;

  /// Whether [screen] (a name from [AdScreens]) may show an ad right now:
  /// never on a reading screen, in an active AI chat, or on a screen /
  /// route listed in `ads_excluded_routes`.
  bool screenAllowsAds(String? screen, {String? route}) {
    if (screen != null && readingScreens.contains(screen)) return false;
    if (screen == 'ai_chat' && aiChatActive.value) return false;
    final ex = _rc.excludedRoutes;
    if (ex.isEmpty) return true;
    if (screen != null && ex.contains(screen)) return false;
    final path = route?.split('?').first;
    return path == null || !ex.contains(path);
  }

  /// The screen on top right now (null on Home, splash, sheets).
  String? get _topScreen => AdScreens.forRoute(AdsRouteObserver.current.value);

  /// Pure pacing state shared by screen exits and user actions.
  DateTime get lastFullScreen => _lastFullScreen;

  /// The user left [screen] (a name from [AdScreens]): shows an
  /// interstitial when `<screen>_inter` is on, on every
  /// `interstitial_interval`th eligible exit and never sooner than
  /// `interstitial_min_seconds` after the last full-screen ad.
  void onScreenClosed(String screen) {
    final skipUntil = _skipClose.remove(screen);
    if (skipUntil != null && DateTime.now().isBefore(skipUntil)) return;
    final key = '${screen}_inter';
    if (!isOn(key, AdFormat.inter)) return;
    if (!screenAllowsAds(null, route: AdsRouteObserver.current.value)) return;
    if (readingScreens.contains(_topScreen)) return;
    _countAndMaybeShow();
  }

  /// One eligible moment (a screen close or a configured action): counts
  /// it and shows the loaded interstitial when it is due.
  bool _countAndMaybeShow() {
    _screenExits++;
    if (_interstitial == null) {
      _loadInterstitial();
      return false;
    }
    if (_fullScreenShowing) return false;
    if (!AdPacing.interDue(
      exits: _screenExits,
      everyN: _rc.interstitialInterval,
      sinceLastFullScreen: DateTime.now().difference(_lastFullScreen),
      minGap: _rc.interstitialMinGap,
    )) {
      return false;
    }
    unawaited(_showInterstitial());
    return true;
  }

  /// The last action and when, so one tap is counted once even when the
  /// widget calls back twice (double tap, rebuild).
  String? _lastActionKey;
  final Map<String, DateTime> _skipClose = {};
  DateTime _lastActionAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// v1.7.0: a user action finished (bookmark, favourite, Quran search,
  /// prayer time → alarm, add / save alarm, create / save tasbeeh).
  ///
  /// [placement] is the action's `<screen>_inter` switch. The action has
  /// already been carried out by the caller (the save never waits for an
  /// ad); this only shows an interstitial afterwards when the switch is
  /// on and pacing (`interstitial_interval`, `interstitial_min_seconds`)
  /// allows. On a reading screen or in an active AI chat the action
  /// counts but never shows an ad there. Returns true when an ad shows.
  bool onAction(String placement, {String? closing}) {
    if (!_platformSupported) return false;
    // The action also closes [closing]: that close is this same moment,
    // so it is not counted a second time.
    if (closing != null) {
      _skipClose[closing] = DateTime.now().add(const Duration(seconds: 2));
    }
    final now = DateTime.now();
    if (placement == _lastActionKey &&
        now.difference(_lastActionAt) < const Duration(milliseconds: 800)) {
      return false;
    }
    _lastActionKey = placement;
    _lastActionAt = now;
    if (!isOn(placement, AdFormat.inter)) return false;
    final route = AdsRouteObserver.current.value;
    if (!screenAllowsAds(AdScreens.forRoute(route), route: route)) {
      // Counted, shown later at a moment that is not reading.
      _screenExits++;
      return false;
    }
    return _countAndMaybeShow();
  }

  /// The introduction is finishing: shows the `onboarding_inter` ad once
  /// (waits up to a few seconds for it to load) and completes when it is
  /// closed or when there is none, so the app then moves on to Home.
  Future<void> showOnboardingInterstitial() async {
    if (!_platformSupported || !adsEnabled) return;
    if (!_rc.placementOn(RcKeys.onboardingInter, RcKeys.interstitial)) return;
    await _waitUntil(
      () => !ready.value || _interstitial != null || !_anyInterOn,
      const Duration(seconds: 4),
    );
    if (!isOn(RcKeys.onboardingInter, AdFormat.inter)) return;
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
    if (debugNoSdk) return;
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

  /// The splash is ending: shows the `splash_app_open` (alias
  /// `splash_inter`) ad — the App Open format, since AdMob does not allow
  /// an interstitial on app load — (waits up to
  /// `app_open_splash_wait` seconds for consent, the SDK and the ad) and
  /// completes when it is closed or when there is none.
  Future<void> showSplashAppOpen() async {
    if (!_platformSupported || !adsEnabled) return;
    if (!_rc.placementOn(RcKeys.splashAppOpen, RcKeys.appOpen)) return;
    final wait = Duration(
      seconds: _rc.getInt(RcKeys.splashAdWaitSeconds).clamp(1, 10),
    );
    await _waitUntil(
      () => _appOpen != null || (ready.value && !_anyAppOpenOn),
      wait,
    );
    if (!isOn(RcKeys.splashAppOpen, AdFormat.appOpen)) return;
    await _showAppOpen();
  }

  void _showAppOpenIfAvailable() {
    if (!isOn(RcKeys.resumeAppOpen, AdFormat.appOpen) || _fullScreenShowing) {
      return;
    }
    final until = _suppressAppOpenUntil;
    if (until != null && DateTime.now().isBefore(until)) {
      _suppressAppOpenUntil = null;
      return;
    }
    // Not while a dialog / sheet is up, and not within app_open_interval
    // seconds of the last app open (or other full-screen) ad.
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) return;
    if (!resumeAllowed(DateTime.now())) return;
    if (!AdPacing.appOpenDue(
      now: DateTime.now(),
      lastAppOpen: _lastAppOpen,
      lastFullScreen: _lastFullScreen,
      interval: _rc.appOpenInterval,
    )) {
      return;
    }
    unawaited(_showAppOpen());
  }

  /// `ads_max_content_rating` (G, PG, T, MA) for every ad request.
  Future<void> _applyContentRating() async {
    final r = _rc.getString(RcKeys.adsMaxContentRating).toUpperCase();
    final rating = {
      'G': MaxAdContentRating.g,
      'PG': MaxAdContentRating.pg,
      'T': MaxAdContentRating.t,
      'MA': MaxAdContentRating.ma,
    }[r];
    if (rating == null) return;
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: rating),
      );
    } catch (_) {}
  }

  /// When the app last went to the background (resume app open ads need
  /// `app_open_min_background_seconds` away from the app).
  DateTime? _backgroundAt;

  /// True during the first session after install, set by main() from the
  /// introduction state (`app_open_skip_first_launch`).
  bool firstLaunch = false;

  @visibleForTesting
  void debugSetBackgroundAt(DateTime? t) => _backgroundAt = t;

  /// Whether a resume app open ad may show now (besides its switch).
  @visibleForTesting
  bool resumeAllowed(DateTime now) {
    if (firstLaunch && _rc.getBool(RcKeys.appOpenSkipFirstLaunch)) {
      return false;
    }
    final away = _backgroundAt;
    final minAway = Duration(
      seconds: _rc.getInt(RcKeys.appOpenMinBackgroundSeconds).clamp(0, 86400),
    );
    if (away != null && now.difference(away) < minAway) return false;
    // Never over a reading screen or an active AI chat.
    final route = AdsRouteObserver.current.value;
    return screenAllowsAds(AdScreens.forRoute(route), route: route);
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
        _lastAppOpen = _lastFullScreen;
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

  // ---------------------------------------------------------------- Rewarded

  /// The "Support us by watching an ad" button (`rewarded_support`).
  bool get rewardedOn => isOn(RcKeys.rewardedSupport, AdFormat.rewarded);

  void _loadRewarded() {
    if (debugNoSdk) return;
    if (!rewardedOn || _rewarded != null || _loadingRewarded) return;
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: unitFor(AdFormat.rewarded),
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewarded = ad;
        },
        onAdFailedToLoad: (e) {
          _loadingRewarded = false;
          debugPrint('Rewarded failed: $e');
        },
      ),
    );
  }

  /// Only when the user taps the support button: shows the rewarded ad
  /// (waits a few seconds for it to load). True when the user watched it
  /// to the end.
  Future<bool> showRewardedSupport() async {
    if (!rewardedOn || _fullScreenShowing) return false;
    _loadRewarded();
    await _waitUntil(
      () => _rewarded != null || !rewardedOn,
      const Duration(seconds: 8),
    );
    final ad = _rewarded;
    if (ad == null) return false;
    _rewarded = null;
    var earned = false;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => _fullScreenShowing = true,
      onAdDismissedFullScreenContent: (a) {
        _fullScreenShowing = false;
        _lastFullScreen = DateTime.now();
        a.dispose();
        _loadRewarded();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        _fullScreenShowing = false;
        a.dispose();
        _loadRewarded();
        if (!closed.isCompleted) closed.complete();
      },
    );
    await ad.show(
      onUserEarnedReward: (_, _) {
        earned = true;
        rewardsEarned++;
      },
    );
    await closed.future;
    return earned;
  }

  @override
  void onClose() {
    _appState?.cancel();
    _configWorker?.dispose();
    _interstitial?.dispose();
    _appOpen?.dispose();
    _rewarded?.dispose();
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
    if (r is! PageRoute) return;
    final name = r.settings.name;
    // The navigator reports routes while the widget tree is building: the
    // first route and state restoration on launch or hot restart, while
    // the scheduler is still idle. Setting the Rx there marks the banner
    // host's Obx dirty mid-build ("setState() or markNeedsBuild() called
    // during build"). So never set it synchronously: in an idle phase the
    // microtask runs right after the current (synchronous) build; during
    // a frame it waits for the end of that frame.
    final binding = SchedulerBinding.instance;
    switch (binding.schedulerPhase) {
      case SchedulerPhase.idle:
        scheduleMicrotask(() => current.value = name);
      case SchedulerPhase.postFrameCallbacks:
        current.value = name;
      default:
        binding.addPostFrameCallback((_) => current.value = name);
        binding.ensureVisualUpdate();
    }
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
    // The introduction has its own onboarding_inter moment.
    if (screen == null || screen == 'onboarding') return;
    // After the pop animation, so the ad never covers the page.
    Future<void>.delayed(
      const Duration(milliseconds: 450),
      () => adsService()?.onScreenClosed(screen),
    );
  }
}
