import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/main.dart' as app;

import 'ads_support.dart';

/// v1.6: banner_onboarding under the introduction (and off with its key),
/// then inter_onboarding as the introduction finishes. Ends with the ad on
/// screen.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'banner_onboarding + inter_onboarding',
    timeout: const Timeout(Duration(minutes: 6)),
    (t) async {
      RemoteConfigService.debugStartupOverrides = {
        ...fullScreenOff(),
        RcKeys.bannerOnboarding: 1,
        RcKeys.interOnboarding: 1,
      };
      app.main();
      await wait(t, 6000);
      expect(find.byKey(const Key('onboarding')), findsOneWidget);
      final ads = Get.find<AdsService>();
      expect(await waitFor(t, () => ads.ready.value), isTrue);
      final adWidgets = find.byType(AdWidget);
      expect(
        await waitFor(t, () => adWidgets.evaluate().isNotEmpty),
        isTrue,
        reason: 'banner_onboarding shows',
      );
      final rc = Get.find<RemoteConfigService>();
      rc.debugSet(RcKeys.bannerOnboarding, 0);
      expect(
        await waitFor(t, () => adWidgets.evaluate().isEmpty, seconds: 10),
        isTrue,
        reason: 'banner_onboarding = 0 hides it',
      );
      expect(await waitFor(t, () => ads.interstitialLoaded), isTrue);
      await finishOnboarding(t);
      expect(
        await waitFor(t, () => ads.interstitialsShown == 1, seconds: 15),
        isTrue,
        reason: 'inter_onboarding shown',
      );
    },
  );
}
