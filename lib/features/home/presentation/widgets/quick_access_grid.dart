import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';

class _QuickItem {
  const _QuickItem(this.label, this.icon, this.route, {this.phase});
  final String label;
  final IconData icon;
  final String route;
  final int? phase; // null = available now
}

class QuickAccessGrid extends StatelessWidget {
  const QuickAccessGrid({super.key});

  static const _items = [
    _QuickItem('Quran', Icons.menu_book_rounded, AppRoutes.surahList),
    _QuickItem('Bookmarks', Icons.bookmarks_rounded, AppRoutes.quranBookmarks),
    _QuickItem('Duas', Icons.volunteer_activism_rounded, AppRoutes.comingSoon,
        phase: 2),
    _QuickItem('Mafatih', Icons.import_contacts_rounded, AppRoutes.comingSoon,
        phase: 2),
    _QuickItem('Ziyarat', Icons.mosque_rounded, AppRoutes.comingSoon,
        phase: 2),
    _QuickItem('14 Masumeen', Icons.star_rounded, AppRoutes.comingSoon,
        phase: 3),
    _QuickItem('Calendar', Icons.calendar_month_rounded, AppRoutes.comingSoon,
        phase: 3),
    _QuickItem('Prayer', Icons.access_time_rounded, AppRoutes.comingSoon,
        phase: 4),
    _QuickItem('Tasbeeh', Icons.radio_button_checked_rounded,
        AppRoutes.comingSoon,
        phase: 4),
    _QuickItem('Qibla', Icons.explore_rounded, AppRoutes.comingSoon,
        phase: 4),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth > 520 ? 5 : 4;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.82,
        ),
        itemBuilder: (_, i) {
          final item = _items[i];
          final enabled = item.phase == null;
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Get.toNamed(
              item.route,
              arguments: enabled
                  ? null
                  : {'title': item.label, 'phase': item.phase},
            ),
            child: Ink(
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Opacity(
                opacity: enabled ? 1 : 0.55,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: (enabled
                                ? theme.colorScheme.primary
                                : AppColors.accent)
                            .withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.icon,
                          size: 22,
                          color: enabled
                              ? theme.colorScheme.primary
                              : AppColors.accent),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }
}
