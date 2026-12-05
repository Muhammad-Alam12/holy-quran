import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/premium.dart';
import '../../../calendar/calendar.dart';
import '../../../duas/presentation/pages/duas_home_page.dart';
import '../../../quran/presentation/pages/surah_list_page.dart';
import '../../../settings/settings_pages.dart';
import '../controllers/home_controller.dart';
import '../widgets/continue_reading_card.dart';
import '../widgets/daily_ayah_card.dart';
import '../widgets/date_header.dart';
import '../widgets/quick_access_grid.dart';
import '../widgets/upcoming_features_card.dart';

/// App shell: bottom navigation between the five main sections.
/// Every other screen is pushed on top with its own back button.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const _tabs = <Widget>[
    _Dashboard(),
    SurahListPage(),
    DuasHomePage(),
    CalendarPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOut,
          child: KeyedSubtree(key: ValueKey(_index), child: _tabs[_index]),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home_rounded),
                label: 'Home'.tr,
              ),
              NavigationDestination(
                icon: const Icon(Icons.menu_book_outlined),
                selectedIcon: const Icon(Icons.menu_book_rounded),
                label: 'Quran'.tr,
              ),
              NavigationDestination(
                icon: const Icon(Icons.volunteer_activism_outlined),
                selectedIcon: const Icon(Icons.volunteer_activism_rounded),
                label: 'Duas'.tr,
              ),
              NavigationDestination(
                icon: const Icon(Icons.calendar_month_outlined),
                selectedIcon: const Icon(Icons.calendar_month_rounded),
                label: 'Calendar'.tr,
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings_rounded),
                label: 'Settings'.tr,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dashboard extends GetView<HomeController> {
  const _Dashboard();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                kPagePadding,
                12,
                kPagePadding,
                28,
              ),
              children: const [
                FadeSlideIn(index: 0, child: DateHeader()),
                SizedBox(height: 18),
                FadeSlideIn(index: 1, child: ContinueReadingCard()),
                SizedBox(height: 18),
                SectionHeader('Explore'),
                FadeSlideIn(index: 2, child: QuickAccessGrid()),
                SizedBox(height: 18),
                SectionHeader('Today'),
                FadeSlideIn(index: 3, child: UpcomingFeaturesCard()),
                SizedBox(height: 18),
                SectionHeader('Ayah of the day'),
                FadeSlideIn(index: 4, child: DailyAyahCard()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
