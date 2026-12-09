import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/ads_config.dart';

/// v1.6: the Remote Config ad switches and the frequency rules.
void main() {
  AdsConfig read(Map<String, Object> over) {
    final m = {...AdsConfig.defaults, ...over};
    return AdsConfig.read(
      getInt: (k) => int.parse('${m[k]}'),
      getString: (k) => '${m[k]}',
    );
  }

  test('defaults: every placement on, test units, Quran reader excluded', () {
    final c = read({});
    expect(c.splashAdOn && c.resumeAdOn && c.interstitialOn, isTrue);
    expect(c.appOpenUnitId, AdsConfig.testAppOpenId);
    expect(c.interstitialUnitId, AdsConfig.testInterstitialId);
    expect(c.isExcluded('/quran/reader'), isTrue);
    expect(c.isExcluded('/quran/reader?surah=2'), isTrue);
    expect(c.isExcluded('/quran'), isTrue);
    expect(c.isExcluded('/quran/search'), isTrue);
    expect(c.isExcluded('/duas'), isFalse);
    expect(c.bannerOn, isTrue);
    expect(c.bannerUnitId, AdsConfig.testBannerId);
    expect(c.maxContentRating, 'PG');
  });

  test('0 and 1 (or false and true) from Firebase switch ads', () {
    expect(read({AdsConfig.kAdsEnabled: 0}).anyAdOn, isFalse);
    expect(read({AdsConfig.kAdsEnabled: 1}).anyAdOn, isTrue);
    expect(read({AdsConfig.kAdsEnabled: 'false'}).anyAdOn, isFalse);
    expect(read({AdsConfig.kAdsEnabled: 'true'}).anyAdOn, isTrue);
    expect(read({AdsConfig.kAdsEnabled: 'junk'}).anyAdOn, isTrue);
  });

  test('banner switches on its own; Quran stays excluded', () {
    final c = read({AdsConfig.kBannerEnabled: 0});
    expect(c.bannerOn, isFalse);
    expect(c.interstitialOn, isTrue);
    final d = read({AdsConfig.kExcludedRoutes: '/duas'});
    expect(d.isExcluded('/quran/reader'), isTrue);
    expect(d.isExcluded('/duas/reader'), isTrue);
  });

  test('master switch turns every ad off', () {
    final c = read({AdsConfig.kAdsEnabled: 0});
    expect(c.anyAdOn, isFalse);
  });

  test('each placement switches on its own', () {
    final c = read({
      AdsConfig.kAppOpenSplash: 0,
      AdsConfig.kInterstitialEnabled: 0,
    });
    expect(c.splashAdOn, isFalse);
    expect(c.resumeAdOn, isTrue);
    expect(c.interstitialOn, isFalse);
    final d = read({AdsConfig.kAppOpenEnabled: 0});
    expect(d.splashAdOn || d.resumeAdOn, isFalse);
    expect(d.interstitialOn, isTrue);
  });

  test('unsafe values are clamped; the reader stays excluded', () {
    final c = read({
      AdsConfig.kInterstitialEveryN: 0,
      AdsConfig.kInterstitialMinSeconds: 1,
      AdsConfig.kExcludedRoutes: '/duas/reader',
      AdsConfig.kMaxRating: 'xx',
      AdsConfig.kAppOpenUnit: 'nonsense',
    });
    expect(c.interstitialEveryNTaps, 2);
    expect(c.interstitialMinGap, const Duration(seconds: 30));
    expect(c.isExcluded('/quran/reader'), isTrue);
    expect(c.isExcluded('/duas/reader'), isTrue);
    expect(c.maxContentRating, 'PG');
    expect(c.appOpenUnitId, AdsConfig.testAppOpenId);
  });

  group('pacing', () {
    late DateTime now;
    late AdPacing p;
    setUp(() {
      now = DateTime(2026, 12, 9, 10);
      p = AdPacing(clock: () => now);
    });

    test('interstitial on every Nth screen, with a time gap', () {
      final c = read({
        AdsConfig.kInterstitialEveryN: 3,
        AdsConfig.kInterstitialMinSeconds: 60,
      });
      expect(p.onScreenOpened(c, '/duas'), isFalse);
      expect(p.onScreenOpened(c, '/calendar'), isFalse);
      expect(p.onScreenOpened(c, '/tasbeeh'), isTrue);
      p.interstitialShown();
      for (var i = 0; i < 2; i++) {
        p.onScreenOpened(c, '/duas');
      }
      // Third screen, but only 10 s after the last ad.
      now = now.add(const Duration(seconds: 10));
      expect(p.onScreenOpened(c, '/duas'), isFalse);
      now = now.add(const Duration(seconds: 60));
      expect(p.onScreenOpened(c, '/duas'), isTrue);
    });

    test('the Quran reader never counts or shows an interstitial', () {
      final c = read({AdsConfig.kInterstitialEveryN: 2});
      for (var i = 0; i < 5; i++) {
        expect(p.onScreenOpened(c, '/quran/reader'), isFalse);
      }
    });

    test('resume ad needs time away and a cooldown, never in the reader', () {
      final c = read({
        AdsConfig.kAppOpenMinBackground: 5,
        AdsConfig.kAppOpenCooldown: 60,
      });
      p.backgrounded();
      now = now.add(const Duration(seconds: 2));
      expect(p.resumeAllowed(c, '/'), isFalse, reason: 'too short');
      p.backgrounded();
      now = now.add(const Duration(seconds: 10));
      expect(p.resumeAllowed(c, '/quran/reader'), isFalse);
      p.backgrounded();
      now = now.add(const Duration(seconds: 10));
      expect(p.resumeAllowed(c, '/'), isTrue);
      p.appOpenShown();
      p.backgrounded();
      now = now.add(const Duration(seconds: 20));
      expect(p.resumeAllowed(c, '/'), isFalse, reason: 'cooldown');
    });
  });
}
