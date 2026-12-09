import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'support/l10n_probe.dart';
import 'support/l10n_screens.dart';
import 'support/overflow_finder.dart';

/// Key screens rendered with the real bundled fonts (Nastaliq, Naskh,
/// Amiri Quran, Roboto, Material Icons) on a small phone (320×640 dp) and a
/// tablet (800×1280 dp), in English and Urdu. Each render must lay out
/// without overflow; Urdu screens must be right-to-left. With the
/// environment variable SCREENS_DIR set, every render is also written there
/// as a PNG for visual review.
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
  // Material Icons ship with the Flutter SDK.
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
    'surah-list',
    'surah-list/para',
    'surah-reader/1',
    'dua-list/famous',
    'dua-reader/8',
    'settings',
  ];
  const sizes = {'small': Size(320, 640), 'large': Size(800, 1280)};
  final all = {for (final (n, s) in screens()) n: s};
  final outDir = Platform.environment['SCREENS_DIR'];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    WidgetsApp.debugAllowBannerOverride = false;
    await _loadFonts();
  });

  for (final lang in const ['en', 'ur']) {
    for (final size in sizes.entries) {
      for (final name in screensToRender) {
        testWidgets('render $lang ${size.key}: $name', (t) async {
          t.view.physicalSize = size.value * 2;
          t.view.devicePixelRatio = 2.0;
          addTearDown(t.view.reset);
          mockPlatform();
          await t.runAsync(() => bootAll(lang: lang));
          await t.pumpWidget(
            RepaintBoundary(key: const Key('shot'), child: probeApp()),
          );
          await settleFor(t, frames: 20);
          await all[name]!(t);
          await settleFor(t, frames: 12);
          expect(findOverflows(t), isEmpty, reason: '$lang $name');
          // Urdu UI is right-to-left, English left-to-right.
          final scaffold = find.byType(Scaffold).last;
          expect(
            Directionality.of(t.element(scaffold)),
            lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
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
                '$outDir/${name.replaceAll('/', '_')}-${size.key}-$lang.png',
              );
              file.parent.createSync(recursive: true);
              file.writeAsBytesSync(bytes!.buffer.asUint8List());
            });
          }
          Get.closeAllSnackbars();
          await t.pump(const Duration(seconds: 1));
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 4));
        });
      }
    }
  }
}
