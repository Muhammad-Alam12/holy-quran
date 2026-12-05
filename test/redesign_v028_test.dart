import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/app/routes/app_pages.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/widgets/premium.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';
import 'package:shia_companion/features/duas/presentation/pages/duas_home_page.dart';
import 'package:shia_companion/features/quran/domain/entities/juz.dart';
import 'package:shia_companion/features/quran/presentation/controllers/quran_controller.dart';
import 'package:shia_companion/features/quran/presentation/pages/surah_list_page.dart';
import 'package:shia_companion/features/settings/settings_page.dart';

import 'support/l10n_probe.dart';

/// Redesign (v0.2.8 data + emerald & gold UI) safety net: the curated
/// collections only reference existing texts, nothing left the library,
/// every v0.2.8 route still exists, and the redesigned screens are RTL in
/// Urdu.
void main() {
  Map<String, dynamic> json(String p) =>
      jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

  group('content', () {
    final index = (json('assets/duas/index.json')['items'] as List)
        .cast<Map<String, dynamic>>();
    final ids = {for (final d in index) d['id'] as int};
    final collections =
        (json('assets/duas/collections.json')['collections'] as List)
            .cast<Map<String, dynamic>>();

    test('library keeps all 418 texts (incl. 72 ziyarat, 76 Sahifa)', () {
      expect(index.length, 418);
      expect(ids.length, 418);
      int count(String c) => index.where((d) => d['category'] == c).length;
      expect(count('ziyarat'), 72);
      expect(count('sahifa'), 76);
      expect(count('famous'), 49);
      expect(count('salaat'), 54);
      expect(count('ramadhan'), 58);
      for (final d in index) {
        expect(
          File('assets/duas/texts/${d['id']}.json').existsSync(),
          isTrue,
          reason: 'text ${d['id']}',
        );
      }
    });

    test('collections reference only existing texts, without repeats', () {
      expect(collections, isNotEmpty);
      for (final c in collections) {
        final list = (c['ids'] as List).cast<int>();
        expect(list, isNotEmpty, reason: c['key'] as String);
        expect(list.toSet().length, list.length, reason: '${c['key']} dup');
        for (final id in list) {
          expect(ids, contains(id), reason: '${c['key']} -> $id');
        }
        expect((c['title_ur'] as String).trim(), isNotEmpty);
      }
    });

    test('every ziyarat, Sahifa, salaat, daily and weekly text is in a '
        'collection', () {
      final covered = {
        for (final c in collections) ...(c['ids'] as List).cast<int>(),
      };
      for (final d in index) {
        if (const [
          'ziyarat',
          'sahifa',
          'salaat',
          'daily',
          'week',
          'dhulhijjah',
        ].contains(d['category'])) {
          expect(covered, contains(d['id']), reason: d['name'] as String);
        }
      }
    });

    test('Quran: 114 surahs, 6236 ayahs, Urdu for every ayah', () {
      final idx = jsonDecode(
        File('assets/quran/surahs_index.json').readAsStringSync(),
      ) as List;
      expect(idx.length, 114);
      var ayahs = 0;
      var urdu = 0;
      for (var s = 1; s <= 114; s++) {
        final ar = json('assets/quran/chapters/$s.json');
        final ur = json('assets/quran/chapters/ur/$s.json');
        final v = ar['verses'] as List;
        ayahs += v.length;
        urdu += (ur['verses'] as List)
            .where((e) => ((e as Map)['translation'] as String).isNotEmpty)
            .length;
        expect((ur['verses'] as List).length, v.length, reason: 'surah $s');
      }
      expect(ayahs, 6236);
      expect(urdu, 6236);
    });

    test('30 paras in Quranic order', () {
      expect(QuranJuz.all.length, 30);
      for (var i = 1; i < 30; i++) {
        final a = QuranJuz.all[i - 1];
        final b = QuranJuz.all[i];
        expect(b.number, a.number + 1);
        expect(
          b.startSurah * 1000 + b.startAyah,
          greaterThan(a.startSurah * 1000 + a.startAyah),
        );
      }
    });
  });

  test('every v0.2.8 route is still registered', () {
    const v028 = [
      AppRoutes.home,
      AppRoutes.surahList,
      AppRoutes.surahReader,
      AppRoutes.quranSearch,
      AppRoutes.quranBookmarks,
      AppRoutes.duas,
      AppRoutes.duaList,
      AppRoutes.duaReader,
      AppRoutes.masumeen,
      AppRoutes.masumDetail,
      AppRoutes.calendar,
      AppRoutes.prayerTimes,
      AppRoutes.tasbeeh,
      AppRoutes.qibla,
      AppRoutes.library,
      AppRoutes.nahj,
      AppRoutes.kafi,
      AppRoutes.librarySaved,
    ];
    final names = AppPages.pages.map((p) => p.name).toSet();
    for (final r in v028) {
      expect(names, contains(r));
    }
  });

  group('redesigned screens in Urdu are right-to-left', () {
    Future<void> open(WidgetTester t, String route, [Object? args]) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      mockPlatform();
      await t.runAsync(() => bootAll(lang: 'ur'));
      await t.pumpWidget(probeApp());
      await settleFor(t, frames: 10);
      if (route != AppRoutes.home) {
        Get.toNamed(route, arguments: args);
        await settleFor(t, frames: 24);
      }
    }

    TextDirection dirOf(WidgetTester t, Type page) =>
        Directionality.of(t.element(find.byType(page).first));

    testWidgets('Quran index: 114 surahs and 30 paras, RTL', (t) async {
      await open(t, AppRoutes.surahList);
      expect(Get.find<QuranController>().surahs.length, 114);
      expect(dirOf(t, SurahListPage), TextDirection.rtl);
      await t.tap(find.byKey(const Key('tab-para')));
      await settleFor(t, frames: 20);
      expect(find.byKey(const Key('juz-1')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('Duas home: collections + full library, RTL', (t) async {
      await open(t, AppRoutes.duas);
      expect(dirOf(t, DuasHomePage), TextDirection.rtl);
      final c = Get.find<DuasController>();
      expect(c.all.length, 418);
      expect(c.collections, isNotEmpty);
      expect(find.byType(HeroPanel), findsWidgets);
      expect(find.byKey(const Key('collection-daily')), findsOneWidget);
      // A collection opens its texts in order.
      await t.tap(find.byKey(const Key('collection-daily')));
      await settleFor(t, frames: 20);
      expect(
        c.inCollection('daily').length,
        c.collectionByKey('daily')!.ids.length,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('Settings, RTL', (t) async {
      await open(t, AppRoutes.home);
      Get.to(() => const SettingsPage());
      await settleFor(t, frames: 20);
      expect(dirOf(t, SettingsPage), TextDirection.rtl);
      expect(t.takeException(), isNull);
    });

    for (final r in [
      AppRoutes.calendar,
      AppRoutes.library,
      AppRoutes.masumeen,
      AppRoutes.prayerTimes,
      AppRoutes.tasbeeh,
    ]) {
      testWidgets('$r opens in Urdu RTL without errors', (t) async {
        await open(t, r);
        final scaffold = find.byType(Scaffold).last;
        expect(Directionality.of(t.element(scaffold)), TextDirection.rtl);
        expect(t.takeException(), isNull);
      });
    }
  });
}
