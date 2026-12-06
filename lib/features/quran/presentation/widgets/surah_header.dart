import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/premium.dart';
import '../../domain/entities/surah_info.dart';
import '../../../../core/theme/app_colors.dart';

/// Surah details panel at the top of the reader. The Bismillah below the
/// panel is drawn on a plain background (no pattern behind Quranic text).
class SurahHeader extends StatelessWidget {
  const SurahHeader({
    super.key,
    required this.info,
    required this.bismillah,
    required this.arabicFontSize,
  });

  final SurahInfo info;
  final String bismillah;
  final double arabicFontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          // v1.3.0: full-width hero with arch motif and gold ornaments.
          SizedBox(
            width: double.infinity,
            child: HeroPanel(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                children: [
                  Text(
                    info.nameArabic,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: 38,
                      color: AppColors.goldLight,
                      height: 1.45,
                    ),
                  ),
                  Text(
                    info.displayName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (info.displayMeaning != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        info.displayMeaning!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  OrnamentRule(
                    width: 160,
                    color: AppColors.goldLight.withValues(alpha: 0.85),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  Text(
                    'Surah @n  •  @type  •  @count ayahs'.trParams({
                      'n': '${info.id}',
                      'type': info.revelationLabel,
                      'count': '${info.totalVerses}',
                    }),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (info.showsBismillahHeader && bismillah.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                bismillah,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: AppFonts.quranStyle(
                  size: arabicFontSize,
                  height: 2,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
