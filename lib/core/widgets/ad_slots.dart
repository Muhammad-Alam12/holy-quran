import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads_service.dart';
import '../services/remote_config_service.dart';
import '../theme/app_colors.dart';

/// Anchored adaptive banner for the bottom of a screen, switched by its
/// placement key (home_banner, qibla_banner, ...). Takes no space at all
/// while switched off (Firebase), with no unit ID, or before an ad loads.
class AdBanner extends StatelessWidget {
  const AdBanner(this.placement, {super.key});
  final String placement;

  @override
  Widget build(BuildContext context) {
    final ads = adsService();
    if (ads == null) return const SizedBox.shrink();
    return Obx(() {
      ads.revision; // rebuild on any Remote Config / consent change
      if (!ads.isOn(placement, AdFormat.banner)) {
        return const SizedBox.shrink();
      }
      final refresh = ads.bannerRefreshSeconds;
      return _BannerLoader(
        key: ValueKey('$placement-${ads.unitFor(AdFormat.banner)}-$refresh'),
        unitId: ads.unitFor(AdFormat.banner),
        refreshSeconds: refresh,
      );
    });
  }
}

class _BannerLoader extends StatefulWidget {
  const _BannerLoader({
    super.key,
    required this.unitId,
    this.refreshSeconds = 0,
  });
  final String unitId;

  /// `banner_refresh`: reload every this many seconds (0 = never).
  final int refreshSeconds;

  @override
  State<_BannerLoader> createState() => _BannerLoaderState();
}

/// v1.7.0: at most one banner in the whole app at any moment. Every
/// mounted banner registers here; only the newest one loads, refreshes and
/// shows. When it goes away (its screen closed) the one below takes over.
@visibleForTesting
class BannerRegistry {
  BannerRegistry._();

  static final List<Object> _stack = [];

  /// Bumped on every change so the banners re-check who is on top.
  static final ValueNotifier<int> version = ValueNotifier(0);

  static void add(Object o) {
    _stack.remove(o);
    _stack.add(o);
    version.value++;
  }

  static void remove(Object o) {
    if (_stack.remove(o)) version.value++;
  }

  static bool isTop(Object o) => _stack.isNotEmpty && identical(_stack.last, o);

  /// How many banners are mounted (tests).
  static int get mounted => _stack.length;
}

class _BannerLoaderState extends State<_BannerLoader> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _started = false;
  Timer? _refresh;
  int _width = 0;
  bool _top = false;

  @override
  void initState() {
    super.initState();
    BannerRegistry.add(this);
    BannerRegistry.version.addListener(_onRegistry);
  }

  /// Another banner appeared or went away: start or pause this one.
  void _onRegistry() {
    if (!mounted || !_started) return;
    final top = BannerRegistry.isTop(this);
    if (top == _top) return;
    _top = top;
    if (top) {
      _startLoading();
    } else {
      // Not on top: no reload timer, no request, nothing drawn, and its
      // ad is released (a fresh one loads if it is on top again).
      _refresh?.cancel();
      _refresh = null;
      _ad?.dispose();
      _ad = null;
      _loaded = false;
    }
    setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _width = MediaQuery.sizeOf(context).width.truncate();
    _top = BannerRegistry.isTop(this);
    if (_top) _startLoading();
  }

  void _startLoading() {
    if (_ad == null) _load();
    _refresh?.cancel();
    final every = widget.refreshSeconds;
    if (every > 0) {
      _refresh = Timer.periodic(Duration(seconds: every), (_) {
        if (BannerRegistry.isTop(this)) _load();
      });
    }
  }

  /// Loads a banner; a reload keeps the shown one until the new one is in.
  Future<void> _load() async {
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(_width);
    if (!mounted || size == null || !BannerRegistry.isTop(this)) return;
    late final BannerAd ad;
    ad = BannerAd(
      adUnitId: widget.unitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          final old = _ad;
          setState(() {
            _ad = ad;
            _loaded = true;
          });
          if (old != null && !identical(old, ad)) old.dispose();
        },
        onAdFailedToLoad: (a, _) => a.dispose(),
      ),
    );
    await ad.load();
  }

  @override
  void dispose() {
    BannerRegistry.version.removeListener(_onRegistry);
    BannerRegistry.remove(this);
    _refresh?.cancel();
    _refresh = null;
    _ad?.dispose();
    _ad = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null || !_top) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.8)),
        ),
      ),
      // A small gap keeps the ad clear of the navigation buttons below
      // (AdMob: no ads where they invite accidental taps).
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Center(
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(key: ObjectKey(ad), ad: ad),
          ),
        ),
      ),
    );
  }
}

/// Wraps the whole app (GetMaterialApp.builder): the bottom banner of the
/// screen on top, switched by `<screen>_banner` (see AdScreens). Home has
/// its own banners above its navigation bar; splash, legal pages, sheets
/// and dialogs never get one. With no ads service (tests) it is the app
/// unchanged.
class ScreenBannerHost extends StatelessWidget {
  const ScreenBannerHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ads = adsService();
    if (ads == null) return child;
    return Obx(() {
      ads.revision;
      final route = AdsRouteObserver.current.value;
      final screen = AdScreens.forRoute(route);
      final key = screen == null ? null : '${screen}_banner';
      // v1.7.0: reading screens, an active AI chat and
      // `ads_excluded_routes` win over `<screen>_banner`.
      AdsService.aiChatActive.value;
      final on =
          key != null &&
          ads.screenAllowsAds(screen, route: route) &&
          ads.isOn(key, AdFormat.banner);
      if (!on) return child;
      final mq = MediaQuery.of(context);
      return Column(
        children: [
          Expanded(
            // The page above no longer reaches the bottom edge, so it must
            // not pad for the system navigation bar; the banner does.
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: MediaQuery(
                data: mq.copyWith(
                  viewPadding: mq.viewPadding.copyWith(bottom: 0),
                ),
                child: child,
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: EdgeInsets.only(bottom: mq.viewPadding.bottom),
              child: AdBanner(key, key: ValueKey(key)),
            ),
          ),
        ],
      );
    });
  }
}

/// Inline native ad card (Google's small template), labelled "Sponsored"
/// so it can never be mistaken for app content.
class AdNativeCard extends StatelessWidget {
  const AdNativeCard(this.placement, {super.key, this.margin});
  final String placement;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final ads = adsService();
    if (ads == null) return const SizedBox.shrink();
    return Obx(() {
      ads.revision;
      if (!ads.isOn(placement, AdFormat.native)) {
        return const SizedBox.shrink();
      }
      return _NativeLoader(
        key: ValueKey('$placement-${ads.unitFor(AdFormat.native)}'),
        unitId: ads.unitFor(AdFormat.native),
        margin: margin ?? const EdgeInsets.only(top: 16),
      );
    });
  }
}

class _NativeLoader extends StatefulWidget {
  const _NativeLoader({super.key, required this.unitId, required this.margin});
  final String unitId;
  final EdgeInsetsGeometry margin;

  @override
  State<_NativeLoader> createState() => _NativeLoaderState();
}

class _NativeLoaderState extends State<_NativeLoader> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    _ad = NativeAd(
      adUnitId: widget.unitId,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: dark ? AppColors.darkCard : AppColors.card,
        cornerRadius: 18,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: Colors.white,
          backgroundColor: dark ? AppColors.darkPrimary : AppColors.primary,
          style: NativeTemplateFontStyle.bold,
          size: 14,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: dark ? AppColors.lightText : AppColors.text,
          style: NativeTemplateFontStyle.bold,
          size: 15,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: dark ? AppColors.darkMutedText : AppColors.mutedText,
          size: 13,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: dark ? AppColors.darkMutedText : AppColors.mutedText,
          size: 12,
        ),
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: widget.margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
            child: Text(
              'Sponsored'.tr,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 0.4,
              ),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(18),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 112,
                child: AdWidget(ad: ad),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Ad privacy options" (Google UMP): shown in Settings only where the
/// user must be able to change their ad consent (EEA, UK, Switzerland).
class AdPrivacyTile extends StatelessWidget {
  const AdPrivacyTile({super.key});

  @override
  Widget build(BuildContext context) {
    final ads = adsService();
    if (ads == null) return const SizedBox.shrink();
    return FutureBuilder<bool>(
      future: ads.privacyOptionsRequired(),
      builder: (context, snap) {
        if (snap.data != true) return const SizedBox.shrink();
        return ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: Text('Ad privacy options'.tr),
          subtitle: Text('Change your consent for personalised ads'.tr),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: ads.showPrivacyOptions,
        );
      },
    );
  }
}

/// v1.6: back on Home asks "Exit app?" (`exit_inter`), with a native ad
/// when `native` is on (AdMob does not allow an interstitial on app exit).
/// With `exit_inter` = 0 (or no ads) back leaves the app as before.
class ExitPrompt {
  ExitPrompt._();

  static bool get enabled => adsService()?.exitDialogOn ?? false;

  /// Shows the dialog; leaves the app when the user confirms.
  static Future<void> show() async {
    final exit = await Get.dialog<bool>(const ExitAppDialog());
    if (exit == true) await SystemNavigator.pop();
  }
}

class ExitAppDialog extends StatelessWidget {
  const ExitAppDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('exit-dialog'),
      title: Text('Exit app?'.tr),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Do you want to close the app?'.tr),
            const AdNativeCard(RcKeys.exitInter),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: Text('Stay'.tr),
        ),
        FilledButton(
          key: const Key('exit-confirm'),
          onPressed: () => Get.back(result: true),
          child: Text('Exit'.tr),
        ),
      ],
    );
  }
}

/// v1.6: "Support us by watching an ad" (`rewarded_support`): a rewarded ad
/// only when the user taps it; thanks them afterwards. Hidden when
/// rewarded / all / allads is 0.
class RewardedSupportButton extends StatelessWidget {
  const RewardedSupportButton({super.key, this.tile = false});

  /// A Settings list tile instead of a button.
  final bool tile;

  static Future<void> _watch() async {
    final ads = adsService();
    if (ads == null) return;
    final earned = await ads.showRewardedSupport();
    Get.snackbar(
      earned ? 'JazakAllah'.tr : 'Support us by watching an ad'.tr,
      earned
          ? 'Thank you for supporting the app.'.tr
          : 'No ad is available right now. Please try again later.'.tr,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ads = adsService();
    if (ads == null) return const SizedBox.shrink();
    return Obx(() {
      ads.revision;
      if (!ads.rewardedOn) return const SizedBox.shrink();
      if (tile) {
        return ListTile(
          key: const Key('rewarded-support'),
          leading: const Icon(
            Icons.ondemand_video_rounded,
            color: AppColors.accent,
          ),
          title: Text('Support us by watching an ad'.tr),
          subtitle: Text('A short video ad helps keep the app free.'.tr),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: _watch,
        );
      }
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: OutlinedButton.icon(
          key: const Key('rewarded-support'),
          icon: const Icon(Icons.ondemand_video_rounded),
          label: Text('Support us by watching an ad'.tr),
          onPressed: _watch,
        ),
      );
    });
  }
}
