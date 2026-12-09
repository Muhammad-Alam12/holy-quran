import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/main.dart' as app;

/// Shared by the v1.6 ads integration tests (run on an emulator with
/// Google's test ad units; see .github/workflows/v160-ads.yml).
Future<void> wait(WidgetTester t, [int ms = 1500]) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Waits until [done] is true, up to [seconds].
Future<bool> waitFor(
  WidgetTester t,
  bool Function() done, {
  int seconds = 45,
}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    if (done()) return true;
    await t.pump(const Duration(milliseconds: 250));
  }
  return done();
}

/// Starts the real app, walks past the introduction when it shows, and
/// waits for consent + the Mobile Ads SDK.
Future<AdsService> launchWithAds(WidgetTester t) async {
  app.main();
  await wait(t, 6000);
  if (find.byKey(const Key('onboarding')).evaluate().isNotEmpty) {
    for (var i = 1; i < 7; i++) {
      await t.tap(find.byKey(const Key('onboarding-next')));
      await wait(t, 700);
    }
    await t.tap(find.byKey(const Key('onboarding-start')));
    await wait(t, 2500);
  }
  final ads = Get.find<AdsService>();
  expect(await waitFor(t, () => ads.ready.value), isTrue, reason: 'SDK ready');
  return ads;
}
