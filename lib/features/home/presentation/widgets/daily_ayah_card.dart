import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/quran_languages.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../controllers/home_controller.dart';

class DailyAyahCard extends GetView<HomeController> {
  const DailyAyahCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final ayah = controller.dailyAyah.value;
      final surah = controller.dailyAyahSurah.value;
      final lang = QuranLanguages.byCode(
        controller.settings.translationLang.value,
      );
      return Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: ayah == null
              ? null
              : () => Get.toNamed(
                  AppRoutes.surahReader,
                  arguments: {'surahId': ayah.surahId, 'ayahId': ayah.number},
                ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: ayah == null || surah == null
                ? const SizedBox(
                    height: 80,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            color: AppColors.accent,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Ayah of the day'.tr,
                            style: theme.textTheme.labelLarge,
                          ),
                          const Spacer(),
                          Text(
                            '${surah.displayName} ${ayah.key}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        ayah.arabic,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: AppFonts.quran,
                          fontSize: 22,
                          height: 2,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (ayah.translation != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          ayah.translation!,
                          textDirection: lang.isRtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          style: lang.isRtl
                              ? AppFonts.urduReadingStyle(
                                  14,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.8,
                                  ),
                                )
                              : TextStyle(
                                  height: 1.5,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      );
    });
  }
}
