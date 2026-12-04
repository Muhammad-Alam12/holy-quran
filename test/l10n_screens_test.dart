import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/features/duas/presentation/widgets/dua_settings_sheet.dart';
import 'package:shia_companion/features/library/library.dart';
import 'package:shia_companion/features/masumeen/masumeen.dart';
import 'package:shia_companion/features/prayer/prayer_pages.dart';
import 'package:shia_companion/features/quran/presentation/widgets/reader_settings_sheet.dart';
import 'package:shia_companion/features/settings/settings_page.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_controller.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_page.dart';

import 'support/l10n_probe.dart';

/// Opens every screen, sheet and dialog with the Urdu UI and fails on any
/// visible Latin text that is not user content, a unit or a reference.
/// Set L10N_REPORT=path to also write what each screen showed.
typedef Step = Future<void> Function(WidgetTester t);

Future<void> expandAll(WidgetTester t) async {
  final n = find.byType(ExpansionTile).evaluate().length;
  for (var i = 0; i < n; i++) {
    // Lazy lists drop tiles that scrolled away.
    if (i >= find.byType(ExpansionTile).evaluate().length) break;
    final tile = find
        .descendant(
          of: find.byType(ExpansionTile).at(i),
          matching: find.byType(ListTile),
        )
        .first;
    await t.ensureVisible(tile);
    await t.tap(tile, warnIfMissed: false);
    await settleFor(t, frames: 3);
  }
}

Future<void> openRoute(WidgetTester t, String route, [Object? args]) async {
  Get.toNamed(route, arguments: args);
  await settleFor(t, frames: 16);
}

Future<void> back(WidgetTester t) async {
  Get.back();
  await settleFor(t, frames: 6);
}

List<(String, Step)> screens() => [
  ('home', (t) async {}),
  (
    'settings',
    (t) async {
      Get.to(() => const SettingsPage());
      await settleFor(t);
    },
  ),
  (
    'settings/dua-reading-sheet',
    (t) async {
      DuaSettingsSheet.show();
      await settleFor(t);
    },
  ),
  ('surah-list', (t) => openRoute(t, AppRoutes.surahList)),
  (
    'surah-reader/1',
    (t) => openRoute(t, AppRoutes.surahReader, {'surahId': 1}),
  ),
  (
    'surah-reader/reader-settings',
    (t) async {
      await openRoute(t, AppRoutes.surahReader, {'surahId': 2, 'ayahId': 255});
      Get.bottomSheet(const ReaderSettingsSheet());
      await settleFor(t);
    },
  ),
  (
    'surah-reader/go-to-ayah',
    (t) async {
      await openRoute(t, AppRoutes.surahReader, {'surahId': 18});
      await t.tap(find.byTooltip('آیت پر جائیں').first);
      await settleFor(t);
    },
  ),
  (
    'quran-search',
    (t) async {
      await openRoute(t, AppRoutes.quranSearch);
      await t.enterText(find.byType(TextField).first, 'رحمة');
      await settleFor(t, frames: 30);
    },
  ),
  ('quran-bookmarks', (t) => openRoute(t, AppRoutes.quranBookmarks)),
  ('duas-home', (t) => openRoute(t, AppRoutes.duas)),
  for (final c in const [
    'famous',
    'ziyarat',
    'sahifa',
    'salaat',
    'daily',
    'week',
    'ramadhan',
    'rajab',
    'shaban',
    'dhulhijjah',
    'muharram_eid',
  ])
    ('dua-list/$c', (t) => openRoute(t, AppRoutes.duaList, {'category': c})),
  (
    'dua-list/favourites',
    (t) => openRoute(t, AppRoutes.duaList, {'favourites': true}),
  ),
  for (final id in const [8, 9, 23, 15, 16, 125, 246, 42, 370, 137, 161, 303])
    (
      'dua-reader/$id',
      (t) async {
        await openRoute(t, AppRoutes.duaReader, {'id': id});
        await expandAll(t);
      },
    ),
  ('masumeen', (t) => openRoute(t, AppRoutes.masumeen)),
  for (var i = 0; i < 14; i++)
    (
      'masum/$i',
      (t) async {
        final raw = await t.runAsync(
          () => File('assets/data/masumeen.json').readAsString(),
        );
        final items = (jsonDecode(raw!) as List)
            .map((e) => Masum(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
        expect(items, hasLength(14));
        await openRoute(t, AppRoutes.masumDetail, items[i]);
      },
    ),
  (
    'calendar',
    (t) async {
      await openRoute(t, AppRoutes.calendar);
      await expandAll(t);
    },
  ),
  for (var m = 1; m <= 12; m++)
    (
      'calendar/month-$m',
      (t) async {
        await openRoute(t, AppRoutes.calendar);
        for (var k = 0; k < m; k++) {
          await t.tap(find.byIcon(Icons.chevron_right_rounded).first);
          await settleFor(t, frames: 3);
        }
        await expandAll(t);
      },
    ),
  ('prayer-times', (t) => openRoute(t, AppRoutes.prayerTimes)),
  (
    'prayer-settings',
    (t) async {
      Get.to(() => const PrayerSettingsPage());
      await settleFor(t);
    },
  ),
  (
    'location-picker',
    (t) async {
      Get.to(() => const LocationPickerPage());
      await settleFor(t);
    },
  ),
  ('qibla', (t) => openRoute(t, AppRoutes.qibla)),
  for (final p in TasbeehPresets.builtIn)
    (
      'tasbeeh/${p.id}',
      (t) async {
        await openRoute(t, AppRoutes.tasbeeh);
        Get.find<TasbeehController>().select(p.id);
        await settleFor(t);
      },
    ),
  (
    'tasbeeh/history',
    (t) async {
      await openRoute(t, AppRoutes.tasbeeh);
      await t.tap(find.byTooltip('History'.tr));
      await settleFor(t);
    },
  ),
  (
    'tasbeeh/focus',
    (t) async {
      Get.to(() => const TasbeehFocusPage(), fullscreenDialog: true);
      await settleFor(t);
    },
  ),
  ('library', (t) => openRoute(t, AppRoutes.library)),
  ('nahj', (t) => openRoute(t, AppRoutes.nahj)),
  (
    'nahj/item',
    (t) async {
      final lib = Get.find<LibraryService>();
      final n = await t.runAsync(lib.nahj);
      Get.to(() => NahjItemPage(item: n!['1']!.first));
      await settleFor(t);
    },
  ),
  ('kafi', (t) => openRoute(t, AppRoutes.kafi)),
  (
    'kafi/chapter',
    (t) async {
      final lib = Get.find<LibraryService>();
      final k = await t.runAsync(lib.kafi);
      Get.to(() => KafiChapterPage(chapter: k!.first.$2.first));
      await settleFor(t);
    },
  ),
  ('library-saved', (t) => openRoute(t, AppRoutes.librarySaved)),
];

void main() {
  final report = <String, Map<String, List<String>>>{};

  for (final (name, step) in screens()) {
    testWidgets('UR screen: $name', (t) async {
      // A very tall view so lazy lists build (and the probe reads) every
      // row a user would scroll to, not just the first screen.
      t.view.physicalSize = const Size(1080, 2400 * 8);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      mockPlatform();
      await t.runAsync(() => bootAll(lang: 'ur'));
      await t.pumpWidget(probeApp());
      await settleFor(t, frames: 20);
      await step(t);
      final strings = visibleStrings(t);
      final leaks = latinLeaks(strings);
      report[name] = {'leaks': leaks, 'all': strings.toSet().toList()};
      final dir = Directionality.of(t.element(find.byType(Scaffold).last));
      expect(dir, TextDirection.rtl, reason: name);
      if (Platform.environment['L10N_REPORT'] == null) {
        expect(leaks, isEmpty, reason: '$name shows English: $leaks');
      }
      Get.find<SettingsService>();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }

  tearDownAll(() {
    final path = Platform.environment['L10N_REPORT'];
    if (path != null) {
      File(path)
          .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(report));
    }
  });
}
