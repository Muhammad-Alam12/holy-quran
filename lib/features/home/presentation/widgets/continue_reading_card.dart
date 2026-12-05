import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/premium.dart';
import '../../../quran/presentation/controllers/quran_controller.dart';

/// "Last read" card — resumes the Quran where the user stopped.
class ContinueReadingCard extends GetView<QuranController> {
  const ContinueReadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Obx(() {
      final pos = controller.lastRead.value;
      final surah = pos == null ? null : controller.surahById(pos.surahId);
      final progress = controller.quranProgress.value;
      return PremiumCard(
        color: isDark ? null : AppColors.goldSoft,
        padding: const EdgeInsets.all(18),
        onTap: () => pos == null
            ? Get.toNamed(AppRoutes.surahList)
            : Get.toNamed(
                AppRoutes.surahReader,
                arguments: {'surahId': pos.surahId, 'ayahId': pos.ayahId},
              ),
        child: Row(
          children: [
            const IconBadge(
              Icons.menu_book_rounded,
              color: AppColors.accent,
              size: 52,
              iconSize: 26,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (pos == null ? 'Start reading' : 'Last read').tr,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    surah == null
                        ? 'Open the Holy Quran'.tr
                        : '${surah.transliteration} • ${'Ayah'.tr} ${pos!.ayahId}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (pos != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        color: AppColors.accent,
                        backgroundColor: AppColors.accent.withValues(
                          alpha: 0.18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(progress * 100).toStringAsFixed(1)}% ${'of the Quran'.tr}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (surah != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: Text(
                  surah.nameArabic,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppFonts.arabic,
                    fontSize: 24,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}
