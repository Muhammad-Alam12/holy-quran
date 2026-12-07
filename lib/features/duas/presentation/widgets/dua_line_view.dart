import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/speak_sheet.dart';
import '../../data/dua_models.dart';

/// One row of a dua. Recited text is shown exactly as in the source.
class DuaLineView extends StatelessWidget {
  const DuaLineView({
    super.key,
    required this.line,
    required this.arabicSize,
    required this.translationSize,
    required this.showTransliteration,
    required this.showTranslation,
    required this.translationMode,
  });

  final DuaLine line;
  final double arabicSize;
  final double translationSize;
  final bool showTransliteration;
  final bool showTranslation;
  final String translationMode; // en | ur | both

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    if (!line.isRecited) {
      final heading = line.heading;
      final note = line.instruction;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (heading != null)
              Text(
                heading,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            if (note != null)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  note,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            if (line.english != null && showTranslation)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  line.english!,
                  style: TextStyle(
                    fontSize: translationSize,
                    color: onSurface.withValues(alpha: 0.85),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final showEn =
        showTranslation &&
        translationMode != 'ur' &&
        (line.english?.isNotEmpty ?? false);
    final showUr =
        showTranslation &&
        translationMode != 'en' &&
        (line.urdu?.isNotEmpty ?? false);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => showSpeakSheet(
        title: line.number != null ? 'Line ${line.number}' : 'Dua line',
        arabicForWords: line.arabic,
        copyText: [
          line.arabic,
          line.english,
          line.urdu,
        ].whereType<String>().join('\n\n'),
        items: [
          SpeakItem(
            'Listen to the Arabic',
            line.arabic!,
            icon: Icons.volume_up_rounded,
            language: 'ar-SA',
          ),
          if (line.english?.isNotEmpty ?? false)
            SpeakItem(
              'Listen to the English',
              line.english!,
              icon: Icons.translate_rounded,
              language: 'en-US',
            ),
          if (line.urdu?.isNotEmpty ?? false)
            SpeakItem(
              'Listen to the Urdu',
              line.urdu!,
              icon: Icons.translate_rounded,
              language: 'ur-PK',
            ),
          if (line.transliteration?.isNotEmpty ?? false)
            SpeakItem(
              'Listen to the transliteration',
              line.transliteration!,
              icon: Icons.abc_rounded,
              language: 'en-US',
            ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (line.heading != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  line.heading!,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (line.number != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Text(
                      line.number!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                Expanded(
                  child: SelectableText(
                    line.arabic!,
                    contextMenuBuilder: speakSelectionMenu,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: arabicSize,
                      height: 1.9,
                      color: onSurface,
                    ),
                  ),
                ),
              ],
            ),
            if (showTransliteration && line.transliteration != null) ...[
              const SizedBox(height: 8),
              Text(
                line.transliteration!,
                style: TextStyle(
                  fontSize: translationSize - 1,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            if (showEn) ...[
              const SizedBox(height: 8),
              Text(
                line.english!,
                style: TextStyle(
                  fontSize: translationSize,
                  height: 1.5,
                  color: onSurface.withValues(alpha: 0.85),
                ),
              ),
            ],
            if (showUr) ...[
              const SizedBox(height: 8),
              Text(
                line.urdu!,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: AppFonts.urdu,
                  fontSize: translationSize + 1,
                  height: 1.9,
                  color: onSurface.withValues(alpha: 0.85),
                ),
              ),
            ],
            if (line.instruction != null) ...[
              const SizedBox(height: 6),
              Text(
                line.instruction!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AppColors.accent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
