import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';

class _QuickItem {
  const _QuickItem(this.label, this.icon, this.route,
      {this.args});
  final String label;
  final Map<String, dynamic>? args;
  final IconData icon;
  final String route;
  int? get phase => null; // every section is available now
}

class QuickAccessGrid extends StatelessWidget {
  const QuickAccessGrid({super.key});

  static const _items = [
    _QuickItem('Quran', Icons.menu_book_rounded, AppRoutes.surahList),
    _QuickItem('Bookmarks', Icons.bookmarks_rounded, AppRoutes.quranBookmarks),
    _QuickItem('Duas', Icons.volunteer_activism_rounded, AppRoutes.duas),
    _QuickItem('Mafatih', Icons.import_contacts_rounded, AppRoutes.duas),
    _QuickItem('Ziyarat', Icons.mosque_rounded, AppRoutes.duaList,
        args: {'category': 'ziyarat'}),
    _QuickItem('14 Masumeen', Icons.star_rounded, AppRoutes.masumeen),
    _QuickItem('Calendar', Icons.calendar_month_rounded, AppRoutes.calendar),
    _QuickItem('Prayer', Icons.access_time_rounded, AppRoutes.prayerTimes),
    _QuickItem('Tasbeeh', Icons.radio_button_checked_rounded,
        AppRoutes.tasbeeh),
    _QuickItem('Qibla', Icons.explore_rounded, AppRoutes.qibla),
    _QuickItem('Library', Icons.local_library_rounded, AppRoutes.library),
    _QuickItem('Saved', Icons.bookmark_rounded, AppRoutes.librarySaved),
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
                  ? item.args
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
