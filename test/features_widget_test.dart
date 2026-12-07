import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/features/calendar/calendar.dart';
import 'package:shia_companion/features/duas/data/dua_repository.dart';
import 'package:shia_companion/features/duas/presentation/bindings.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';
import 'package:shia_companion/features/duas/presentation/pages/dua_list_page.dart';
import 'package:shia_companion/features/duas/presentation/pages/dua_reader_page.dart';
import 'package:shia_companion/features/duas/presentation/pages/duas_home_page.dart';
import 'package:shia_companion/features/library/library.dart';
import 'package:shia_companion/features/masumeen/masumeen.dart';
import 'package:shia_companion/features/prayer/location_service.dart';
import 'package:shia_companion/features/prayer/prayer_pages.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_controller.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_page.dart';

/// Boots the services the new sections need (no SQLite: Quran not involved).
Future<void> boot() async {
  Get.reset();
  Get.testMode = true;
  await Get.putAsync<SettingsService>(() => SettingsService().init());
  final s = Get.find<SettingsService>();
  Get.put(DuaRepository(prefs: s.prefs));
  Get.put(DuasController(Get.find<DuaRepository>()));
  await Get.putAsync<CalendarService>(() => CalendarService().init());
  Get.put(LocationService().init());
  Get.put(LibraryService().init());
}

Widget app(String initial) => GetMaterialApp(
  initialRoute: initial,
  getPages: [
    GetPage(name: AppRoutes.duas, page: () => const DuasHomePage()),
    GetPage(name: AppRoutes.duaList, page: () => const DuaListPage()),
    GetPage(
      name: AppRoutes.duaReader,
      page: () => const DuaReaderPage(),
      binding: DuaReaderBinding(),
    ),
    GetPage(name: AppRoutes.masumeen, page: () => const MasumeenPage()),
    GetPage(name: AppRoutes.masumDetail, page: () => const MasumDetailPage()),
    GetPage(name: AppRoutes.calendar, page: () => const CalendarPage()),
    GetPage(name: AppRoutes.prayerTimes, page: () => const PrayerTimesPage()),
    GetPage(name: AppRoutes.qibla, page: () => const QiblaPage()),
    GetPage(name: AppRoutes.tasbeeh, page: () => const TasbeehPage()),
    GetPage(name: AppRoutes.library, page: () => const LibraryHomePage()),
    GetPage(name: AppRoutes.nahj, page: () => const NahjPage()),
    GetPage(name: AppRoutes.kafi, page: () => const KafiPage()),
    GetPage(name: AppRoutes.librarySaved, page: () => const LibrarySavedPage()),
  ],
);

Future<void> settle(WidgetTester t) async {
  t.view.physicalSize = const Size(900, 3200);
  t.view.devicePixelRatio = 1.0;
  for (var i = 0; i < 20; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Duas: category -> reader shows RTL Arabic, favourite persists', (
    t,
  ) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.duas));
    await settle(t);
    // The redesign adds a curated "Famous Duas" collection card above the
    // original category list; the category card is the last match.
    expect(find.text('Famous Duas'), findsNWidgets(2));

    final category = find.text('Famous Duas').last;
    await t.ensureVisible(category);
    await t.pump();
    await t.tap(category);
    await settle(t);
    expect(find.text('Dua Kumayl'), findsOneWidget);

    await t.tap(find.text('Dua Kumayl'));
    await settle(t);
    final arabic = find.byWidgetPredicate(
      (w) =>
          w is SelectableText &&
          (w.data ?? '').contains('بِرَحْمَتِكَ') &&
          w.textDirection == TextDirection.rtl,
    );
    expect(arabic, findsWidgets);
    // English translation rendered under it.
    expect(find.textContaining('by Your mercy'), findsWidgets);

    // Favourite from the reader.
    await t.tap(find.byTooltip('Favourite'));
    await t.pump();
    final c = Get.find<DuasController>();
    final kumayl = c.all.firstWhere((d) => d.name == 'Dua Kumayl').id;
    expect(c.isFavourite(kumayl), isTrue);
    expect(c.recent.first, kumayl);

    // Simulated restart: a fresh controller reads the saved prefs.
    final prefs = await SharedPreferences.getInstance();
    final fresh = DuasController(DuaRepository(prefs: prefs));
    fresh.onInit();
    expect(fresh.isFavourite(kumayl), isTrue);
    expect(fresh.recent.first, kumayl);
  });

  testWidgets('Duas: search finds Ziyarat Ashura', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.duas));
    await settle(t);
    await t.enterText(find.byType(TextField), 'ashura');
    await t.pump();
    expect(find.text('Ziarat Ashura'), findsOneWidget);
  });

  testWidgets('Masumeen list and detail', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.masumeen));
    await settle(t);
    expect(find.textContaining('Prophet Muhammad'), findsWidgets);
    await t.tap(find.textContaining('Prophet Muhammad').first);
    await settle(t);
    expect(find.text('Kunya'), findsOneWidget);
    expect(find.textContaining('Abu al-Qasim'), findsOneWidget);
  });

  testWidgets('Calendar renders month grid and events', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.calendar));
    await settle(t);
    expect(find.text('Events this month'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    // Move to Muharram and expect Ashura in the list.
    final cal = Get.find<CalendarService>();
    expect(cal.on(1, 10).first.title, contains('Ashura'));
  });

  testWidgets('Tasbeeh counts and keeps the lifetime total', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.tasbeeh));
    await settle(t);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const ValueKey('tasbeeh-counter')));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(Get.find<TasbeehController>().count.value, 3);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('tasbeeh_total'), 3);
  });

  testWidgets('Prayer times show after a location is saved', (t) async {
    await t.runAsync(boot);
    await t.runAsync(
      () => Get.find<LocationService>().save(41.88, -87.63, 'Chicago'),
    );
    await t.pumpWidget(app(AppRoutes.prayerTimes));
    await settle(t);
    expect(find.text('Chicago'), findsOneWidget);
    expect(find.text('Fajr'), findsWidgets);
    expect(find.text('Maghrib'), findsWidgets);
    expect(find.textContaining('Jafari'), findsOneWidget);
  });

  testWidgets('Ziyarat Ashura shows Urdu under Arabic and its source card', (
    t,
  ) async {
    await t.runAsync(boot);
    final c = Get.find<DuasController>();
    final id = c.all.firstWhere((d) => d.name == 'Ziarat Ashura').id;
    await t.pumpWidget(app(AppRoutes.duas));
    await settle(t);
    Get.toNamed(AppRoutes.duaReader, arguments: {'id': id});
    await settle(t);
    // Urdu text (Arabic script, RTL) is rendered.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            (w.data ?? '').contains('اے') &&
            w.textDirection == TextDirection.rtl,
      ),
      findsWidgets,
    );
    await t.tap(find.text('Source & details'));
    await settle(t);
    expect(find.textContaining('Imam Husayn (a)'), findsWidgets);
    expect(find.textContaining('Kamil al-Ziyarat'), findsWidgets);
  });

  testWidgets('Nahj al-Balagha: open sermon 1 and bookmark it', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.nahj));
    await settle(t);
    await settle(t);
    expect(find.text('Sermons'), findsOneWidget);
    await t.tap(find.text('1').first);
    await settle(t);
    await t.tap(find.byTooltip('Bookmark'));
    await t.pump();
    final lib = Get.find<LibraryService>();
    expect(lib.isBookmarked('nahj:1:1'), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('library_bookmarks'), contains('nahj:1:1'));
  });

  testWidgets('Al-Kafi: chapter shows Arabic, English and gradings', (t) async {
    await t.runAsync(boot);
    final vols = await t.runAsync(() => Get.find<LibraryService>().kafi());
    final chapter = vols!.first.$2.firstWhere(
      (c) => c.hadith.any((h) => h.gradings.isNotEmpty),
    );
    await t.pumpWidget(app(AppRoutes.kafi));
    await settle(t);
    Get.to(() => KafiChapterPage(chapter: chapter));
    await settle(t);
    expect(find.text('Grading'), findsWidgets);
    expect(find.textContaining('Al-Kafi, vol.'), findsWidgets);
  });
}
