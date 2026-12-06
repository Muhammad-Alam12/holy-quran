import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/i18n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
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
    this.showArabic = true,
    this.showMissingNote = true,
  });

  /// Off when the whole text has no Urdu (the reader says so once).
  final bool showMissingNote;

  final bool showArabic;

  final DuaLine line;
  final double arabicSize;
  final double translationSize;
  final bool showTransliteration;
  final bool showTranslation;
  final String translationMode; // en | ur | both

  static const urduFallbackNote =
      'No Urdu for this line yet; English shown (needs review)';

  /// With the Urdu interface no English is shown in Urdu-only reading: a
  /// line whose Urdu is not available yet says so instead. (English stays
  /// one switch away in Reading settings; nothing is machine translated.)
  static const urduMissingNote =
      'Urdu translation of this line is not available yet';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    if (!line.isRecited) {
      final heading = line.headingText;
      final note = line.instructionText;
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
            if (line.english != null &&
                showTranslation &&
                !(L10n.isUrdu && translationMode == 'ur'))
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

    final hasEn = line.english?.isNotEmpty ?? false;
    final hasUr = line.urdu?.isNotEmpty ?? false;
    // Urdu-only reading: a line without Urdu shows its English with a note
    // instead of leaving the translation blank.
    final urduUi = L10n.isUrdu;
    final urduFallback =
        showTranslation &&
        translationMode == 'ur' &&
        !hasUr &&
        hasEn &&
        !urduUi;
    final urduMissing =
        showTranslation &&
        translationMode == 'ur' &&
        !hasUr &&
        urduUi &&
        showMissingNote;
    final showEn =
        showTranslation && (translationMode != 'ur' || urduFallback) && hasEn;
    final showUr = showTranslation && translationMode != 'en' && hasUr;

    final wide = MediaQuery.sizeOf(context).width >= 600;
    final hasTranslationBlock =
        (showTransliteration && line.transliteration != null) ||
        showEn ||
        showUr ||
        urduFallback ||
        urduMissing;
    return Container(
      margin: EdgeInsets.symmetric(horizontal: wide ? 20 : 12, vertical: 5),
      padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 12, wide ? 24 : 16, 14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (line.heading != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                line.headingText!,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (showArabic || (!showEn && !showUr))
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (line.number != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 4, end: 10),
                    child: _LineNumber(line.number!),
                  ),
                Expanded(
                  child: SelectableText(
                    line.arabic!,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: arabicSize,
                      height: 2.0,
                      color: onSurface,
                    ),
                  ),
                ),
              ],
            ),
          if ((showArabic || (!showEn && !showUr)) && hasTranslationBlock)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: Container(
                height: 1,
                color: AppColors.accent.withValues(alpha: 0.3),
              ),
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
              style: AppFonts.englishReadingStyle(
                size: translationSize,
                color: onSurface.withValues(alpha: 0.85),
              ),
            ),
          ],
          if (urduFallback) ...[
            const SizedBox(height: 4),
            Text(
              urduFallbackNote.tr,
              key: const Key('urdu-fallback-note'),
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: AppColors.accent,
              ),
            ),
          ],
          if (urduMissing) ...[
            const SizedBox(height: 6),
            Text(
              urduMissingNote.tr,
              key: const Key('urdu-missing-note'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.accent,
              ),
            ),
          ],
          if (showUr) ...[
            const SizedBox(height: 8),
            Text(
              line.urdu!,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.start,
              style: AppFonts.urduReadingStyle(
                null,
                color: onSurface.withValues(alpha: 0.85),
              ),
            ),
          ],
          if (line.instruction != null) ...[
            const SizedBox(height: 6),
            Text(
              line.instructionText!,
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: AppColors.accent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small gold-ringed line number beside the Arabic.
class _LineNumber extends StatelessWidget {
  const _LineNumber(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.7)),
        color: AppColors.accent.withValues(alpha: 0.08),
      ),
      child: Text(
        text,
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }
}
