import 'package:flutter/material.dart';

import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/islamic_pattern.dart';
import '../../domain/entities/surah_info.dart';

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
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Column(
        children: [
          PatternedPanel(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  Text(
                    info.nameArabic,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: 34,
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                  Text(
                    info.transliteration,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (info.translatedName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        info.translatedName!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Container(
                    height: 1,
                    width: 120,
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Surah ${info.id}  •  ${info.revelationLabel}  •  ${info.totalVerses} ayahs',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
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
                style: TextStyle(
                  fontFamily: AppFonts.quran,
                  fontSize: arabicFontSize,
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
