import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';

import 'ads_support.dart';

/// v1.6: the interstitial appears only when leaving a reader, respects
/// interstitial_every_n, and never when its switch is off. Ends with the
/// ad on screen (a full-screen ad cannot be closed from Flutter).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'interstitial after reader exits',
    timeout: const Timeout(Duration(minutes: 8)),
    (t) async {
      final ads = await launchWithAds(t);
      final rc = Get.find<RemoteConfigService>();
      final duaId = Get.find<DuasController>().all.first.id;

      Future<void> openAndCloseReader() async {
        Get.toNamed(AppRoutes.duaReader, arguments: {'id': duaId});
        await wait(t, 1500);
        Get.back();
        await wait(t, 1200);
      }

      // Switch off: no interstitial, however many exits.
      rc.debugSet(RcKeys.adInterstitial, false);
      for (var i = 0; i < 3; i++) {
        await openAndCloseReader();
      }
      expect(ads.interstitialsShown, 0, reason: 'switch off');

      // Switch on, every 2nd exit.
      rc.debugSet(RcKeys.interstitialEveryN, 2);
      rc.debugSet(RcKeys.adInterstitial, true);
      expect(await waitFor(t, () => ads.interstitialLoaded), isTrue);
      await openAndCloseReader(); // exit 1 of 2: nothing
      await wait(t, 1500);
      expect(ads.interstitialsShown, 0, reason: 'frequency cap');
      // Exit 2: shown. The Quran reader counts the same as the dua reader.
      Get.toNamed(AppRoutes.surahReader, arguments: {'surahId': 1});
      await wait(t, 2000);
      Get.back();
      expect(
        await waitFor(t, () => ads.interstitialsShown == 1, seconds: 15),
        isTrue,
        reason: 'interstitial shown on 2nd exit',
      );
    },
  );
}
