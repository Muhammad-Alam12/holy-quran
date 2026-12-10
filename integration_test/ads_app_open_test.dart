import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';

import 'ads_support.dart';

/// v1.6: resume_app_open shows when the user returns to the app, not after
/// the app sent them to their e-mail (Donate / Contact), and not while its
/// key is 0. Ends with the ad on screen.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'resume_app_open on return',
    timeout: const Timeout(Duration(minutes: 6)),
    (t) async {
      final ads = await launchWithAds(t);
      final rc = Get.find<RemoteConfigService>();

      ads.debugOnAppForeground();
      await wait(t, 3000);
      expect(ads.appOpensShown, 0, reason: 'resume_app_open = 0');

      // v1.7.0: app_open_skip_first_launch (default 1) keeps resume ads
      // out of the very first session after install.
      rc.debugSet(RcKeys.resumeAppOpen, 1);
      if (ads.firstLaunch) {
        expect(await waitFor(t, () => ads.appOpenLoaded), isTrue);
        ads.debugOnAppForeground();
        await wait(t, 3000);
        expect(ads.appOpensShown, 0, reason: 'first launch: no resume ad');
      }
      rc.debugSet(RcKeys.appOpenSkipFirstLaunch, 0);
      expect(await waitFor(t, () => ads.appOpenLoaded), isTrue);
      ads.suppressAppOpen();
      ads.debugOnAppForeground();
      await wait(t, 3000);
      expect(ads.appOpensShown, 0, reason: 'back from e-mail: no ad');

      ads.debugOnAppForeground();
      expect(
        await waitFor(t, () => ads.appOpensShown == 1, seconds: 15),
        isTrue,
        reason: 'resume_app_open shown',
      );
    },
  );
}
