import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/l10n_probe.dart';
import 'support/l10n_screens.dart';
import 'support/overflow_finder.dart';

/// No overflow, in English and Urdu, on a small phone (320×640 dp) at
/// normal text size and at 1.3× text size. A RenderFlex overflow or any
/// other layout error is reported by the framework and fails the test.
void main() {
  const main = {
    'home',
    'home/hijri-adjust-sheet',
    'home/setup-card-no-location',
    'settings',
    'settings/dua-reading-sheet',
    'surah-list',
    'surah-reader/1',
    'surah-reader/reader-settings',
    'surah-reader/go-to-ayah',
    'quran-search',
    'quran-bookmarks/with-items',
    'duas-home',
    'dua-list/famous',
    'dua-list/ziyarat',
    'dua-reader/8',
    'dua-reader/23',
    'dua-reader/menu',
    'masumeen',
    'masum/0',
    'masum/12',
    'calendar',
    'calendar/day-dialog',
    'prayer-times',
    'prayer-times/permission-banner',
    'prayer-settings/alerts-on',
    'location-picker',
    'location-picker/coordinates-dialog',
    'qibla',
    'qibla/no-location',
    'tasbeeh/fatima',
    'tasbeeh/history',
    'tasbeeh/focus',
    'tasbeeh/custom-dialog',
    'library',
    'nahj',
    'nahj/item',
    'kafi/volumes-expanded',
    'kafi/chapter',
    'library-saved/with-items',
    // Redesign: paras, fonts, legal pages.
    'surah-list/para',
    'surah-reader/para-3',
    'surah-reader/para-30',
    'typography',
    'typography/max-sizes',
    'about',
    'privacy',
    'terms',
    'disclaimer',
    'contact',
  };
  final all = {for (final (n, s) in screens()) n: s};
  test('layout list names real screens', () {
    expect(main.where((n) => !all.containsKey(n)), isEmpty);
  });

  for (final lang in const ['en', 'ur']) {
    for (final scale in const [1.0, 1.3]) {
      for (final name in main.where(all.containsKey)) {
        testWidgets('$lang 320x640 text×$scale: $name', (t) async {
          t.view.physicalSize = const Size(640, 1280);
          t.view.devicePixelRatio = 2.0;
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          mockPlatform();
          await t.runAsync(() => bootAll(lang: lang));
          await t.pumpWidget(probeApp());
          await settleFor(t, frames: 20);
          await all[name]!(t);
          await settleFor(t, frames: 4);
          final o = findOverflows(t);
          if (o.isNotEmpty) debugPrint('OVERFLOW $lang $scale $name: $o');
          Get.closeAllSnackbars();
          await t.pump(const Duration(seconds: 1));
          await t.pump(const Duration(seconds: 1));
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 2));
        });
      }
    }
  }
}
