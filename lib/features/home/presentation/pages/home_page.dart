import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/hijri_utils.dart';
import '../../../../core/utils/prayer_calc.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../calendar/calendar.dart';
import '../../../duas/data/dua_models.dart';
import '../../../duas/presentation/controllers/duas_controller.dart';
import '../../../duas/presentation/pages/duas_home_page.dart';
import '../../../prayer/location_service.dart';
import '../../../prayer/prayer_pages.dart';
import '../../../quran/presentation/pages/surah_list_page.dart';
import '../../../settings/settings_page.dart';
import '../../../tasbeeh/tasbeeh_page.dart';
import '../../daily_recommendation.dart';
import '../controllers/home_controller.dart';
import '../widgets/continue_reading_card.dart';
import '../widgets/daily_ayah_card.dart';
import '../widgets/date_header.dart';
import '../../../../core/i18n/l10n.dart';

/// Root of the app: bottom navigation between the main sections.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int index = 0;
  final _built = <int>{0};

  void _go(int i) => setState(() {
    index = i;
    _built.add(i);
  });

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeDashboard(onTab: _go),
      const SurahListPage(),
      const DuasHomePage(),
      const PrayerTimesPage(),
      const TasbeehPage(),
    ];
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: index,
          children: [
            for (var i = 0; i < pages.length; i++)
              _built.contains(i) ? pages[i] : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: _go,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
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
              icon: const Icon(Icons.access_time_outlined),
              selectedIcon: const Icon(Icons.access_time_filled_rounded),
              label: 'Prayer'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.radio_button_checked_outlined),
              selectedIcon: const Icon(Icons.radio_button_checked_rounded),
              label: 'Tasbeeh'.tr,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Home tab: date, next prayer, today's recommendation and every
/// section of the app grouped clearly.
class HomeDashboard extends GetView<HomeController> {
  const HomeDashboard({super.key, this.onTab});
  final void Function(int)? onTab;

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    final duas = Get.find<DuasController>();

    void category(String key) =>
        Get.toNamed(AppRoutes.duaList, arguments: {'category': key});

    return Scaffold(
      appBar: AppBar(
        title: Text('Shia Companion'.tr),
        actions: [
          Obx(
            () => LanguageToggle(
              urdu: settings.isUrdu,
              onChanged: settings.setLanguage,
            ),
          ),
          Obx(() {
            final isDark =
                settings.themeMode.value == ThemeMode.dark ||
                (settings.themeMode.value == ThemeMode.system &&
                    MediaQuery.platformBrightnessOf(context) ==
                        Brightness.dark);
            return IconButton(
              tooltip: isDark ? 'Light theme'.tr : 'Dark theme'.tr,
              icon: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              ),
              onPressed: () => settings.setThemeMode(
                isDark ? ThemeMode.light : ThemeMode.dark,
              ),
            );
          }),
          IconButton(
            tooltip: 'Settings'.tr,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Get.to(() => const SettingsPage()),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: _staggered([
                const DateHeader(),
                const SetupCard(),
                const SizedBox(height: 12),
                PrayerDashboardCard(onOpen: () => onTab?.call(3)),
                const SizedBox(height: 12),
                const TodayCard(),
                const SizedBox(height: 12),
                const ContinueReadingCard(),
                SectionTitle('Quran'.tr, icon: Icons.menu_book_rounded),
                _Grid(
                  items: [
                    _Item(
                      'Holy Quran'.tr,
                      Icons.menu_book_rounded,
                      () => onTab != null
                          ? onTab!(1)
                          : Get.toNamed(AppRoutes.surahList),
                    ),
                    _Item(
                      'Search ayahs'.tr,
                      Icons.manage_search_rounded,
                      () => Get.toNamed(AppRoutes.quranSearch),
                    ),
                    _Item(
                      'Bookmarks'.tr,
                      Icons.bookmarks_rounded,
                      () => Get.toNamed(AppRoutes.quranBookmarks),
                    ),
                  ],
                ),
                SectionTitle(
                  'Duas & Ziyarat'.tr,
                  icon: Icons.volunteer_activism_rounded,
                ),
                Obx(
                  () => _Grid(
                    items: [
                      _Item(
                        'Duas'.tr,
                        Icons.volunteer_activism_rounded,
                        () => onTab != null
                            ? onTab!(2)
                            : Get.toNamed(AppRoutes.duas),
                      ),
                      for (final k in DuaSections.homeKeys)
                        if (duas.countIn(k) > 0)
                          _Item(
                            DuaCategory.byKey(k).title.tr,
                            DuaSections.icon(k),
                            () => category(k),
                            sub: '${duas.countIn(k)}',
                          ),
                      _Item(
                        'Favourites'.tr,
                        Icons.star_rounded,
                        () => Get.toNamed(
                          AppRoutes.duaList,
                          arguments: {'favourites': true},
                        ),
                      ),
                    ],
                  ),
                ),
                SectionTitle(
                  'A\'maal by month'.tr,
                  icon: Icons.nightlight_round,
                ),
                Obx(
                  () => _Grid(
                    items: [
                      for (final k in DuaSections.monthKeys)
                        if (duas.countIn(k) > 0)
                          _Item(
                            DuaCategory.byKey(k).title.tr,
                            DuaSections.icon(k),
                            () => category(k),
                            sub: '${duas.countIn(k)}',
                            color: AppColors.secondary,
                          ),
                    ],
                  ),
                ),
                SectionTitle('Prayer & worship'.tr, icon: Icons.mosque_rounded),
                _Grid(
                  items: [
                    _Item(
                      'Prayer Times'.tr,
                      Icons.access_time_rounded,
                      () => onTab != null
                          ? onTab!(3)
                          : Get.toNamed(AppRoutes.prayerTimes),
                    ),
                    _Item(
                      'Qibla'.tr,
                      Icons.explore_rounded,
                      () => Get.toNamed(AppRoutes.qibla),
                    ),
                    _Item(
                      'Tasbeeh'.tr,
                      Icons.radio_button_checked_rounded,
                      () => onTab != null
                          ? onTab!(4)
                          : Get.toNamed(AppRoutes.tasbeeh),
                    ),
                    _Item(
                      'Calendar'.tr,
                      Icons.calendar_month_rounded,
                      () => Get.toNamed(AppRoutes.calendar),
                    ),
                  ],
                ),
                SectionTitle('Knowledge'.tr, icon: Icons.local_library_rounded),
                _Grid(
                  items: [
                    _Item(
                      '14 Masumeen'.tr,
                      Icons.star_rounded,
                      () => Get.toNamed(AppRoutes.masumeen),
                    ),
                    _Item(
                      'Library'.tr,
                      Icons.local_library_rounded,
                      () => Get.toNamed(AppRoutes.library),
                    ),
                    _Item(
                      'Nahj al-Balagha'.tr,
                      Icons.auto_stories_rounded,
                      () => Get.toNamed(AppRoutes.nahj),
                    ),
                    _Item(
                      'Saved'.tr,
                      Icons.bookmark_rounded,
                      () => Get.toNamed(AppRoutes.librarySaved),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const UpcomingOccasionsCard(),
                const SizedBox(height: 12),
                const DailyAyahCard(),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item {
  const _Item(this.label, this.icon, this.onTap, {this.sub, this.color});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final String? sub;
  final Color? color;
}

class _Grid extends StatelessWidget {
  const _Grid({required this.items});
  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 5 : 4;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.78,
          children: [
            for (final i in items)
              FeatureTile(
                label: i.label,
                icon: i.icon,
                onTap: i.onTap,
                subtitle: i.sub,
                color: i.color,
              ),
          ],
        );
      },
    );
  }
}

/// One-tap setup for automatic prayer times and azan alerts. Shown until
/// the user has run it, or while location or notifications are missing.
class SetupCard extends StatelessWidget {
  const SetupCard({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = prayerService();
    final loc = Get.find<LocationService>();
    final n = notificationService();
    return Obx(() {
      final missingLoc = !loc.hasLocation;
      final missingNotif =
          svc.alarmsEnabled.value &&
          n != null &&
          n.ready.value &&
          !n.notificationsAllowed.value;
      if (svc.setupDone.value && !missingLoc) return const SizedBox.shrink();
      if (!missingLoc && !missingNotif) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Card(
          color: AppColors.accent.withValues(alpha: 0.14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.mosque_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Automatic prayer times & azan'.tr,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Allow location and notifications once: prayer times then follow where you are and the azan alert comes at every prayer.'
                      .tr,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Obx(
                      () => FilledButton.icon(
                        icon: loc.detecting.value
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text('Set up now'.tr),
                        onPressed: loc.detecting.value
                            ? null
                            : () async =>
                                  showLocateResult(await svc.runSetup()),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.location_city_rounded),
                      label: Text('Choose city'.tr),
                      onPressed: showLocationDialog,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Next prayer with a live countdown and today's five times.
class PrayerDashboardCard extends StatelessWidget {
  const PrayerDashboardCard({super.key, this.onOpen});
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final svc = prayerService();
    final theme = Theme.of(context);
    void open() =>
        onOpen != null ? onOpen!() : Get.toNamed(AppRoutes.prayerTimes);
    return Obx(() {
      if (!loc.hasLocation) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text('Prayer times'.tr),
            subtitle: Text('Set your location to see today\'s times'.tr),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: showLocationDialog,
          ),
        );
      }
      final now = svc.now.value;
      final next = svc.next.value;
      final t = svc.today;
      return Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.access_time_filled_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        next == null
                            ? 'Prayer times'.tr
                            : 'Next: @prayer at @time'.trParams({
                                'prayer': next.name.tr,
                                'time': fmtTime(next.at),
                              }),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (next != null)
                      Text(
                        fmtCountdown(next.left(now)),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  L10n.place(loc.label.value),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final k in PrayerCalc.obligatory)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: next?.name == k
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.07,
                                  ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                k.tr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: next?.name == k ? Colors.white : null,
                                ),
                              ),
                              Text(
                                fmtTimeShort(t[k]),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: next?.name == k ? Colors.white : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Today's dua and ziyarat (by weekday) and any occasion today.
class TodayCard extends StatelessWidget {
  const TodayCard({super.key});

  @override
  Widget build(BuildContext context) {
    final duas = Get.find<DuasController>();
    final cal = Get.find<CalendarService>();
    final settings = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return Obx(() {
      if (duas.isLoading.value) return const SizedBox.shrink();
      final rec = DailyRecommendation.forDay(DateTime.now(), duas.all);
      final h = HijriUtils.fromGregorian(
        DateTime.now(),
        adjustment: settings.hijriAdjustment.value,
      );
      final events = cal.on(h.hMonth, h.hDay);
      if (rec.dua == null && rec.ziyarat == null && events.isEmpty) {
        return const SizedBox.shrink();
      }
      Widget link(IconData icon, String label, DuaInfo d) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text(
          d.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(label),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Get.toNamed(AppRoutes.duaReader, arguments: {'id': d.id}),
      );
      return Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recommended today'.tr,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              for (final e in events)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Icon(e.icon, color: e.color, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(e.title)),
                    ],
                  ),
                ),
              if (rec.dua != null)
                link(
                  Icons.volunteer_activism_rounded,
                  'Dua of the day'.tr,
                  rec.dua!,
                ),
              if (rec.ziyarat != null)
                link(
                  Icons.mosque_rounded,
                  'Ziyarat of the day'.tr,
                  rec.ziyarat!,
                ),
            ],
          ),
        ),
      );
    });
  }
}

/// Upcoming Shia occasions (from bundled data).
class UpcomingOccasionsCard extends StatelessWidget {
  const UpcomingOccasionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = Get.find<SettingsService>();
    final cal = Get.find<CalendarService>();
    return Obx(() {
      final adj = settings.hijriAdjustment.value;
      final today = HijriUtils.fromGregorian(DateTime.now(), adjustment: adj);
      final next = cal.upcoming(today, count: 4, adjustment: adj);
      return Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Get.toNamed(AppRoutes.calendar),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upcoming occasions'.tr,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final (e, days) in next)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(e.icon, size: 20, color: e.color),
                        const SizedBox(width: 10),
                        Expanded(child: Text(e.title)),
                        const SizedBox(width: 8),
                        Text(
                          days <= 0
                              ? 'Today'.tr
                              : days == 1
                              ? 'Tomorrow'.tr
                              : 'in @n days'.trParams({'n': '$days'}),
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Redesign entrance: each dashboard block fades and slides in, staggered.
List<Widget> _staggered(List<Widget> children) {
  var i = 0;
  return [
    for (final c in children)
      c is SizedBox ? c : FadeSlideIn(index: i++, child: c),
  ];
}
