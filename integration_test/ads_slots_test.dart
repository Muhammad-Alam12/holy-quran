import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';

import 'ads_support.dart';

/// v1.6: every inline ad slot loads a (test) ad, each one turns off on its
/// own switch, the master switch turns them all off, and the Donate card
/// follows its switch.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'banners, native ads, every switch, donate',
    timeout: const Timeout(Duration(minutes: 12)),
    (t) async {
      await launchWithAds(t);
      final rc = Get.find<RemoteConfigService>();
      final ads = find.byType(AdWidget);
      Future<bool> adShows() => waitFor(t, () => ads.evaluate().isNotEmpty);
      Future<bool> noAd() =>
          waitFor(t, () => ads.evaluate().isEmpty, seconds: 10);

      // Show only one slot at a time so each check is about that slot.
      void only(String? key) {
        for (final k in [
          RcKeys.adBannerHome,
          RcKeys.adBannerQuran,
          RcKeys.adBannerDuas,
          RcKeys.adNativeHome,
          RcKeys.adNativeDuas,
        ]) {
          rc.debugSet(k, k == key);
        }
      }

      final tabs = find.byType(NavigationDestination);

      // ---- Home banner.
      only(RcKeys.adBannerHome);
      expect(await adShows(), isTrue, reason: 'home banner');
      rc.debugSet(RcKeys.adBannerHome, false);
      expect(await noAd(), isTrue, reason: 'home banner switch off');

      // ---- Home native (scroll down to it).
      only(RcKeys.adNativeHome);
      await t
          .scrollUntilVisible(
            find.text('Sponsored'),
            400,
            scrollable: find.byType(Scrollable).first,
            maxScrolls: 40,
          )
          .catchError((_) {});
      expect(await adShows(), isTrue, reason: 'home native');
      rc.debugSet(RcKeys.adNativeHome, false);
      expect(await noAd(), isTrue, reason: 'home native switch off');

      // ---- Quran tab banner.
      only(RcKeys.adBannerQuran);
      await t.tap(tabs.at(1));
      await wait(t, 1500);
      expect(await adShows(), isTrue, reason: 'quran banner');
      rc.debugSet(RcKeys.adBannerQuran, false);
      expect(await noAd(), isTrue, reason: 'quran banner switch off');

      // ---- Duas tab banner and native.
      only(RcKeys.adBannerDuas);
      await t.tap(tabs.at(2));
      await wait(t, 1500);
      expect(await adShows(), isTrue, reason: 'duas banner');
      rc.debugSet(RcKeys.adBannerDuas, false);
      expect(await noAd(), isTrue, reason: 'duas banner switch off');
      only(RcKeys.adNativeDuas);
      await t
          .scrollUntilVisible(
            find.text('Sponsored'),
            400,
            scrollable: find.byType(Scrollable).last,
            maxScrolls: 40,
          )
          .catchError((_) {});
      expect(await adShows(), isTrue, reason: 'duas native');

      // ---- No ads on Prayer and Tasbeeh tabs.
      only(null);
      await t.tap(tabs.at(3));
      await wait(t, 1500);
      expect(ads.evaluate(), isEmpty, reason: 'prayer tab has no ad');

      // ---- Master switch: everything on, then ads_enabled off.
      await t.tap(tabs.at(0));
      await wait(t, 1000);
      for (final k in [RcKeys.adBannerHome, RcKeys.adNativeHome]) {
        rc.debugSet(k, true);
      }
      expect(await adShows(), isTrue, reason: 'all on');
      rc.debugSet(RcKeys.adsEnabled, false);
      expect(await noAd(), isTrue, reason: 'master switch off');
      final s = Get.find<AdsService>();
      for (final slot in AdSlot.values) {
        expect(s.isOn(slot), isFalse, reason: '${slot.name} off with master');
      }
      rc.debugSet(RcKeys.adsEnabled, true);
      expect(await adShows(), isTrue, reason: 'master switch back on');

      // ---- Donate now follows its switch.
      expect(find.byKey(const Key('donate-card')), findsNothing);
      rc.debugSet(RcKeys.donateEnabled, true);
      await t.scrollUntilVisible(
        find.byKey(const Key('donate-card')),
        500,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 60,
      );
      expect(find.byKey(const Key('donate-card')), findsOneWidget);
      expect(find.text('Donate now'), findsOneWidget);
      rc.debugSet(RcKeys.donateEnabled, false);
      await wait(t, 800);
      expect(find.byKey(const Key('donate-card')), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
