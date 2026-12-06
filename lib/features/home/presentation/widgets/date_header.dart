import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/utils/hijri_utils.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../prayer/location_service.dart';
import '../../../prayer/prayer_pages.dart';
import '../controllers/home_controller.dart';

/// Home hero: salam and greeting, the Hijri date (Arabic and English),
/// the Gregorian date and, v1.3.0, the next prayer with a live countdown.
class DateHeader extends GetView<HomeController> {
  const DateHeader({super.key, this.onPrayerTap});

  /// Opens the prayer times (tab or route) from the countdown strip.
  final VoidCallback? onPrayerTap;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HeroPanel(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 10, 16),
      radius: 28,
      child: Obx(() {
        final d = controller.today.value;
        final h = controller.hijri.value;
        final adj = controller.settings.hijriAdjustment.value;
        return Stack(
          children: [
            PositionedDirectional(
              end: 10,
              top: 54,
              child: ExcludeSemantics(
                child: Icon(
                  Icons.nightlight_round,
                  size: 64,
                  color: AppColors.accent.withValues(alpha: 0.22),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'السَّلَامُ عَلَيْكُمْ',
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              fontFamily: AppFonts.arabic,
                              fontSize: 22,
                              height: 1.5,
                              color: AppColors.goldLight,
                            ),
                          ),
                          Text(
                            controller.greeting,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Adjust Hijri date'.tr,
                      onPressed: () => _showAdjustSheet(context),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                      ),
                      icon: const Icon(Icons.tune_rounded, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 64),
                  child: Text(
                    HijriUtils.formatArabic(h),
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: 27,
                      color: Colors.white,
                      height: 1.45,
                    ),
                  ),
                ),
                Text(
                  HijriUtils.formatEnglish(h),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_weekdays[d.weekday - 1].tr}${'list.comma'.tr} ${d.day} ${_months[d.month - 1].tr} ${d.year}'
                  '${adj == 0 ? '' : '   •   ${'Hijri @n days'.trParams({'n': '${adj > 0 ? '+' : ''}$adj'})}'}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
                _NextPrayerStrip(onTap: onPrayerTap),
              ],
            ),
          ],
        );
      }),
    );
  }

  void _showAdjustSheet(BuildContext context) {
    final s = Get.find<SettingsService>();
    Get.bottomSheet(
      SheetSurface(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Obx(
          () => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hijri date adjustment'.tr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'The Hijri date is calculated (Umm al-Qura). Actual dates depend on moon sighting in your region and your marja. Shift it to match your local announcement.'
                    .tr,
              ),
              const SizedBox(height: 16),
              Center(
                child: SegmentedButton<int>(
                  // Five narrow segments: no tick, so the numbers fit
                  // on a 320 dp phone.
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: -2, label: Text('-2')),
                    ButtonSegment(value: -1, label: Text('-1')),
                    ButtonSegment(value: 0, label: Text('0')),
                    ButtonSegment(value: 1, label: Text('+1')),
                    ButtonSegment(value: 2, label: Text('+2')),
                  ],
                  selected: {s.hijriAdjustment.value},
                  onSelectionChanged: (v) => s.setHijriAdjustment(v.first),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Next prayer and its live countdown inside the home hero. Hidden until a
/// location is set (the Setup card and the prayer card handle that).
class _NextPrayerStrip extends StatelessWidget {
  const _NextPrayerStrip({this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final svc = prayerService();
    final theme = Theme.of(context);
    return Obx(() {
      final next = svc.next.value;
      if (!loc.hasLocation || next == null) return const SizedBox.shrink();
      final now = svc.now.value;
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: 14, end: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OrnamentRule(
              color: AppColors.goldLight.withValues(alpha: 0.8),
              padding: const EdgeInsets.only(bottom: 12),
            ),
            Material(
              key: const Key('hero-next-prayer'),
              color: Colors.white.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: AppColors.accent.withValues(alpha: 0.35),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 14, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.20),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          prayerIcon(next.name),
                          size: 19,
                          color: AppColors.goldLight,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Next prayer'.tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                            Text(
                              '${next.name.tr}  ·  ${fmtTime(next.at)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Small phones / large text: the countdown shrinks
                      // instead of overflowing.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Directionality(
                            // Clock digits always read left to right.
                            textDirection: TextDirection.ltr,
                            child: Text(
                              fmtCountdown(next.left(now)),
                              maxLines: 1,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppColors.goldLight,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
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
    });
  }
}
