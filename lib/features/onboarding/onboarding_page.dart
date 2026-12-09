import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/i18n/l10n.dart';
import '../../core/services/ads_service.dart';
import '../../core/services/onboarding_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/ui_kit.dart';
import 'onboarding_art.dart';

/// One page of the introduction (English keys; Urdu in urdu_v131.dart).
class OnboardingSlide {
  const OnboardingSlide(this.art, this.title, this.body);
  final OnboardingArt art;
  final String title;
  final String body;
}

/// v1.3.1: the introduction shown once on a new install (never after an
/// upgrade). Seven pages, Skip / Next / Get Started, page indicators,
/// English and Urdu (right-to-left). It asks for no permission: alerts,
/// location and alarms are switched on later from Home or Settings.
/// Settings > Introduction opens it again with `{'replay': true}`.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  static const slides = [
    OnboardingSlide(
      OnboardingArt.welcome,
      'Welcome to @app',
      '@app means love, loyalty and devotion to the Ahl al-Bayt (peace be upon them). A free companion for Shia Muslims that works fully offline.',
    ),
    OnboardingSlide(
      OnboardingArt.quran,
      'The Holy Quran',
      'Read the Quran in clear Arabic script with English and Urdu translations, bookmarks, search and para (juz) navigation, and continue where you left off.',
    ),
    OnboardingSlide(
      OnboardingArt.duas,
      'Shia duas & ziyarat',
      'Duas and ziyarat from Mafatih al-Jinan and Sahifa Sajjadiya with their translations, your favourites, and duas arranged by each Masoom (a.s.).',
    ),
    OnboardingSlide(
      OnboardingArt.amal,
      "A'mal & Islamic calendar",
      "The a'mal of every month and the Shia calendar of births, martyrdoms and holy nights, with today's Hijri date.",
    ),
    OnboardingSlide(
      OnboardingArt.prayer,
      'Prayer times & Adhan',
      'Prayer times for your city (Jafari method by default) with an optional adhan or a gentle alert at each prayer.',
    ),
    OnboardingSlide(
      OnboardingArt.qibla,
      'Qibla & Tasbeeh',
      "Find the Qibla with your phone's compass, and keep count of your dhikr with the tasbeeh counter, including the Tasbih of Sayyida Fatima (s.a.).",
    ),
    OnboardingSlide(
      OnboardingArt.alerts,
      'Notifications & alarms',
      'Choose prayer alerts, reminders of occasions and your own alarms in Settings whenever you like. Nothing is asked now: the app asks for a permission only when you turn on a feature that needs it.',
    ),
  ];

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pages = PageController();
  int _index = 0;

  bool get _replay {
    final a = Get.arguments;
    return a is Map && a['replay'] == true;
  }

  bool get _last => _index == OnboardingPage.slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (Get.isRegistered<OnboardingService>()) {
      await Get.find<OnboardingService>().markCompleted();
    }
    if (_replay) {
      Get.back();
    } else {
      // v1.6: `onboarding_inter`, once, as the introduction finishes.
      await adsService()?.showOnboardingInterstitial();
      Get.offAllNamed(AppRoutes.home);
    }
  }

  void _goTo(int i) => _pages.animateToPage(
    i,
    duration: const Duration(milliseconds: 320),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final settings = Get.find<SettingsService>();
    final total = OnboardingPage.slides.length;
    return PopScope(
      // Back goes to the previous page; on the first page it leaves.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index > 0) _goTo(_index - 1);
      },
      child: Scaffold(
        key: const Key('onboarding'),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
                child: Row(
                  children: [
                    Obx(
                      () => LanguageToggle(
                        urdu: settings.isUrdu,
                        onChanged: settings.setLanguage,
                      ),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _last ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: TextButton(
                        key: const Key('onboarding-skip'),
                        onPressed: _last ? null : _finish,
                        child: Text('Skip'.tr),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  key: const Key('onboarding-pages'),
                  controller: _pages,
                  itemCount: total,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) =>
                      _SlideView(OnboardingPage.slides[i], dark: dark),
                ),
              ),
              _Dots(
                count: total,
                index: _index,
                onTap: _goTo,
                label: 'Page @n of @total'.trParams({
                  'n': '${_index + 1}',
                  'total': '$total',
                }),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: Key(_last ? 'onboarding-start' : 'onboarding-next'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _last ? _finish : () => _goTo(_index + 1),
                    child: Text(_last ? 'Get Started'.tr : 'Next'.tr),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView(this.slide, {required this.dark});
  final OnboardingSlide slide;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = {'app': L10n.appName};
    return LayoutBuilder(
      builder: (context, box) {
        final art = (box.maxHeight * 0.46).clamp(120.0, 280.0).toDouble();
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: art,
                  child: CustomPaint(
                    painter: OnboardingArtPainter(slide.art, dark: dark),
                    child: slide.art == OnboardingArt.welcome
                        ? Center(child: TawallaMark(size: art * 0.62))
                        : null,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  slide.title.trParams(app),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: dark ? AppColors.goldLight : AppColors.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Text(
                    slide.body.trParams(app),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({
    required this.count,
    required this.index,
    required this.onTap,
    required this.label,
  });
  final int count;
  final int index;
  final ValueChanged<int> onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: label,
      container: true,
      child: Row(
        key: const Key('onboarding-dots'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: AnimatedContainer(
                  key: Key('onboarding-dot-$i${i == index ? '-active' : ''}'),
                  duration: const Duration(milliseconds: 220),
                  width: i == index ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: i == index
                        ? theme.colorScheme.primary
                        : AppColors.accent.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
