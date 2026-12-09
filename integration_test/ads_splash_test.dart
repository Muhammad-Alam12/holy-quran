import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/main.dart' as app;

import 'ads_support.dart';

/// v1.6: splash_app_open shows as the splash ends (fresh install, test
/// units). Ends with the ad on screen.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('splash_app_open', timeout: const Timeout(Duration(minutes: 5)), (
    t,
  ) async {
    RemoteConfigService.debugStartupOverrides = {
      ...fullScreenOff(),
      RcKeys.splashAppOpen: 1,
      // Give a cold emulator time for consent + SDK + the ad.
      RcKeys.splashAdWaitSeconds: 10,
    };
    app.main();
    final ads = await () async {
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 250));
        if (Get.isRegistered<AdsService>()) return Get.find<AdsService>();
      }
      return Get.find<AdsService>();
    }();
    expect(
      await waitFor(t, () => ads.appOpensShown == 1, seconds: 40),
      isTrue,
      reason: 'splash_app_open shown',
    );
    // The splash is still under the ad: it moves on only once closed.
    expect(find.byKey(const Key('splash')), findsOneWidget);
  });
}
