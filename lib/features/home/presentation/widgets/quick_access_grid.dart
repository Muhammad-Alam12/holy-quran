import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium.dart';

class _QuickItem {
  const _QuickItem(
    this.label,
    this.icon,
    this.route, {
    this.args,
    this.gold = false,
  });
  final String label;
  final IconData icon;
  final String route;
  final Map<String, dynamic>? args;
  final bool gold;
}

/// Dashboard shortcuts to every section of the app.
class QuickAccessGrid extends StatelessWidget {
  const QuickAccessGrid({super.key});

  static const _items = [
    _QuickItem('Quran', Icons.menu_book_rounded, AppRoutes.surahList),
    _QuickItem('Duas', Icons.volunteer_activism_rounded, AppRoutes.duas),
    _QuickItem(
      'Ziyarat',
      Icons.mosque_rounded,
      AppRoutes.duaCollection,
      args: {'key': 'ziyarat_masumeen'},
    ),
    _QuickItem(
      '14 Masumeen',
      Icons.auto_awesome_rounded,
      AppRoutes.masumeen,
      gold: true,
    ),
    _QuickItem(
      'Monthly A\'mal',
      Icons.event_note_rounded,
      AppRoutes.monthlyAmal,
      gold: true,
    ),
    _QuickItem('Prayer', Icons.access_time_rounded, AppRoutes.prayerTimes),
    _QuickItem('Qibla', Icons.explore_rounded, AppRoutes.qibla),
    _QuickItem(
      'Tasbeeh',
      Icons.radio_button_checked_rounded,
      AppRoutes.tasbeeh,
    ),
    _QuickItem('Calendar', Icons.calendar_month_rounded, AppRoutes.calendar),
    _QuickItem('Library', Icons.local_library_rounded, AppRoutes.library),
    _QuickItem('Bookmarks', Icons.bookmarks_rounded, AppRoutes.quranBookmarks),
    _QuickItem(
      'Favourites',
      Icons.star_rounded,
      AppRoutes.duaList,
      args: {'favourites': true},
      gold: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 6 : 4;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.80,
          ),
          itemBuilder: (_, i) {
            final item = _items[i];
            return FeatureTile(
              icon: item.icon,
              label: item.label,
              color: item.gold ? AppColors.accent : null,
              onTap: () => Get.toNamed(item.route, arguments: item.args),
            );
          },
        );
      },
    );
  }
}
