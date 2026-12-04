import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../quran/presentation/controllers/quran_controller.dart';

class ContinueReadingCard extends GetView<QuranController> {
  const ContinueReadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final pos = controller.lastRead.value;
      final surah = pos == null ? null : controller.surahById(pos.surahId);
      final progress = controller.quranProgress.value;
      return Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => pos == null
              ? Get.toNamed(AppRoutes.surahList)
              : Get.toNamed(
                  AppRoutes.surahReader,
                  arguments: {'surahId': pos.surahId, 'ayahId': pos.ayahId},
                ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: theme.colorScheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pos == null
                            ? 'Start reading'.tr
                            : 'Continue reading'.tr,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        surah == null
                            ? 'Open the Holy Quran'.tr
                            : '@surah • Ayah @n'.trParams({
                                'surah': surah.displayName,
                                'n': '${pos!.ayahId}',
                              }),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (pos != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            color: AppColors.accent,
                            backgroundColor: theme.dividerColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '@p% of the Quran'.trParams({
                            'p': (progress * 100).toStringAsFixed(1),
                          }),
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
                        fontSize: 22,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
