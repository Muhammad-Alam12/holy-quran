import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/core/widgets/ad_slots.dart';

import 'ads_support.dart';

/// v1.6: every banner and native placement loads a (test) ad and turns off
/// on its own key, all turns every one off, and Donate now follows
/// donate_enabled.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'banners, native ads, every switch, all, donate',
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
        RcKeys.homeBanner,
        RcKeys.quranBanner,
        RcKeys.duasBanner,
        RcKeys.homeNative,
        RcKeys.duasNative,
        RcKeys.prayerBanner,
        RcKeys.tasbeehBanner,
        for (final n in AdScreens.names) '${n}_banner',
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
      await checkOnOff(RcKeys.homeBanner, () => tab(0));
      await checkOnOff(RcKeys.homeNative, scrollToSponsored);
      await checkOnOff(RcKeys.quranBanner, () => tab(1));
      await checkOnOff(RcKeys.duasBanner, () => tab(2));
      await checkOnOff(RcKeys.duasNative, scrollToSponsored);
      await checkOnOff(RcKeys.prayerBanner, () => tab(3));
      await checkOnOff(RcKeys.tasbeehBanner, () => tab(4));
      await tab(0);

      // ---- banner_<screen> on pushed screens.
      Future<void> Function() push(String route) => () async {
        Get.toNamed(route);
        await wait(t, 2000);
      };
      for (final (route, key) in [
        (AppRoutes.calendar, 'calendar_banner'),
        (AppRoutes.masumeen, 'masumeen_banner'),
        (AppRoutes.library, 'library_banner'),
        (AppRoutes.amal, 'amal_banner'),
        (AppRoutes.alarms, 'alarms_banner'),
      ]) {
        await checkOnOff(key, push(route));
        Get.back();
        await wait(t, 1200);
      }

      // ---- A screen whose banner is off shows none.
      only(null);
      Get.toNamed(AppRoutes.calendar);
      await wait(t, 3000);
      expect(adWidgets.evaluate(), isEmpty, reason: 'calendar_banner = 0');
      Get.back();
      await wait(t, 1200);

      // ---- all: every placement on, then all = 0.
      for (final k in inline) {
        rc.debugSet(k, 1);
      }
      expect(await adShows(), isTrue, reason: 'all on');
      rc.debugSet(RcKeys.allAds, 0);
      expect(await noAd(), isTrue, reason: 'all = 0');
      for (final k in inline) {
        expect(ads.isOn(k, AdFormat.banner), isFalse, reason: '$k off');
      }
      expect(ads.isOn(RcKeys.splashAppOpen, AdFormat.appOpen), isFalse);
      expect(ads.isOn('dua_reader_inter', AdFormat.inter), isFalse);
      rc.debugSet(RcKeys.allAds, 1);
      expect(await adShows(), isTrue, reason: 'allads = 1 again');
      // `all` is the second master switch.
      rc.debugSet(RcKeys.all, 0);
      expect(await noAd(), isTrue, reason: 'all = 0');
      rc.debugSet(RcKeys.all, 1);
      expect(await adShows(), isTrue, reason: 'all = 1 again');
      // A format switch turns its placements off: banner = 0.
      rc.debugSet(RcKeys.banner, 0);
      expect(ads.isOn(RcKeys.homeBanner, AdFormat.banner), isFalse);
      rc.debugSet(RcKeys.banner, 1);

      // ---- exit_inter: the "Exit app?" dialog with a native ad.
      expect(ExitPrompt.enabled, isTrue, reason: 'exit_inter = 1');
      Get.dialog<bool>(const ExitAppDialog());
      await wait(t, 1000);
      expect(find.byKey(const Key('exit-dialog')), findsOneWidget);
      expect(
        await waitFor(t, () => find.text('Sponsored').evaluate().isNotEmpty),
        isTrue,
        reason: 'native ad in the exit dialog',
      );
      Get.back(result: false);
      await wait(t, 800);
      rc.debugSet(RcKeys.exitInter, 0);
      expect(ExitPrompt.enabled, isFalse, reason: 'exit_inter = 0');
      rc.debugSet(RcKeys.exitInter, 1);

      // ---- rewarded_support follows rewarded / its own key.
      expect(ads.rewardedOn, isTrue);
      rc.debugSet(RcKeys.rewarded, 0);
      expect(ads.rewardedOn, isFalse, reason: 'rewarded = 0');
      rc.debugSet(RcKeys.rewarded, 1);
      rc.debugSet(RcKeys.rewardedSupport, 0);
      expect(ads.rewardedOn, isFalse, reason: 'rewarded_support = 0');
      rc.debugSet(RcKeys.rewardedSupport, 1);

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
