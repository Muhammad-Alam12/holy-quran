import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/utils/arabic_utils.dart';
import '../../../../core/widgets/ayah_number_badge.dart';
import '../../../../core/widgets/speak_sheet.dart';
import '../../domain/entities/ayah.dart';

/// One ayah: actions row, Arabic (RTL, plain background), optional
/// transliteration and translation.
class AyahCard extends StatelessWidget {
  const AyahCard({
    super.key,
    required this.ayah,
    required this.arabicFontSize,
    required this.translationFontSize,
    required this.showTranslation,
    required this.showTransliteration,
    required this.translationIsRtl,
    required this.isBookmarked,
    required this.isHighlighted,
    required this.onBookmark,
    required this.onCopy,
    required this.onShare,
  });

  final Ayah ayah;
  final double arabicFontSize;
  final double translationFontSize;
  final bool showTranslation;
  final bool showTransliteration;
  final bool translationIsRtl;
  final bool isBookmarked;
  final bool isHighlighted;
  final VoidCallback onBookmark;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  void _openSpeak() => showSpeakSheet(
    title: 'Ayah ${ayah.key}',
    arabicForWords: ayah.arabic,
    copyText: [ayah.arabic, ayah.translation].whereType<String>().join('\n\n'),
    items: [
      SpeakItem(
        'Listen to the Arabic',
        ayah.arabic,
        icon: Icons.volume_up_rounded,
        language: 'ar-SA',
      ),
      if (ayah.translation?.isNotEmpty ?? false)
        SpeakItem(
          'Listen to the translation',
          ayah.translation!,
          icon: Icons.translate_rounded,
        ),
      if (ayah.transliteration?.isNotEmpty ?? false)
        SpeakItem(
          'Listen to the transliteration',
          ayah.transliteration!,
          icon: Icons.abc_rounded,
          language: 'en-US',
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    return GestureDetector(
      onLongPress: _openSpeak,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.fromLTRB(14, 8, 16, 18),
        decoration: BoxDecoration(
          color: isHighlighted
              ? AppColors.accent.withValues(alpha: 0.12)
              : theme.cardTheme.color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isHighlighted
                ? AppColors.accent.withValues(alpha: 0.6)
                : theme.dividerColor,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AyahNumberBadge(number: ayah.number),
                const Spacer(),
                _Action(
                  icon: Icons.volume_up_rounded,
                  tooltip: 'Listen (or long-press the ayah)',
                  onTap: _openSpeak,
                ),
                _Action(
                  icon: isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isBookmarked ? AppColors.accent : null,
                  tooltip: 'Bookmark',
                  onTap: onBookmark,
                ),
                _Action(
                  icon: Icons.auto_awesome_rounded,
                  tooltip: 'Ask AI about this ayah',
                  onTap: () => Get.toNamed(
                    AppRoutes.aiChat,
                    arguments: {
                      'prompt':
                          'Explain Quran ${ayah.key} in simple words: its meaning, '
                          'context and lessons.',
                    },
                  ),
                ),
                _Action(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy',
                  onTap: onCopy,
                ),
                _Action(
                  icon: Icons.share_rounded,
                  tooltip: 'Share',
                  onTap: onShare,
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Quranic text exactly as provided; ayah-end marker is UI only.
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: ayah.arabic),
                  TextSpan(
                    text: ' \u06DD${ArabicUtils.toArabicDigits(ayah.number)}',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: arabicFontSize * 0.8,
                    ),
                  ),
                ],
              ),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: AppFonts.quran,
                fontSize: arabicFontSize,
                height: 2.1,
                color: onSurface,
              ),
            ),
            if (showTransliteration &&
                (ayah.transliteration?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 12),
              Text(
                ayah.transliteration!,
                style: TextStyle(
                  fontSize: translationFontSize - 1,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            if (showTranslation) ...[
              const SizedBox(height: 12),
              if (ayah.translation?.isNotEmpty ?? false)
                Text(
                  ayah.translation!,
                  textDirection: translationIsRtl
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  textAlign: translationIsRtl
                      ? TextAlign.right
                      : TextAlign.left,
                  style: TextStyle(
                    fontFamily: translationIsRtl ? AppFonts.urdu : null,
                    fontSize: translationFontSize,
                    height: translationIsRtl ? 1.9 : 1.55,
                    color: onSurface.withValues(alpha: 0.85),
                  ),
                )
              else
                Text(
                  'Translation not available for this ayah in the selected language.',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: onSurface.withValues(alpha: 0.5),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      color:
          color ??
          Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
      onPressed: onTap,
      icon: Icon(icon),
    );
  }
}
