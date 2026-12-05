import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium.dart';
import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';

/// One dua / ziyarat in a list: number star, title, Arabic opening,
/// favourite toggle.
class DuaTile extends StatelessWidget {
  const DuaTile({
    super.key,
    required this.dua,
    this.showCategory = false,
    this.number,
  });

  final DuaInfo dua;
  final bool showCategory;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = Get.find<DuasController>();
    final urdu = Get.find<SettingsService>().isUrdu;
    final muted = theme.colorScheme.onSurfaceVariant;
    final isZiyarat = dua.category == 'ziyarat';
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: kPagePadding,
        vertical: 5,
      ),
      child: PremiumCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        onTap: () =>
            Get.toNamed(AppRoutes.duaReader, arguments: {'id': dua.id}),
        child: Row(
          children: [
            number != null
                ? StarNumber(number!, size: 42)
                : IconBadge(
                    isZiyarat
                        ? Icons.mosque_rounded
                        : Icons.volunteer_activism_rounded,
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
                    dua.title(urdu),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (dua.opening.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ArabicText(
                        dua.opening,
                        size: 15,
                        color: muted,
                        maxLines: 1,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (showCategory)
                        Pill(DuaCategory.byKey(dua.category).localTitle(urdu)),
                      if (dua.meta.masumName != null)
                        Pill(dua.meta.masumName!, color: AppColors.accent),
                      Pill(
                        'lines_count'.trParams({'n': '${dua.lines}'}),
                        color: muted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Obx(() {
              final fav = c.isFavourite(dua.id);
              return IconButton(
                tooltip: (fav ? 'Remove favourite' : 'Add favourite').tr,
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
