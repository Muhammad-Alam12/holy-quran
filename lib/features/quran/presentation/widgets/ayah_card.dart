import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/utils/arabic_utils.dart';
import '../../../../app/routes/app_routes.dart';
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

  /// Long-press (or the speaker button): listen to the ayah, slowly or word
  /// by word, or to its translation. For new learners.
  void _openSpeak() => showSpeakSheet(
    title: '${'Ayah'.tr} ${ayah.key}',
    arabicForWords: ayah.arabic,
    copyText: [ayah.arabic, ayah.translation].whereType<String>().join('\n\n'),
    items: [
      SpeakItem(
        'Listen to the Arabic'.tr,
        ayah.arabic,
        icon: Icons.volume_up_rounded,
        language: 'ar-SA',
      ),
      if (ayah.translation?.isNotEmpty ?? false)
        SpeakItem(
          'Listen to the translation'.tr,
          ayah.translation!,
          icon: Icons.translate_rounded,
          language: translationIsRtl ? 'ur-PK' : 'en-US',
        ),
      if (ayah.transliteration?.isNotEmpty ?? false)
        SpeakItem(
          'Listen to the transliteration'.tr,
          ayah.transliteration!,
          icon: Icons.abc_rounded,
          language: 'en-US',
        ),
    ],
  );

  void _askAi() => Get.toNamed(
    AppRoutes.aiChat,
    arguments: {
      'prompt': 'Explain Quran @ref in simple words: its meaning, context and lessons.'
          .trParams({'ref': ayah.key}),
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    // Wider margins on tablets keep the Arabic line length comfortable.
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: _openSpeak,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        margin: EdgeInsets.symmetric(horizontal: wide ? 20 : 12, vertical: 7),
        padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 12, wide ? 24 : 16, 20),
        decoration: BoxDecoration(
          // v1.5.0: soft floating card with a faint emerald wash at the top.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isHighlighted
                ? [
                    AppColors.accent.withValues(alpha: 0.18),
                    AppColors.accent.withValues(alpha: 0.06),
                  ]
                : [
                    Color.alphaBlend(
                      theme.colorScheme.primary.withValues(alpha: 0.045),
                      theme.cardTheme.color ?? theme.colorScheme.surface,
                    ),
                    theme.cardTheme.color ?? theme.colorScheme.surface,
                  ],
            stops: const [0, 0.45],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isHighlighted
                ? AppColors.accent.withValues(alpha: 0.7)
                : theme.dividerColor.withValues(alpha: 0.55),
            width: isHighlighted ? 1.4 : 1,
          ),
          boxShadow: AppShadows.soft(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _AyahPill(ayahKey: ayah.key, number: ayah.number),
                const SizedBox(width: 8),
                // Actions shrink to fit narrow phones and large text.
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.06,
                          ),
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Action(
                              icon: Icons.play_circle_fill_rounded,
                              tooltip: 'Listen'.tr,
                              color: theme.colorScheme.primary,
                              onTap: _openSpeak,
                            ),
                            _Action(
                              icon: Icons.auto_awesome_rounded,
                              tooltip: 'Ask AI about this ayah'.tr,
                              onTap: _askAi,
                            ),
                            _Action(
                              icon: isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              color: isBookmarked ? AppColors.accent : null,
                              tooltip: 'Bookmark'.tr,
                              onTap: onBookmark,
                            ),
                            _Action(
                              icon: Icons.copy_rounded,
                              tooltip: 'Copy'.tr,
                              onTap: onCopy,
                            ),
                            _Action(
                              icon: Icons.share_rounded,
                              tooltip: 'Share'.tr,
                              onTap: onShare,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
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
              style: AppFonts.quranStyle(
                size: arabicFontSize,
                color: onSurface,
              ),
            ),
            if ((showTransliteration &&
                    (ayah.transliteration?.isNotEmpty ?? false)) ||
                showTranslation)
              const _GoldRule(),
            if (showTransliteration &&
                (ayah.transliteration?.isNotEmpty ?? false)) ...[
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
              if (showTransliteration &&
                  (ayah.transliteration?.isNotEmpty ?? false))
                const SizedBox(height: 10),
              if (ayah.translation?.isNotEmpty ?? false)
                _TranslationBox(
                  child: Text(
                    ayah.translation!,
                    textDirection: translationIsRtl
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    textAlign: TextAlign.start,
                    style: translationIsRtl
                        ? AppFonts.urduReadingStyle(
                            null,
                            color: onSurface.withValues(alpha: 0.85),
                          )
                        : AppFonts.englishReadingStyle(
                            size: translationFontSize,
                            color: onSurface.withValues(alpha: 0.85),
                          ),
                  ),
                )
              else
                Text(
                  'Translation not available for this ayah in the selected language.'
                      .tr,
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

/// Ayah reference as a gradient pill: number badge + "2:255".
class _AyahPill extends StatelessWidget {
  const _AyahPill({required this.ayahKey, required this.number});
  final String ayahKey;
  final int number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 12, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
        color: AppColors.accent.withValues(alpha: 0.08),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: AppColors.headerGradient,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            ayahKey,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Translation on a soft tonal panel with an accent bar at its start.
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
/// translation.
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
