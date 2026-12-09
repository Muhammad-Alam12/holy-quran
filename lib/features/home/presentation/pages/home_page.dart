import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/services/ads_service.dart';
import '../../../../core/services/remote_config_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/hijri_utils.dart';
import '../../../../core/utils/prayer_calc.dart';
import '../../../../core/widgets/ad_slots.dart';
import '../../../../core/widgets/donate_card.dart';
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
import '../widgets/home_extras.dart';
import '../widgets/quick_access.dart';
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
    // v1.6: on Home, back asks "Exit app?" (with a native ad) when
    // `exit_inter` is on; otherwise it leaves the app as before.
    final ads = adsService();
    if (ads == null) return _scope(pages, false);
    return Obx(() {
      ads.revision; // follow Remote Config changes
      return _scope(pages, ExitPrompt.enabled);
    });
  }

  Widget _scope(List<Widget> pages, bool exitPrompt) {
    return PopScope(
      canPop: index == 0 && !exitPrompt,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (index != 0) {
          _go(0);
        } else if (exitPrompt) {
          ExitPrompt.show();
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: index,
          children: [
            for (var i = 0; i < pages.length; i++)
              _built.contains(i) ? pages[i] : const SizedBox.shrink(),
          ],
        ),
        // v1.3.0: gold hairline and a soft shadow above the navigation bar.
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // v1.6: one banner per tab, each with its own Firebase switch
            // (home_banner, quran_banner, duas_banner, prayer_banner,
            // tasbeeh_banner). A small gap keeps it clear of the buttons.
            if (_bannerFor(index) case final slot?) ...[
              AdBanner(slot, key: ValueKey(slot)),
            ],
            _navBar(context),
          ],
        ),
      ),
    );
  }

  static String? _bannerFor(int tab) => switch (tab) {
    0 => RcKeys.homeBanner,
    1 => RcKeys.quranBanner,
    2 => RcKeys.duasBanner,
    3 => RcKeys.prayerBanner,
    4 => RcKeys.tasbeehBanner,
    _ => null,
  };

  Widget _navBar(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: AppColors.accent.withValues(alpha: 0.35),
            width: 0.8,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark
                  ? 0.30
                  : 0.06,
            ),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBar(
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (MediaQuery.sizeOf(context).width >= 380) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  'assets/icon/app_icon.webp',
                  width: 30,
                  height: 30,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                L10n.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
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
                DateHeader(
                  onPrayerTap: () => onTab != null
                      ? onTab!(3)
                      : Get.toNamed(AppRoutes.prayerTimes),
                ),
                const HomeSearchPill(),
                // v1.6: four big shortcuts, all the same size.
                QuickAccessGrid(
                  items: [
                    QuickAccessItem(
                      title: 'Holy Quran'.tr,
                      subtitle: 'Read, listen & search'.tr,
                      arabic: 'القرآن',
                      icon: Icons.menu_book_rounded,
                      colors: QuickPalette.emerald,
                      onTap: () => onTab != null
                          ? onTab!(1)
                          : Get.toNamed(AppRoutes.surahList),
                    ),
                    QuickAccessItem(
                      title: 'Duas & Ziyarat'.tr,
                      subtitle: 'Mafatih al-Jinan'.tr,
                      arabic: 'الدعاء',
                      icon: Icons.volunteer_activism_rounded,
                      colors: QuickPalette.teal,
                      onTap: () => onTab != null
                          ? onTab!(2)
                          : Get.toNamed(AppRoutes.duas),
                    ),
                    QuickAccessItem(
                      title: 'Qibla'.tr,
                      subtitle: 'Find the direction'.tr,
                      arabic: 'القبلة',
                      icon: Icons.explore_rounded,
                      colors: QuickPalette.gold,
                      onTap: () => Get.toNamed(AppRoutes.qibla),
                    ),
                    QuickAccessItem(
                      title: '14 Masumeen'.tr,
                      subtitle: 'Lives of the Fourteen Infallibles'.tr,
                      arabic: 'المعصومين',
                      icon: Icons.auto_awesome_rounded,
                      colors: QuickPalette.maroon,
                      onTap: () => Get.toNamed(AppRoutes.masumeen),
                    ),
                  ],
                ),
                const SetupCard(),
                SectionTitle('Today'.tr, icon: Icons.today_rounded),
                PrayerDashboardCard(onOpen: () => onTab?.call(3)),
                const SizedBox(height: 12),
                const TodayCard(),
                const SizedBox(height: 12),
                const ContinueReadingCard(),
                const AskAiCard(),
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
                // v1.6: one inline native ad, labelled Sponsored.
                const AdNativeCard(RcKeys.homeNative),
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
                      // v1.3.0: every month of Mafatih al-Jinan.
                      _Item(
                        'All 12 months'.tr,
                        Icons.calendar_view_month_rounded,
                        () => Get.toNamed(AppRoutes.amal),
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
                    // v1.3.0: the user's own alarms.
                    _Item(
                      'My alarms'.tr,
                      Icons.alarm_rounded,
                      () => Get.toNamed(AppRoutes.alarms),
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
                // v1.6: shown only while donate_enabled is on in Firebase.
                const DonateCard(),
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
        // v1.3.0: phones 3 (labels stay full size on one or two lines),
        // large phones 4, small tablets 5, tablets 6.
        final columns = constraints.maxWidth > 680
            ? 6
            : constraints.maxWidth > 520
            ? 5
            : constraints.maxWidth > 400
            ? 4
            : 3;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: columns == 3 ? 0.9 : 0.8,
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
      final dark = Theme.of(context).brightness == Brightness.dark;
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                AppColors.accent.withValues(alpha: dark ? 0.22 : 0.20),
                AppColors.accent.withValues(alpha: dark ? 0.08 : 0.07),
              ],
            ),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconBadge(
                      Icons.mosque_rounded,
                      color: dark ? AppColors.accent : AppColors.goldDeep,
                      size: 38,
                      iconSize: 20,
                    ),
                    const SizedBox(width: 12),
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

/// Today's five obligatory prayer times with the next one highlighted.
/// v1.3.0: the live countdown moved into the home hero (DateHeader); this
/// card keeps the next prayer line, the place and the five times.
class PrayerDashboardCard extends StatelessWidget {
  const PrayerDashboardCard({super.key, this.onOpen});
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final svc = prayerService();
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    void open() =>
        onOpen != null ? onOpen!() : Get.toNamed(AppRoutes.prayerTimes);
    return Obx(() {
      if (!loc.hasLocation) {
        return PremiumCard(
          padding: EdgeInsets.zero,
          onTap: showLocationDialog,
          child: ListTile(
            leading: const IconBadge(
              Icons.location_on_outlined,
              size: 40,
              iconSize: 20,
            ),
            title: Text('Prayer times'.tr),
            subtitle: Text('Set your location to see today\'s times'.tr),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
        );
      }
      final next = svc.next.value;
      final t = svc.today;
      return PremiumCard(
        onTap: open,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBadge(
                  Icons.access_time_filled_rounded,
                  size: 38,
                  iconSize: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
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
                      Row(
                        children: [
                          Icon(
                            Icons.place_outlined,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              L10n.place(loc.label.value),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final k in PrayerCalc.obligatory)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        gradient: next?.name == k
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: dark
                                    ? const [
                                        Color(0xFF1F7A5E),
                                        Color(0xFF0F4C3E),
                                      ]
                                    : const [
                                        Color(0xFF16805F),
                                        AppColors.secondary,
                                      ],
                              )
                            : null,
                        color: next?.name == k
                            ? null
                            : theme.colorScheme.primary.withValues(
                                alpha: dark ? 0.12 : 0.06,
                              ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: next?.name == k
                              ? AppColors.accent.withValues(alpha: 0.8)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            prayerIcon(k),
                            size: 16,
                            color: next?.name == k
                                ? AppColors.goldLight
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.7,
                                  ),
                          ),
                          const SizedBox(height: 2),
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
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
      );
    });
  }
}

/// Small card header: tonal icon badge and a bold title.
class _CardHeader extends StatelessWidget {
  const _CardHeader(this.icon, this.title, {this.color});
  final IconData icon;
  final String title;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconBadge(icon, color: color, size: 34, iconSize: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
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
      return PremiumCard(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              Icons.wb_twilight_rounded,
              'Recommended today'.tr,
              color: AppColors.accent,
            ),
            for (final e in events)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: e.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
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
              link(Icons.mosque_rounded, 'Ziyarat of the day'.tr, rec.ziyarat!),
          ],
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
      return PremiumCard(
        onTap: () => Get.toNamed(AppRoutes.calendar),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(Icons.event_rounded, 'Upcoming occasions'.tr),
            const SizedBox(height: 8),
            for (final (i, (e, days)) in next.indexed) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  indent: 30,
                  color: theme.dividerColor.withValues(alpha: 0.7),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(e.icon, size: 20, color: e.color),
                    const SizedBox(width: 10),
                    Expanded(child: Text(e.title)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (days <= 1
                                    ? AppColors.accent
                                    : theme.colorScheme.primary)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        days <= 0
                            ? 'Today'.tr
                            : days == 1
                            ? 'Tomorrow'.tr
                            : 'in @n days'.trParams({'n': '$days'}),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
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
