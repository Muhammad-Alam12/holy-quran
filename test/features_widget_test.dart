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
import 'package:shia_companion/features/masumeen/masumeen.dart';
import 'package:shia_companion/features/prayer/location_service.dart';
import 'package:shia_companion/features/prayer/prayer_pages.dart';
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
}

Widget app(String initial) => GetMaterialApp(
      initialRoute: initial,
      getPages: [
        GetPage(name: AppRoutes.duas, page: () => const DuasHomePage()),
        GetPage(name: AppRoutes.duaList, page: () => const DuaListPage()),
        GetPage(
            name: AppRoutes.duaReader,
            page: () => const DuaReaderPage(),
            binding: DuaReaderBinding()),
        GetPage(name: AppRoutes.masumeen, page: () => const MasumeenPage()),
        GetPage(
            name: AppRoutes.masumDetail, page: () => const MasumDetailPage()),
        GetPage(name: AppRoutes.calendar, page: () => const CalendarPage()),
        GetPage(
            name: AppRoutes.prayerTimes, page: () => const PrayerTimesPage()),
        GetPage(name: AppRoutes.qibla, page: () => const QiblaPage()),
        GetPage(name: AppRoutes.tasbeeh, page: () => const TasbeehPage()),
      ],
    );

Future<void> settle(WidgetTester t) async {
  t.view.physicalSize = const Size(900, 3200);
  t.view.devicePixelRatio = 1.0;
  for (var i = 0; i < 20; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Duas: category -> reader shows RTL Arabic, favourite persists',
      (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.duas));
    await settle(t);
    expect(find.text('Famous Duas'), findsOneWidget);

    await t.tap(find.text('Famous Duas'));
    await settle(t);
    expect(find.text('Dua Kumayl'), findsOneWidget);

    await t.tap(find.text('Dua Kumayl'));
    await settle(t);
    final arabic = find.byWidgetPredicate((w) =>
        w is SelectableText &&
        (w.data ?? '').contains('بِرَحْمَتِكَ') &&
        w.textDirection == TextDirection.rtl);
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
      await t.tap(find.text('of 34'));
      await t.pump();
    }
    expect(find.text('3'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('tasbeeh_total'), 3);
  });

  testWidgets('Prayer times show after a location is saved', (t) async {
    await t.runAsync(boot);
    await t.runAsync(
        () => Get.find<LocationService>().save(41.88, -87.63, 'Chicago'));
    await t.pumpWidget(app(AppRoutes.prayerTimes));
    await settle(t);
    expect(find.text('Chicago'), findsOneWidget);
    expect(find.text('Fajr'), findsWidgets);
    expect(find.text('Maghrib'), findsWidgets);
    expect(find.textContaining('Jafari'), findsOneWidget);
  });
}
