import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';

class _QuickItem {
  const _QuickItem(this.label, this.icon, this.route, this.hue, {this.args});
  final String label;
  final Map<String, dynamic>? args;
  final IconData icon;
  final String route;
  final int hue;
}

/// Equal-sized feature tiles (fixed height so every card matches).
class QuickAccessGrid extends StatelessWidget {
  const QuickAccessGrid({super.key});

  static const _items = [
    _QuickItem('Quran', Icons.menu_book_rounded, AppRoutes.surahList, 0),
    _QuickItem(
      'Bookmarks',
      Icons.bookmarks_rounded,
      AppRoutes.quranBookmarks,
      1,
    ),
    _QuickItem('Duas', Icons.volunteer_activism_rounded, AppRoutes.duas, 0),
    _QuickItem('Mafatih', Icons.import_contacts_rounded, AppRoutes.duas, 2),
    _QuickItem(
      'Ziyarat',
      Icons.mosque_rounded,
      AppRoutes.duaList,
      1,
      args: {'category': 'ziyarat'},
    ),
    _QuickItem('14 Masumeen', Icons.star_rounded, AppRoutes.masumeen, 1),
    _QuickItem('Calendar', Icons.calendar_month_rounded, AppRoutes.calendar, 4),
    _QuickItem('Prayer', Icons.access_time_rounded, AppRoutes.prayerTimes, 2),
    _QuickItem(
      'Tasbeeh',
      Icons.radio_button_checked_rounded,
      AppRoutes.tasbeeh,
      5,
    ),
    _QuickItem('Qibla', Icons.explore_rounded, AppRoutes.qibla, 0),
    _QuickItem('Library', Icons.local_library_rounded, AppRoutes.library, 3),
    _QuickItem('Saved', Icons.bookmark_rounded, AppRoutes.librarySaved, 4),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 6 : 4;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 96,
          ),
          itemBuilder: (_, i) {
            final item = _items[i];
            final hue = AppColors.tileHues[item.hue];
            final iconColor = dark ? Color.lerp(hue, Colors.white, 0.35)! : hue;
            return Material(
              color: theme.cardTheme.color,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Get.toNamed(item.route, arguments: item.args),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: hue.withValues(alpha: dark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(item.icon, size: 23, color: iconColor),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 16,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
