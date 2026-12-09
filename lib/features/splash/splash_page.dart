import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/app_info.dart';
import '../../core/services/ads_service.dart';
import '../../core/services/onboarding_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/islamic_pattern.dart';

/// v1.3.1: the short branded screen after the native splash. It shows the
/// Tawalla mark with a gentle fade and scale on a faint geometric pattern,
/// then opens the introduction (first launch) or Home. Everything it needs
/// is already loaded in main(), so it never waits on data: the whole
/// screen lasts [SplashPage.total].
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  /// Animation length, and the moment the next screen opens.
  static const Duration animation = Duration(milliseconds: 520);
  static const Duration total = Duration(milliseconds: 750);

  /// Where the app goes after the splash.
  static String nextRoute() {
    final done =
        !Get.isRegistered<OnboardingService>() ||
        Get.find<OnboardingService>().completed.value;
    return done ? AppRoutes.home : AppRoutes.onboarding;
  }

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: SplashPage.animation,
  )..forward();
  late final Animation<double> _fade = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOut,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.86,
    end: 1,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashPage.total, _go);
  }

  bool _leaving = false;

  /// v1.6: the `splash_app_open` ad (when switched on and loaded in time)
  /// shows as the splash ends; the app moves on once it is closed.
  Future<void> _go() async {
    if (!mounted || _leaving) return;
    _leaving = true;
    await adsService()?.showSplashAppOpen();
    if (!mounted) return;
    Get.offAllNamed(SplashPage.nextRoute());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Same colours as the native splash (res/values*/colors.xml), so the
    // hand-over from Android to Flutter is seamless.
    final bg = dark ? AppColors.darkBackground : AppColors.background;
    final textColor = dark ? AppColors.goldLight : AppColors.secondary;
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final mark = (shortest * 0.38).clamp(110.0, 180.0);
    return Scaffold(
      key: const Key('splash'),
      backgroundColor: bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: IslamicPatternPainter(
                color: AppColors.accent.withValues(alpha: dark ? 0.07 : 0.12),
                cell: 52,
              ),
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TawallaMark(size: mark),
                    const SizedBox(height: 22),
                    Text(
                      AppInfo.name,
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: textColor,
                            letterSpacing: 3,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: 56,
                      height: 1.4,
                      decoration: const BoxDecoration(
                        gradient: AppColors.goldSheen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
