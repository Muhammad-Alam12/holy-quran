import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/core/services/settings_service.dart';

import 'support/l10n_probe.dart';
import 'support/l10n_screens.dart';

/// Opens every screen, sheet, dialog, menu and snackbar with the Urdu UI
/// and fails on any visible Latin text that is not user content, a unit or
/// a reference. Set L10N_REPORT=path to also write what each screen showed.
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
      // Let snackbars finish their animation before the tree goes away.
      Get.closeAllSnackbars();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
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
