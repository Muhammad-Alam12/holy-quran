import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/ayah_number_badge.dart';
import '../../../../core/widgets/premium.dart';
import '../../domain/entities/surah_info.dart';

class SurahTile extends StatelessWidget {
  const SurahTile({
    super.key,
    required this.surah,
    required this.onTap,
    this.isLastRead = false,
  });

  final SurahInfo surah;
  final VoidCallback onTap;
  final bool isLastRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    // Redesign: each surah is a rounded card; the last-read surah is
    // tinted soft emerald.
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: kPagePadding,
        vertical: 4,
      ),
      child: PremiumCard(
        onTap: onTap,
        color: isLastRead ? theme.colorScheme.primaryContainer : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            AyahNumberBadge(number: surah.id, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          surah.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isLastRead) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.bookmark_added_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (surah.displayMeaning != null) surah.displayMeaning!,
                      surah.revelationLabel,
                      '@count ayahs'.trParams({
                        'count': '${surah.totalVerses}',
                      }),
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Long names (آل عمران) at large text sizes shrink rather than
            // push the row past the screen edge.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: FittedBox(
                fit: BoxFit.scaleDown,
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
            ),
          ],
        ),
      ),
    );
  }
}
