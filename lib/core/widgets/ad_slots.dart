import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads_service.dart';
import '../services/remote_config_service.dart';
import '../theme/app_colors.dart';

/// Anchored adaptive banner for the bottom of a screen, switched by its
/// placement key (banner_home, banner_qibla, ...). Takes no space at all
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
      return _BannerLoader(
        key: ValueKey('$placement-${ads.unitFor(AdFormat.banner)}'),
        unitId: ads.unitFor(AdFormat.banner),
      );
    });
  }
}

class _BannerLoader extends StatefulWidget {
  const _BannerLoader({super.key, required this.unitId});
  final String unitId;

  @override
  State<_BannerLoader> createState() => _BannerLoaderState();
}

class _BannerLoaderState extends State<_BannerLoader> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load(MediaQuery.sizeOf(context).width.truncate());
  }

  Future<void> _load(int width) async {
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null) return;
    final ad = BannerAd(
      adUnitId: widget.unitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    _ad = ad;
    await ad.load();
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
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }
}

/// Wraps the whole app (GetMaterialApp.builder): the bottom banner of the
/// screen on top, switched by `banner_<screen>` (see AdScreens). Home has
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
      final screen = AdScreens.forRoute(AdsRouteObserver.current.value);
      final key = screen == null ? null : 'banner_$screen';
      final on = key != null && ads.isOn(key, AdFormat.banner);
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
