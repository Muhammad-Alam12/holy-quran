import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/i18n/l10n.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/ayah_number_badge.dart';
import '../../../../core/widgets/premium.dart';
import '../../domain/entities/juz.dart';
import '../controllers/quran_controller.dart';

/// One para in the Para tab: number, traditional name, and where it starts
/// and ends (surah name and ayah).
class JuzTile extends StatelessWidget {
  const JuzTile({super.key, required this.juz, required this.onTap});

  final JuzInfo juz;
  final VoidCallback onTap;

  static String surahLabel(int id) {
    final q = Get.isRegistered<QuranController>()
        ? Get.find<QuranController>().surahById(id)
        : null;
    return L10n.surahName(id, q?.transliteration ?? '$id');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final urdu = L10n.isUrdu;
    // Redesign: each para is a rounded card.
    return Padding(
      key: Key('juz-${juz.number}'),
      padding: const EdgeInsets.symmetric(
        horizontal: kPagePadding,
        vertical: 4,
      ),
      child: PremiumCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            AyahNumberBadge(number: juz.number, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    urdu
                        ? 'Para @number'.trParams({'number': '${juz.number}'})
                        : 'Para @number · @title'.trParams({
                            'number': '${juz.number}',
                            'title': juz.transliteration,
                          }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@startSurah @startKey – @endSurah @endKey'.trParams({
                      'startSurah': surahLabel(juz.startSurah),
                      'startKey': juz.startKey,
                      'endSurah': surahLabel(juz.endSurah),
                      'endKey': juz.endKey,
                    }),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 110),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  juz.name,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppFonts.urdu,
                    fontSize: 20,
                    height: 1.5,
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
