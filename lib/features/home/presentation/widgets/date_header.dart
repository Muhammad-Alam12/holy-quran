import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/utils/hijri_utils.dart';
import '../../../../core/widgets/premium.dart';
import '../controllers/home_controller.dart';

/// Dashboard hero: salam, greeting, Hijri and Gregorian dates.
class DateHeader extends GetView<HomeController> {
  const DateHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HeroPanel(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 20),
      child: Obx(() {
        final d = controller.today.value;
        final h = controller.hijri.value;
        final urdu = controller.settings.isUrdu;
        final adj = controller.settings.hijriAdjustment.value;
        return Stack(
          children: [
            PositionedDirectional(
              end: 4,
              top: 34,
              child: Icon(
                Icons.nightlight_round,
                size: 76,
                color: AppColors.gold.withValues(alpha: 0.18),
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
                            style: TextStyle(
                              fontFamily: AppFonts.arabic,
                              fontSize: 22,
                              color: AppColors.gold,
                            ),
                          ),
                          Text(
                            controller.greeting.tr,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Adjust Hijri date'.tr,
                      onPressed: () => showHijriAdjustSheet(context),
                      icon: const Icon(Icons.tune_rounded, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  HijriUtils.formatArabic(h),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppFonts.arabic,
                    fontSize: 27,
                    color: Colors.white,
                    height: 1.35,
                  ),
                ),
                Text(
                  HijriUtils.formatLocal(h, urdu: urdu),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      HijriUtils.formatGregorian(d, urdu: urdu),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    if (adj != 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${'Hijri'.tr} ${adj > 0 ? '+' : ''}$adj',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

/// Bottom sheet to shift the calculated Hijri date for local moon sighting.
void showHijriAdjustSheet(BuildContext context) {
  final s = Get.find<SettingsService>();
  Get.bottomSheet(
    SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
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
              Text('hijri_adjust_help'.tr),
              const SizedBox(height: 16),
              Center(
                child: SegmentedButton<int>(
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
    ),
    backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
    isScrollControlled: true,
  );
}
