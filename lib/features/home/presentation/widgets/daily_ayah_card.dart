import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/quran_languages.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/premium.dart';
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
      return PremiumCard(
        padding: EdgeInsets.zero,
        child: InkWell(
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
                          Flexible(
                            child: Text(
                              'Ayah of the day'.tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // A long surah name (changes daily) shrinks with
                          // an ellipsis instead of overflowing the row.
                          Expanded(
                            child: Text(
                              '${surah.displayName} ${ayah.key}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const OrnamentRule(
                        padding: EdgeInsets.symmetric(vertical: 10),
                      ),
                      Text(
                        ayah.arabic,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        style: AppFonts.quranStyle(
                          size: 23,
                          height: 2.1,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (ayah.translation != null) ...[
                        const SizedBox(height: 10),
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
                              : AppFonts.englishReadingStyle(
                                  size: 14,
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
