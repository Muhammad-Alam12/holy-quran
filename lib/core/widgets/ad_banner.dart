import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads_service.dart';

/// v1.6: the app-wide shell that puts one adaptive banner under every screen
/// except the Quran screens, the splash and the introduction. Switched with
/// `banner_enabled` (1 on, 0 off) and `ads_enabled` in Remote Config.
class AdBannerShell extends StatelessWidget {
  const AdBannerShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ads = AdsService.maybe;
    if (ads == null) return child;
    return Obx(() {
      final mq = MediaQuery.of(context);
      final show =
          ads.bannerAllowed(ads.currentRoute.value) &&
          mq.viewInsets.bottom == 0; // hidden while the keyboard is up
      return Column(
        children: [
          Expanded(
            child: show
                ? MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: child,
                  )
                : child,
          ),
          if (show)
            _BannerSlot(
              unitId: ads.config.value.bannerUnitId,
              width: mq.size.width,
            ),
        ],
      );
    });
  }
}

class _BannerSlot extends StatefulWidget {
  const _BannerSlot({required this.unitId, required this.width});

  final String unitId;
  final double width;

  @override
  State<_BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<_BannerSlot> {
  BannerAd? _ad;
  AdSize? _size;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _BannerSlot old) {
    super.didUpdateWidget(old);
    if (old.unitId != widget.unitId ||
        old.width.truncate() != widget.width.truncate()) {
      _load();
    }
  }

  Future<void> _load() async {
    _ad?.dispose();
    _ad = null;
    _loaded = false;
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
      widget.width.truncate(),
    );
    if (!mounted || size == null) return;
    final ad = BannerAd(
      adUnitId: widget.unitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          if (mounted) setState(() => _ad = null);
        },
      ),
    );
    setState(() {
      _ad = ad;
      _size = size;
    });
    await ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad, size = _size;
    if (ad == null || size == null || !_loaded) return const SizedBox.shrink();
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: size.width.toDouble(),
          height: size.height.toDouble(),
          child: AdWidget(ad: ad),
        ),
      ),
    );
  }
}
