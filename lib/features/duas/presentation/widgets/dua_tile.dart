import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/premium.dart';
import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';

class DuaTile extends StatelessWidget {
  const DuaTile({super.key, required this.dua, this.showCategory = false});

  final DuaInfo dua;
  final bool showCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = Get.find<DuasController>();
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final isZiyarat = dua.category == 'ziyarat';
    // Redesign: each text is a rounded card with an icon badge, the Arabic
    // opening line and small pills (section, lines, Urdu).
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: kPagePadding,
        vertical: 5,
      ),
      child: PremiumCard(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 12),
        onTap: () =>
            Get.toNamed(AppRoutes.duaReader, arguments: {'id': dua.id}),
        child: Row(
          children: [
            IconBadge(
              isZiyarat ? Icons.mosque_rounded : DuaSections.icon(dua.category),
              color: isZiyarat ? AppColors.accent : null,
              size: 42,
              iconSize: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dua.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (dua.opening.isNotEmpty)
                    Text(
                      dua.opening,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppFonts.arabic,
                        fontSize: 16,
                        color: muted,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (showCategory)
                        Pill(DuaCategory.byKey(dua.category).title.tr),
                      Pill(
                        '@n lines'.trParams({'n': '${dua.lines}'}),
                        color: muted,
                      ),
                      if (dua.hasUrdu) Pill('Urdu'.tr, color: AppColors.accent),
                    ],
                  ),
                ],
              ),
            ),
            Obx(() {
              final fav = c.isFavourite(dua.id);
              return IconButton(
                tooltip: fav ? 'Remove favourite'.tr : 'Add favourite'.tr,
                icon: Icon(
                  fav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: fav ? AppColors.accent : muted,
                ),
                onPressed: () => c.toggleFavourite(dua.id),
              );
            }),
          ],
        ),
      ),
    );
  }
}
