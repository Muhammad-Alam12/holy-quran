import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads_service.dart';
import '../theme/app_colors.dart';

/// Anchored adaptive banner for the bottom of a list screen. Takes no space
/// at all while the slot is switched off (Firebase), has no unit ID, or
/// no ad has loaded.
class AdBanner extends StatelessWidget {
  const AdBanner(this.slot, {super.key});
  final AdSlot slot;

  @override
  Widget build(BuildContext context) {
    final ads = adsService();
    if (ads == null) return const SizedBox.shrink();
    return Obx(() {
      ads.revision; // rebuild on any Remote Config / consent change
      if (!ads.isOn(slot)) return const SizedBox.shrink();
      return _BannerLoader(
        key: ValueKey('${slot.name}-${ads.unitFor(slot)}'),
        unitId: ads.unitFor(slot),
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

/// Inline native ad card (Google's small template), labelled "Sponsored"
/// so it can never be mistaken for app content.
class AdNativeCard extends StatelessWidget {
  const AdNativeCard(this.slot, {super.key, this.margin});
  final AdSlot slot;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final ads = adsService();
    if (ads == null) return const SizedBox.shrink();
    return Obx(() {
      ads.revision;
      if (!ads.isOn(slot)) return const SizedBox.shrink();
      return _NativeLoader(
        key: ValueKey('${slot.name}-${ads.unitFor(slot)}'),
        unitId: ads.unitFor(slot),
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
