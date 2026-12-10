import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/i18n/l10n.dart';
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
    // Long-press (or the play button): listen to this line (Arabic slowly
    // / word by word, or its translation). For new learners.
    void openSpeak() => showSpeakSheet(
      title: line.number != null
          ? 'Line @n'.trParams({'n': line.number!})
          : 'Dua'.tr,
      arabicForWords: line.arabic,
      copyText: [
        line.arabic,
        line.english,
        line.urdu,
      ].whereType<String>().join('\n\n'),
      items: [
        SpeakItem(
          'Listen to the Arabic'.tr,
          line.arabic!,
          icon: Icons.volume_up_rounded,
          language: 'ar-SA',
        ),
        if (line.english?.isNotEmpty ?? false)
          SpeakItem(
            'Listen to the English'.tr,
            line.english!,
            icon: Icons.translate_rounded,
            language: 'en-US',
          ),
        if (line.urdu?.isNotEmpty ?? false)
          SpeakItem(
            'Listen to the Urdu'.tr,
            line.urdu!,
            icon: Icons.translate_rounded,
            language: 'ur-PK',
          ),
        if (line.transliteration?.isNotEmpty ?? false)
          SpeakItem(
            'Listen to the transliteration'.tr,
            line.transliteration!,
            icon: Icons.abc_rounded,
            language: 'en-US',
          ),
      ],
    );

    // v1.7.0: the same card as an ayah in the Quran reader (soft floating
    // card with a faint emerald wash, number pill and listen button, gold
    // rule, translation panel). The text itself is unchanged.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: openSpeak,
      child: Container(
        key: const Key('dua-line-card'),
        margin: EdgeInsets.symmetric(horizontal: wide ? 20 : 12, vertical: 7),
        padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 12, wide ? 24 : 16, 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                theme.colorScheme.primary.withValues(alpha: 0.045),
                theme.cardTheme.color ?? theme.colorScheme.surface,
              ),
              theme.cardTheme.color ?? theme.colorScheme.surface,
            ],
            stops: const [0, 0.45],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.55)),
          boxShadow: AppShadows.soft(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (line.number != null) _LineNumber(line.number!),
                if (line.heading != null) ...[
                  if (line.number != null) const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      line.headingText!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: IconButton(
                    tooltip: 'Listen'.tr,
                    visualDensity: VisualDensity.compact,
                    iconSize: 20,
                    color: theme.colorScheme.primary,
                    onPressed: openSpeak,
                    icon: const Icon(Icons.play_circle_fill_rounded),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (showArabic || (!showEn && !showUr))
              SelectableText(
                line.arabic!,
                contextMenuBuilder: speakSelectionMenuFor('ar-SA'),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                // Same size, line height and colour as the Quran reader;
                // the dua keeps its own (non-Quranic) Arabic face.
                style: AppFonts.quranStyle(
                  size: arabicSize,
                  color: onSurface,
                ).copyWith(fontFamily: AppFonts.arabic),
              ),
            if ((showArabic || (!showEn && !showUr)) && hasTranslationBlock)
              const _GoldRule(),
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
              _TranslationBox(
                child: Text(
                  line.english!,
                  style: AppFonts.englishReadingStyle(
                    size: translationSize,
                    color: onSurface.withValues(alpha: 0.85),
                  ),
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
              _TranslationBox(
                child: Text(
                  line.urdu!,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.start,
                  style: AppFonts.urduReadingStyle(
                    null,
                    color: onSurface.withValues(alpha: 0.85),
                  ),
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
      ),
    );
  }
}

/// Line number as a gradient pill, like the ayah number in the Quran
/// reader.
class _LineNumber extends StatelessWidget {
  const _LineNumber(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
        color: AppColors.accent.withValues(alpha: 0.08),
      ),
      child: Container(
        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: AppColors.headerGradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Translation on a soft tonal panel with an accent bar at its start (as
/// in the Quran reader).
class _TranslationBox extends StatelessWidget {
  const _TranslationBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: BorderDirectional(
          start: BorderSide(
            color: AppColors.accent.withValues(alpha: 0.8),
            width: 3,
          ),
        ),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 12, 12),
      child: child,
    );
  }
}

/// Thin gold rule with a centre diamond between the Arabic and its
/// translation (as in the Quran reader).
class _GoldRule extends StatelessWidget {
  const _GoldRule();

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(
        height: 1,
        color: AppColors.accent.withValues(alpha: 0.35),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 5,
                height: 5,
                color: AppColors.accent.withValues(alpha: 0.8),
              ),
            ),
          ),
          line,
        ],
      ),
    );
  }
}
