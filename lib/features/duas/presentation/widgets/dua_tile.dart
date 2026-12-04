import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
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
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: () => Get.toNamed(AppRoutes.duaReader, arguments: {'id': dua.id}),
      title: Text(
        dua.title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          Text(
            [
              if (showCategory) DuaCategory.byKey(dua.category).title.tr,
              '@n lines'.trParams({'n': '${dua.lines}'}),
              if (dua.hasUrdu) 'Urdu'.tr,
            ].join(' • '),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
      ),
      trailing: Obx(() {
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
    );
  }
}
