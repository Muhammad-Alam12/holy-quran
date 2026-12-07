import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/core/services/settings_service.dart';

import 'support/l10n_probe.dart';
import 'support/l10n_screens.dart';
import 'support/overflow_finder.dart';

/// Redesigned screens on a small phone (320×640 dp) at 1.3× text size, in
/// English and Urdu, light and dark theme, with the default font sizes and
/// with every font size at its maximum (and the widest fonts). A RenderFlex
/// overflow or any other layout error fails the test.
void main() {
  const redesigned = {
    'home',
    'settings',
    'typography',
    'surah-list',
    'surah-list/para',
    'surah-reader/1',
    'surah-reader/para-3',
    'surah-reader/reader-settings',
    'settings/dua-reading-sheet',
    'dua-reader/8',
    'prayer-settings/alerts-on',
    'about',
    'privacy',
    'terms',
    'disclaimer',
    'contact',
  };
  final all = {for (final (n, s) in screens()) n: s};
  test('redesign list names real screens', () {
    expect(redesigned.where((n) => !all.containsKey(n)), isEmpty);
  });

  Future<void> largest() async {
    final s = Get.find<SettingsService>();
    await s.setUrduFont('Gulzar');
    await s.setEnglishFont('Merriweather');
    await s.setQuranFont('ScheherazadeNew');
    await s.setUrduFontSize(SettingsService.maxUrduSize);
    await s.setTranslationFontSize(SettingsService.maxTranslationSize);
    await s.setArabicFontSize(SettingsService.maxArabicSize);
  }

  for (final lang in const ['en', 'ur']) {
    for (final dark in const [false, true]) {
      for (final big in const [false, true]) {
        for (final name in redesigned) {
          final label =
              '$lang ${dark ? 'dark' : 'light'} ${big ? 'max fonts' : 'default fonts'}';
          testWidgets('$label 320x640 text×1.3: $name', (t) async {
            t.view.physicalSize = const Size(640, 1280);
            t.view.devicePixelRatio = 2.0;
            t.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(t.view.reset);
            addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
            mockPlatform();
            await t.runAsync(() => bootAll(lang: lang));
            if (big) await t.runAsync(largest);
            await t.pumpWidget(probeApp(dark: dark));
            await settleFor(t, frames: 20);
            await all[name]!(t);
            await settleFor(t, frames: 4);
            final o = findOverflows(t);
            expect(o, isEmpty, reason: '$label $name: $o');
            Get.closeAllSnackbars();
            await t.pump(const Duration(seconds: 1));
            await t.pump(const Duration(seconds: 1));
            await t.pumpWidget(const SizedBox());
            await t.pump(const Duration(seconds: 4));
          });
        }
      }
    }
  }
}
