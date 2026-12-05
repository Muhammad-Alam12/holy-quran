import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/utils/hijri_utils.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../controllers/home_controller.dart';

class DateHeader extends GetView<HomeController> {
  const DateHeader({super.key});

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
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 18),
      child: Obx(() {
        final d = controller.today.value;
        final h = controller.hijri.value;
        final adj = controller.settings.hijriAdjustment.value;
        return Stack(
          children: [
            PositionedDirectional(
              end: 4,
              top: 40,
              child: ExcludeSemantics(
                child: Icon(
                  Icons.nightlight_round,
                  size: 76,
                  color: AppColors.accent.withValues(alpha: 0.18),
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
                              color: AppColors.accent,
                            ),
                          ),
                          Text(
                            controller.greeting,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Adjust Hijri date'.tr,
                      onPressed: () => _showAdjustSheet(context),
                      icon: const Icon(Icons.tune_rounded, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  HijriUtils.formatArabic(h),
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: AppFonts.arabic,
                    fontSize: 28,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
                Text(
                  HijriUtils.formatEnglish(h),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_weekdays[d.weekday - 1].tr}${'list.comma'.tr} ${d.day} ${_months[d.month - 1].tr} ${d.year}'
                  '${adj == 0 ? '' : '   •   ${'Hijri @n days'.trParams({'n': '${adj > 0 ? '+' : ''}$adj'})}'}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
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
