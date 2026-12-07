import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/quran_languages.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/speak_sheet.dart';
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
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${surah.transliteration} ${ayah.key}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Listen',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.volume_up_rounded,
                              color: AppColors.accent,
                            ),
                            onPressed: () => showSpeakSheet(
                              title: 'Ayah ${ayah.key}',
                              arabicForWords: ayah.arabic,
                              items: [
                                SpeakItem(
                                  'Listen to the Arabic',
                                  ayah.arabic,
                                  language: 'ar-SA',
                                ),
                                if (ayah.translation != null)
                                  SpeakItem(
                                    'Listen to the translation',
                                    ayah.translation!,
                                    icon: Icons.translate_rounded,
                                  ),
                              ],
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
                          fontSize: 24,
                          height: 2.1,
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
                          style: TextStyle(
                            fontFamily: lang.isRtl ? AppFonts.urdu : null,
                            height: lang.isRtl ? 1.9 : 1.5,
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
