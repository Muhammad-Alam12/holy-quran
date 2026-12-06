import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Step;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/features/prayer/prayer_pages.dart';

import 'support/l10n_probe.dart';
import 'support/l10n_screens.dart';
import 'support/overflow_finder.dart';

/// v1.3.0 redesign review: the main screens rendered with the real bundled
/// fonts at 360×800 dp in English (light), English (dark) and Urdu (RTL).
/// Each render must lay out without overflow and in the right direction.
/// With V130_SCREENS_DIR set, every render is written there as a PNG.
Future<void> _loadFonts() async {
  final manifest = <String, List<String>>{
    'AmiriQuran': ['assets/fonts/AmiriQuran-Regular.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'NotoNaskhArabic': ['assets/fonts/NotoNaskhArabic.ttf'],
    'NotoNastaliqUrdu': ['assets/fonts/NotoNastaliqUrdu.ttf'],
    'Roboto': [
      'assets/fonts/Roboto-Regular.ttf',
      'assets/fonts/Roboto-Bold.ttf',
    ],
  };
  for (final e in manifest.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
      );
    }
    await loader.load();
  }
  final root =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable)
          .parent
          .parent
          .parent
          .parent
          .parent
          .parent
          .path;
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  const screensToRender = [
    'home',
    'home/sections',
    'surah-list',
    'surah-reader/1',
    'duas-home',
    'dua-reader/8',
    'prayer-times',
    'prayer-settings',
    'settings',
    // v1.3.0 features
    'prayer-settings/adhan-sound',
    'alarms/list',
    'alarm-editor/new',
    'alarm-editor/edit',
    'amal-months',
    'amal-month/7',
    'amal-entry/amal.07.raghaib',
    'by-masum',
    'by-masum/husayn',
  ];
  const variants = [('en', false), ('en', true), ('ur', false)];
  const size = Size(360, 800);
  final all = <String, Step>{
    for (final (n, s) in screens()) n: s,
    // The dashboard below the fold: the section grids.
    'home/sections': (t) async {
      await t.drag(find.byType(ListView).first, const Offset(0, -900));
      await settleFor(t, frames: 12);
    },
    // Prayer settings scrolled to the adhan / alert sound choice.
    'prayer-settings/adhan-sound': (t) async {
      fakeNotifications(allowed: true, exact: true);
      Get.to(() => const PrayerSettingsPage());
      await settleFor(t);
      await t.scrollUntilVisible(
        find.text('Adhan / alert sound'.tr),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      // Bring the sound heading to the top so the choices show below it.
      await t.ensureVisible(find.text('Adhan / alert sound'.tr));
      await settleFor(t, frames: 12);
    },
  };
  final outDir = Platform.environment['V130_SCREENS_DIR'];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    WidgetsApp.debugAllowBannerOverride = false;
    await _loadFonts();
  });

  for (final (lang, dark) in variants) {
    final variant = '$lang-${dark ? 'dark' : 'light'}';
    for (final name in screensToRender) {
      testWidgets('v1.3.0 render $variant: $name', (t) async {
        t.view.physicalSize = size * 2;
        t.view.devicePixelRatio = 2.0;
        addTearDown(t.view.reset);
        // Draw real (blurred) shadows so the PNGs show the design as on a
        // phone; restored before the test ends.
        debugDisableShadows = false;
        mockPlatform();
        await t.runAsync(() => bootAll(lang: lang));
        await t.pumpWidget(
          RepaintBoundary(
            key: const Key('shot'),
            child: probeApp(dark: dark),
          ),
        );
        await settleFor(t, frames: 20);
        await all[name]!(t);
        await settleFor(t, frames: 16);
        expect(findOverflows(t), isEmpty, reason: '$variant $name');
        final scaffold = find.byType(Scaffold).last;
        expect(
          Directionality.of(t.element(scaffold)),
          lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
        );
        expect(
          Theme.of(t.element(scaffold)).brightness,
          dark ? Brightness.dark : Brightness.light,
        );
        if (outDir != null) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const Key('shot')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2.0);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File(
              '$outDir/${name.replaceAll('/', '_')}-$variant.png',
            );
            file.parent.createSync(recursive: true);
            file.writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }
        Get.closeAllSnackbars();
        await t.pump(const Duration(seconds: 1));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 4));
        debugDisableShadows = true;
      });
    }
  }
}
