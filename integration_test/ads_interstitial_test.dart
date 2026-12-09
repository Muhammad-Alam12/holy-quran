import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';

import 'ads_support.dart';

/// v1.6: <screen>_inter shows only when leaving that screen with its key
/// on, respects interstitial_interval, and never with the key off. Ends with the
/// ad on screen (a full-screen ad cannot be closed from Flutter).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    '<screen>_inter on screen exit',
    timeout: const Timeout(Duration(minutes: 8)),
    (t) async {
      final ads = await launchWithAds(t);
      final rc = Get.find<RemoteConfigService>();
      final duaId = Get.find<DuasController>().all.first.id;

      Future<void> openAndClose(String route, [Object? args]) async {
        Get.toNamed(route, arguments: args);
        await wait(t, 1800);
        Get.back();
        await wait(t, 1500);
      }

      // Every inter_ key 0 (launch default here): nothing, however many exits.
      await openAndClose(AppRoutes.duaReader, {'id': duaId});
      await openAndClose(AppRoutes.calendar);
      await openAndClose(AppRoutes.masumeen);
      expect(ads.interstitialsShown, 0, reason: 'keys off');

      // calendar_inter on, every 2nd exit; dua_reader_inter stays off.
      rc.debugSet(RcKeys.interstitialInterval, 2);
      rc.debugSet('calendar_inter', 1);
      expect(await waitFor(t, () => ads.interstitialLoaded), isTrue);
      await openAndClose(AppRoutes.duaReader, {'id': duaId});
      await wait(t, 1500);
      expect(ads.interstitialsShown, 0, reason: 'dua_reader_inter = 0');
      await openAndClose(AppRoutes.calendar); // exit 1 of 2
      await wait(t, 1500);
      expect(ads.interstitialsShown, 0, reason: 'interstitial_interval = 2');
      Get.toNamed(AppRoutes.calendar);
      await wait(t, 2000);
      Get.back(); // exit 2: shown
      expect(
        await waitFor(t, () => ads.interstitialsShown == 1, seconds: 15),
        isTrue,
        reason: 'calendar_inter shown on 2nd exit',
      );
    },
  );
}
