import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';

/// v1.6.0: the single `ads` Remote Config JSON.
void main() {
  RemoteConfigService rc0({String? ads, String? appConfig}) {
    final rc = RemoteConfigService();
    rc.debugSetJson(ads: ads, appConfig: appConfig);
    return rc;
  }

  group('ads.json', () {
    final file = jsonDecode(
      File('firebase/ads.json').readAsStringSync(),
    ) as Map<String, dynamic>;

    test('equals the in-app defaults, in the same order', () {
      expect(file.keys.toList(), AdsDefaults.values.keys.toList());
      expect(file, AdsDefaults.values);
    });

    test('globals first, exactly the developer\'s keys', () {
      expect(file.keys.take(11).toList(), [
        'all',
        'allads',
        'banner',
        'interstitial',
        'native',
        'app_open',
        'rewarded',
        'interstitial_interval',
        'app_open_interval',
        'banner_refresh',
        'test_mode',
      ]);
      expect(file['interstitial_interval'], 3);
      expect(file['app_open_interval'], 30);
      expect(file['banner_refresh'], 60);
      expect(file['test_mode'], 0);
    });

    test('every placement listed and on', () {
      for (final k in [
        'splash_app_open',
        'splash_inter',
        'resume_app_open',
        'onboarding_banner',
        'onboarding_inter',
        'home_banner',
        'home_native',
        'exit_inter',
        'duas_native',
        'rewarded_support',
        for (final n in AdScreens.names)
          if (n != 'onboarding') ...['${n}_banner', '${n}_inter'],
      ]) {
        final off = k == 'splash_inter' ||
            AdsDefaults.readerBannersOff.any((n) => k == '${n}_banner');
        expect(file[k], off ? 0 : 1, reason: k);
      }
      expect(AdScreens.names.where((n) => n != 'onboarding').length, 28);
      final placements = file.entries.skip(11);
      expect(placements.where((e) => e.value == 0).length, 6);
    });

    test('the Firebase template default is the same JSON', () {
      final t = jsonDecode(
        File('firebase/remoteconfig.template.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final ads = t['parameters']['ads'];
      expect(ads['valueType'], 'JSON');
      expect(jsonDecode(ads['defaultValue']['value'] as String), file);
      final cfg = jsonDecode(
        t['parameters']['app_config']['defaultValue']['value'] as String,
      );
      expect(cfg['donate_enabled'], 0);
      // No ad switch is left in app_config (unit IDs only).
      expect((cfg as Map).keys.where(AdsDefaults.values.containsKey), isEmpty);
    });
  });

  group('parsing', () {
    test('valid JSON object', () {
      expect(RemoteConfigService.parseJson('{"all":0,"banner":1}'), {
        'all': 0,
        'banner': 1,
      });
    });

    test('a typo or a non-object keeps the defaults', () {
      expect(RemoteConfigService.parseJson('{"all":0,'), isEmpty);
      expect(RemoteConfigService.parseJson('[1,2]'), isEmpty);
      expect(RemoteConfigService.parseJson('   '), isEmpty);
      final rc = rc0(ads: '{oops');
      expect(rc.adsMasterOn, isTrue);
      expect(rc.placementOn('home_banner', 'banner'), isTrue);
    });

    test('1/0, true/false and "on"/"off" all work', () {
      final rc = rc0(ads: '{"home_banner":"off","quran_banner":true}');
      expect(rc.switchOn('home_banner'), isFalse);
      expect(rc.switchOn('quran_banner'), isTrue);
    });
  });

  group('switches', () {
    test('defaults: every placement on', () {
      final rc = rc0();
      expect(rc.adsMasterOn, isTrue);
      expect(rc.placementOn('qibla_inter', 'interstitial'), isTrue);
      expect(rc.placementOn('rewarded_support', 'rewarded'), isTrue);
    });

    test('all = 0 or allads = 0 turns every placement off', () {
      for (final master in ['all', 'allads']) {
        final rc = rc0(ads: '{"$master":0}');
        expect(rc.adsMasterOn, isFalse, reason: master);
        expect(rc.placementOn('home_banner', 'banner'), isFalse);
        expect(rc.placementOn('splash_app_open', 'app_open'), isFalse);
        expect(rc.placementOn('rewarded_support', 'rewarded'), isFalse);
      }
    });

    test('a format switch turns only its format off', () {
      final rc = rc0(ads: '{"banner":0}');
      expect(rc.placementOn('home_banner', 'banner'), isFalse);
      expect(rc.placementOn('home_native', 'native'), isTrue);
      expect(rc.placementOn('qibla_inter', 'interstitial'), isTrue);
    });

    test('a placement key turns only itself off', () {
      final rc = rc0(ads: '{"calendar_banner":0}');
      expect(rc.placementOn('calendar_banner', 'banner'), isFalse);
      expect(rc.placementOn('qibla_banner', 'banner'), isTrue);
    });

    test('old names still work as aliases', () {
      expect(rc0(ads: '{"all_ads":0}').adsMasterOn, isFalse);
      expect(
        rc0(ads: '{"banner_home":0}').placementOn('home_banner', 'banner'),
        isFalse,
      );
      expect(
        rc0(appConfig: '{"inter_onboarding":0}')
            .placementOn('onboarding_inter', 'interstitial'),
        isFalse,
      );
      expect(
        rc0(ads: '{"splash_inter":0}').switchOn('splash_app_open'),
        isTrue,
      );
      expect(rc0(ads: '{"inter_every_n":5}').interstitialInterval, 5);
    });

    test('a test override wins', () {
      final rc = rc0(ads: '{"home_banner":0}');
      rc.debugSet('home_banner', 1);
      expect(rc.switchOn('home_banner'), isTrue);
    });
  });

  group('numbers', () {
    test('interstitial_interval: default 3, at least 1', () {
      expect(rc0().interstitialInterval, 3);
      expect(rc0(ads: '{"interstitial_interval":0}').interstitialInterval, 1);
      expect(rc0(ads: '{"interstitial_interval":4}').interstitialInterval, 4);
    });

    test('app_open_interval is in seconds', () {
      expect(rc0().appOpenInterval, const Duration(seconds: 30));
      expect(
        rc0(ads: '{"app_open_interval":90}').appOpenInterval,
        const Duration(seconds: 90),
      );
      expect(
        rc0(ads: '{"app_open_interval":-5}').appOpenInterval,
        Duration.zero,
      );
    });

    test('banner_refresh: 0 = none, otherwise at least 30', () {
      expect(AdsDefaults.bannerRefreshSeconds(0), 0);
      expect(AdsDefaults.bannerRefreshSeconds(-1), 0);
      expect(AdsDefaults.bannerRefreshSeconds(10), 30);
      expect(AdsDefaults.bannerRefreshSeconds(30), 30);
      expect(AdsDefaults.bannerRefreshSeconds(120), 120);
      expect(rc0().bannerRefreshSeconds, 60);
      expect(rc0(ads: '{"banner_refresh":5}').bannerRefreshSeconds, 30);
    });

    test('test_mode', () {
      expect(rc0().testMode, isFalse);
      expect(rc0(ads: '{"test_mode":1}').testMode, isTrue);
    });
  });

  group('pacing', () {
    const gap = Duration(seconds: 180);
    test('interstitial on every Nth eligible close', () {
      final shown = [
        for (var exit = 1; exit <= 9; exit++)
          AdPacing.interDue(
            exits: exit,
            everyN: 3,
            sinceLastFullScreen: const Duration(hours: 1),
            minGap: gap,
          ),
      ];
      expect(shown, [
        false,
        false,
        true,
        false,
        false,
        true,
        false,
        false,
        true,
      ]);
    });

    test('…and never within the time gap', () {
      expect(
        AdPacing.interDue(
          exits: 3,
          everyN: 3,
          sinceLastFullScreen: const Duration(seconds: 20),
          minGap: gap,
        ),
        isFalse,
      );
    });

    test('app open interval', () {
      final now = DateTime(2026, 12, 9, 12);
      const i = Duration(seconds: 30);
      final long = DateTime(2026, 12, 9, 11);
      expect(
        AdPacing.appOpenDue(
          now: now,
          lastAppOpen: now.subtract(const Duration(seconds: 10)),
          lastFullScreen: long,
          interval: i,
        ),
        isFalse,
      );
      expect(
        AdPacing.appOpenDue(
          now: now,
          lastAppOpen: now.subtract(const Duration(seconds: 31)),
          lastFullScreen: long,
          interval: i,
        ),
        isTrue,
      );
    });

    test('test_mode forces Google test units', () {
      const test = 'ca-app-pub-3940256099942544/9214589741';
      String unit({
        bool testMode = false,
        bool debug = false,
        String id = '',
      }) => AdPacing.unit(
        testBuild: false,
        testMode: testMode,
        debug: debug,
        consoleId: id,
        testId: test,
      );
      expect(unit(id: 'ca-app-pub-1/2'), 'ca-app-pub-1/2');
      expect(unit(id: 'ca-app-pub-1/2', testMode: true), test);
      expect(unit(), '');
      expect(unit(debug: true), test);
      expect(
        AdsService.testUnitAndroid(AdFormat.rewarded),
        'ca-app-pub-3940256099942544/5224354917',
      );
    });
  });
}
