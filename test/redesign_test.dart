import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/i18n/app_translations.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/core/theme/app_fonts.dart';
import 'package:shia_companion/core/theme/app_theme.dart';
import 'package:shia_companion/features/calendar/calendar.dart';
import 'package:shia_companion/features/calendar/monthly_amal_page.dart';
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
import 'package:shia_companion/features/settings/settings_pages.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_page.dart';

Map<String, dynamic> _json(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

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

Widget app(String initial, {bool urdu = false, bool dark = false, Object? args}) =>
    GetMaterialApp(
      theme: AppTheme.build(Brightness.light, urduUi: urdu),
      darkTheme: AppTheme.build(Brightness.dark, urduUi: urdu),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      translations: AppTranslations(),
      locale: urdu ? const Locale('ur', 'PK') : const Locale('en', 'US'),
      supportedLocales: const [Locale('en', 'US'), Locale('ur', 'PK')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: initial,
      getPages: [
        GetPage(name: AppRoutes.duas, page: () => const DuasHomePage()),
        GetPage(name: AppRoutes.duaList, page: () => const DuaListPage()),
        GetPage(name: AppRoutes.duaCollection, page: () => const DuaListPage()),
        GetPage(
            name: AppRoutes.duaReader,
            page: () => const DuaReaderPage(),
            binding: DuaReaderBinding()),
        GetPage(name: AppRoutes.masumeen, page: () => const MasumeenPage()),
        GetPage(name: AppRoutes.masumDetail, page: () => const MasumDetailPage()),
        GetPage(name: AppRoutes.calendar, page: () => const CalendarPage()),
        GetPage(name: AppRoutes.monthlyAmal, page: () => const MonthlyAmalPage()),
        GetPage(name: AppRoutes.prayerTimes, page: () => const PrayerTimesPage()),
        GetPage(name: AppRoutes.tasbeeh, page: () => const TasbeehPage()),
        GetPage(name: AppRoutes.settings, page: () => const SettingsPage()),
        GetPage(name: AppRoutes.fontSettings, page: () => const FontSettingsPage()),
        GetPage(name: AppRoutes.prayerSettings, page: () => const PrayerSettingsPage()),
        GetPage(name: AppRoutes.legal, page: () => const LegalPage()),
        GetPage(name: AppRoutes.library, page: () => const LibraryHomePage()),
      ],
    );

/// Phone-sized viewport (360 x 780 logical) so layout overflow fails the test.
Future<void> settle(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3.0;
  for (var i = 0; i < 16; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Content organisation', () {
    final index = _json('assets/duas/index.json');
    final ids = {for (final i in index['items'] as List) (i as Map)['id'] as int};

    test('every collection references existing texts, no repeats inside one', () {
      final cols = _json('assets/duas/collections.json')['collections'] as List;
      expect(cols.length, greaterThanOrEqualTo(12));
      for (final c in cols.cast<Map>()) {
        final list = (c['ids'] as List).cast<int>();
        expect(list, isNotEmpty, reason: c['key'] as String);
        expect(list.toSet().length, list.length, reason: c['key'] as String);
        for (final id in list) {
          expect(ids.contains(id), isTrue, reason: '${c['key']} → $id');
        }
        expect((c['title_ur'] as String).isNotEmpty, isTrue);
      }
    });

    test('every text belongs to at least one collection or month', () {
      final cols = _json('assets/duas/collections.json')['collections'] as List;
      final months = _json('assets/data/monthly_amal.json')['months'] as List;
      final used = <int>{
        for (final c in cols.cast<Map>()) ...(c['ids'] as List).cast<int>(),
        for (final m in months.cast<Map>()) ...(m['general_ids'] as List).cast<int>(),
      };
      expect(ids.difference(used), isEmpty);
    });

    test('all twelve months are present, events sorted, ids resolve', () {
      final months = _json('assets/data/monthly_amal.json')['months'] as List;
      expect([for (final m in months.cast<Map>()) m['month']],
          List.generate(12, (i) => i + 1));
      final events = (jsonDecode(File('assets/data/shia_events.json')
              .readAsStringSync()) as List)
          .cast<Map>();
      var last = 0;
      for (final e in events) {
        final key = (e['month'] as int) * 100 + (e['day'] as int);
        expect(key, greaterThanOrEqualTo(last));
        last = key;
        expect((e['title_ur'] as String?)?.isNotEmpty, isTrue,
            reason: e['title_en'] as String);
        for (final id in (e['recommended_ids'] as List? ?? const [])) {
          if (id != null) expect(ids.contains(id), isTrue, reason: '$id');
        }
      }
      final muharram = events.where((e) => e['month'] == 1).map((e) => e['day']);
      expect(muharram, containsAllInOrder([1, 2, 9, 10]));
    });

    test('newly added Mafatih texts are Arabic, sourced and parse', () {
      for (final id in [455, 456, 457, 458]) {
        final item = (index['items'] as List)
            .cast<Map>()
            .firstWhere((i) => i['id'] == id);
        expect(item['src'], 'mafatih');
        expect((item['meta'] as Map)['source_book'], contains('Mafatih'));
        final t = _json('assets/duas/texts/$id.json');
        final recited =
            (t['rows'] as List).cast<Map>().where((r) => r['a'] != null).toList();
        expect(recited, isNotEmpty);
        for (final r in recited) {
          expect(RegExp(r'[\u0600-\u06FF]').hasMatch(r['a'] as String), isTrue);
        }
      }
      final ghayba = _json('assets/duas/texts/458.json');
      final first = ((ghayba['rows'] as List)[1] as Map)['a'] as String;
      expect(first.contains('نَفْسَكَ'), isTrue);
      expect(first.contains('رَسُولَكَ'), isTrue);
    });
  });

  testWidgets('Imam-wise: every one of the 14 has related texts', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.masumeen));
    await settle(t);
    final lib = Get.find<DuasController>();
    for (final k in Masum.keys) {
      expect(lib.forMasum(k), isNotEmpty, reason: k);
      final list = lib.forMasum(k);
      final firstNonZiyarat = list.indexWhere((d) => d.category != 'ziyarat');
      if (firstNonZiyarat > 0) {
        expect(list.skip(firstNonZiyarat).any((d) => d.category == 'ziyarat'),
            isFalse, reason: 'ziyarat listed first for $k');
      }
    }
  });

  testWidgets('Sahifa section is in numeric order', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.duas));
    await settle(t);
    final items = Get.find<DuasController>()
        .inCategory('sahifa')
        .where((d) => d.name.startsWith('Dua '))
        .map((d) => d.sortNumber)
        .toList();
    expect(items, [...items]..sort());
    expect(items.take(3), [1, 2, 3]);
  });

  testWidgets('Fonts change immediately, persist and reset', (t) async {
    await t.runAsync(boot);
    await t.pumpWidget(app(AppRoutes.fontSettings));
    await settle(t);
    final s = Get.find<SettingsService>();
    expect(AppFonts.quran, 'AmiriQuran');
    await t.ensureVisible(find.text('Scheherazade New'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Scheherazade New'));
    await settle(t);
    expect(AppFonts.quran, 'ScheherazadeNew');
    await t.ensureVisible(find.text('Gulzar'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Gulzar'));
    await settle(t);
    await t.ensureVisible(find.text('Merriweather'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Merriweather'));
    await settle(t);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('font_quran'), 'ScheherazadeNew');
    expect(prefs.getString('font_urdu'), 'Gulzar');
    expect(prefs.getString('font_english'), 'Merriweather');
    await t.drag(find.byType(ListView).first, const Offset(0, 4000));
    await settle(t);
    final preview = find.byWidgetPredicate((w) =>
        w is Text && w.style?.fontFamily == 'ScheherazadeNew' &&
        (w.data ?? '').contains('الْحَمْدُ'));
    expect(preview, findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    await t.runAsync(s.resetFonts);
    await settle(t);
    expect(s.quranFont.value, 'AmiriQuran');
    expect(s.urduFont.value, 'NotoNastaliqUrdu');
    expect(s.englishFont.value, 'Poppins');
    expect(prefs.getString('font_quran'), isNull);
  });

  testWidgets('Prayer method and adjustments change the times', (t) async {
    await t.runAsync(boot);
    final s = Get.find<SettingsService>();
    final day = DateTime(2026, 6, 21);
    final a = prayerTimesFor(day, 41.88, -87.63);
    await t.runAsync(() => s.setPrayerOffset('Maghrib', 3));
    final b = prayerTimesFor(day, 41.88, -87.63);
    expect(b['Maghrib']!.difference(a['Maghrib']!).inMinutes, 3);
    await t.runAsync(() => s.setPrayerMethod('tehran'));
    final c = prayerTimesFor(day, 41.88, -87.63);
    expect(c['Fajr']!.isBefore(a['Fajr']!), isTrue); // 17.7° is earlier than 16°
  });

  for (final urdu in [false, true]) {
    for (final dark in [false, true]) {
      final tag = '${urdu ? 'Urdu' : 'English'} ${dark ? 'dark' : 'light'}';
      testWidgets('Screens render without overflow — $tag', (t) async {
        await t.runAsync(boot);
        final s = Get.find<SettingsService>();
        if (urdu) s.appLanguage.value = 'ur';
        await t.runAsync(
            () => Get.find<LocationService>().save(33.6, 73.1, 'Rawalpindi'));
        for (final r in [
          AppRoutes.duas,
          AppRoutes.calendar,
          AppRoutes.monthlyAmal,
          AppRoutes.masumeen,
          AppRoutes.settings,
          AppRoutes.fontSettings,
          AppRoutes.prayerSettings,
          AppRoutes.prayerTimes,
          AppRoutes.tasbeeh,
          AppRoutes.library,
        ]) {
          await t.pumpWidget(app(r, urdu: urdu, dark: dark));
          await settle(t);
          expect(t.takeException(), isNull, reason: r);
        }
        // Detail screens.
        await t.pumpWidget(app(AppRoutes.duaCollection,
            urdu: urdu, dark: dark));
        Get.toNamed(AppRoutes.duaCollection,
            arguments: {'key': 'ziyarat_masumeen'});
        await settle(t);
        Get.toNamed(AppRoutes.duaReader, arguments: {'id': 23});
        await settle(t);
        Get.toNamed(AppRoutes.legal, arguments: 'privacy');
        await settle(t);
        expect(t.takeException(), isNull);
        if (urdu) {
          final ctx = t.element(find.byType(Scaffold).last);
          expect(Directionality.of(ctx), TextDirection.rtl);
          expect(find.text('رازداری کی پالیسی'), findsWidgets);
        }
      });
    }
  }

  testWidgets('Urdu mode: calendar shows Urdu month and RTL', (t) async {
    await t.runAsync(boot);
    Get.find<SettingsService>().appLanguage.value = 'ur';
    await t.pumpWidget(app(AppRoutes.monthlyAmal, urdu: true, args: null));
    await settle(t);
    expect(find.textContaining('محرم الحرام'), findsWidgets);
    final ctx = t.element(find.byType(Scaffold).first);
    expect(Directionality.of(ctx), TextDirection.rtl);
  });
}
