import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/main.dart' as app;

/// Shared by the v1.6 ads integration tests (run on an emulator with
/// Google's test ad units; see .github/workflows/v160-ads.yml). Each test
/// file runs on a fresh install, so the introduction always shows.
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

/// Every full-screen placement off, so a test only sees the ad it turns
/// on (a full-screen ad cannot be closed from Flutter).
Map<String, Object> fullScreenOff() => {
  RcKeys.appOpenSplash: 0,
  RcKeys.appOpenResume: 0,
  RcKeys.interOnboarding: 0,
  for (final n in AdScreens.byRoute.values) 'inter_$n': 0,
};

/// Walks through the introduction (when it shows) and taps Get started.
Future<void> finishOnboarding(WidgetTester t) async {
  if (find.byKey(const Key('onboarding')).evaluate().isEmpty) return;
  for (var i = 1; i < 7; i++) {
    final next = find.byKey(const Key('onboarding-next'));
    if (next.evaluate().isEmpty) break;
    await t.tap(next);
    await wait(t, 700);
  }
  await t.tap(find.byKey(const Key('onboarding-start')));
}

/// Starts the real app with [startup] switches, walks past the
/// introduction, and waits for consent + the Mobile Ads SDK.
Future<AdsService> launchWithAds(
  WidgetTester t, {
  Map<String, Object>? startup,
}) async {
  RemoteConfigService.debugStartupOverrides = startup ?? fullScreenOff();
  app.main();
  await wait(t, 9000);
  await finishOnboarding(t);
  await wait(t, 2500);
  final ads = Get.find<AdsService>();
  expect(await waitFor(t, () => ads.ready.value), isTrue, reason: 'SDK ready');
  return ads;
}
