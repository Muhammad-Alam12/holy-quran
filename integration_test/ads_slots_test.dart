import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';

import 'ads_support.dart';

/// v1.6: every banner and native placement loads a (test) ad and turns off
/// on its own key, all_ads turns every one off, and Donate now follows
/// donate_enabled.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'banners, native ads, every switch, all_ads, donate',
    timeout: const Timeout(Duration(minutes: 15)),
    (t) async {
      final ads = await launchWithAds(t);
      final rc = Get.find<RemoteConfigService>();
      final adWidgets = find.byType(AdWidget);
      Future<bool> adShows() =>
          waitFor(t, () => adWidgets.evaluate().isNotEmpty);
      Future<bool> noAd() =>
          waitFor(t, () => adWidgets.evaluate().isEmpty, seconds: 10);

      final inline = <String>[
        RcKeys.bannerHome,
        RcKeys.bannerQuran,
        RcKeys.bannerDuas,
        RcKeys.nativeHome,
        RcKeys.nativeDuas,
        'banner_prayer',
        'banner_tasbeeh',
        for (final n in AdScreens.byRoute.values) 'banner_$n',
      ];
      // One placement on at a time, so each check is about that one.
      void only(String? key) {
        for (final k in inline) {
          rc.debugSet(k, k == key ? 1 : 0);
        }
      }

      Future<void> checkOnOff(String key, Future<void> Function() open) async {
        only(key);
        await open();
        expect(await adShows(), isTrue, reason: '$key shows');
        rc.debugSet(key, 0);
        expect(await noAd(), isTrue, reason: '$key = 0 hides it');
      }

      final tabs = find.byType(NavigationDestination);
      Future<void> tab(int i) async {
        await t.tap(tabs.at(i));
        await wait(t, 1500);
      }

      Future<void> scrollToSponsored() => t
          .scrollUntilVisible(
            find.text('Sponsored'),
            400,
            scrollable: find.byType(Scrollable).first,
            maxScrolls: 40,
          )
          .catchError((_) {});

      // ---- Home tabs.
      await checkOnOff(RcKeys.bannerHome, () => tab(0));
      await checkOnOff(RcKeys.nativeHome, scrollToSponsored);
      await checkOnOff(RcKeys.bannerQuran, () => tab(1));
      await checkOnOff(RcKeys.bannerDuas, () => tab(2));
      await checkOnOff(RcKeys.nativeDuas, scrollToSponsored);
      await checkOnOff('banner_prayer', () => tab(3));
      await checkOnOff('banner_tasbeeh', () => tab(4));
      await tab(0);

      // ---- banner_<screen> on pushed screens.
      Future<void> Function() push(String route) => () async {
        Get.toNamed(route);
        await wait(t, 2000);
      };
      for (final (route, key) in [
        (AppRoutes.calendar, 'banner_calendar'),
        (AppRoutes.masumeen, 'banner_masumeen'),
        (AppRoutes.library, 'banner_library'),
        (AppRoutes.amal, 'banner_amal'),
        (AppRoutes.alarms, 'banner_alarms'),
      ]) {
        await checkOnOff(key, push(route));
        Get.back();
        await wait(t, 1200);
      }

      // ---- A screen whose banner is off shows none.
      only(null);
      Get.toNamed(AppRoutes.calendar);
      await wait(t, 3000);
      expect(adWidgets.evaluate(), isEmpty, reason: 'banner_calendar = 0');
      Get.back();
      await wait(t, 1200);

      // ---- all_ads: every placement on, then all_ads = 0.
      for (final k in inline) {
        rc.debugSet(k, 1);
      }
      expect(await adShows(), isTrue, reason: 'all on');
      rc.debugSet(RcKeys.allAds, 0);
      expect(await noAd(), isTrue, reason: 'all_ads = 0');
      for (final k in inline) {
        expect(ads.isOn(k, AdFormat.banner), isFalse, reason: '$k off');
      }
      expect(ads.isOn(RcKeys.appOpenSplash, AdFormat.appOpen), isFalse);
      expect(ads.isOn('inter_dua_reader', AdFormat.inter), isFalse);
      rc.debugSet(RcKeys.allAds, 1);
      expect(await adShows(), isTrue, reason: 'all_ads = 1 again');

      // ---- Donate now follows its switch.
      only(null);
      expect(find.byKey(const Key('donate-card')), findsNothing);
      rc.debugSet(RcKeys.donateEnabled, 1);
      await t.scrollUntilVisible(
        find.byKey(const Key('donate-card')),
        500,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 60,
      );
      expect(find.byKey(const Key('donate-card')), findsOneWidget);
      expect(find.text('Donate now'), findsOneWidget);
      rc.debugSet(RcKeys.donateEnabled, 0);
      await wait(t, 800);
      expect(find.byKey(const Key('donate-card')), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
