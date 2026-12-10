import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/ads_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/core/services/tts_service.dart';
import 'package:shia_companion/core/widgets/ad_slots.dart';
import 'package:shia_companion/core/widgets/speak_sheet.dart';
import 'package:shia_companion/features/ai_chat/groq_service.dart';
import 'package:shia_companion/features/alarms/alarm_pages.dart';
import 'package:shia_companion/features/library/library.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_controller.dart';

import 'support/l10n_probe.dart';
import 'support/l10n_screens.dart';

/// v1.7.0: AI language, interstitial actions, one banner per screen, no ads
/// while reading, the centralized Remote Config JSON, TTS controls, alarm
/// and tasbeeh saves with ads on, and the Islamic book catalogue.

/// An ads service that decides like on a phone but never calls the SDK.
AdsService fakeAds(RemoteConfigService rc) {
  final ads = AdsService(rc)
    ..debugPlatformSupported = true
    ..debugNoSdk = true;
  ads.ready.value = true;
  return Get.put<AdsService>(ads, permanent: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AI answers in the selected language', () {
    final history = [ChatMessage('user', 'Explain Dua Kumayl')];

    test('Urdu: the whole answer in Urdu, Arabic kept as is', () {
      final b = GroqService.buildBody(
        'openai/gpt-oss-120b',
        history,
        language: 'ur',
      );
      final msgs = (b['messages'] as List).cast<Map<String, String>>();
      final rules = msgs.where((m) => m['content']!.startsWith('LANGUAGE:'));
      expect(rules, isNotEmpty);
      expect(rules.first['content'], contains('Urdu'));
      expect(rules.first['content'], contains('اردو'));
      expect(rules.first['content'], contains('original Arabic'));
      expect(msgs.last['content'], 'Explain Dua Kumayl');
    });

    test('English: the whole answer in English', () {
      final b = GroqService.buildBody(
        'llama-3.3-70b-versatile',
        history,
        language: 'en',
      );
      final rule = (b['messages'] as List).cast<Map<String, String>>()[1];
      expect(rule['content'], contains('English'));
      expect(rule['content'], isNot(contains('اردو')));
    });

    test('the rule is repeated right before the newest message', () {
      final b = GroqService.buildBody('m', [
        ChatMessage('user', 'What is Ziyarat Ashura?'),
        ChatMessage('assistant', 'It is a ziyarat of Imam Husayn (a).'),
        ChatMessage('user', 'اور اس کی فضیلت؟'),
      ], language: 'ur');
      final msgs = (b['messages'] as List).cast<Map<String, String>>();
      expect(msgs[msgs.length - 2]['role'], 'system');
      expect(msgs[msgs.length - 2]['content'], startsWith('LANGUAGE:'));
      expect(msgs.last['content'], 'اور اس کی فضیلت؟');
    });

    test('Arabic source text in the question is sent unchanged', () {
      const arabic = 'اللَّهُمَّ إِنِّي أَسْأَلُكَ بِرَحْمَتِكَ';
      final b = GroqService.buildBody(
        'm',
        [ChatMessage('user', 'Meaning of $arabic')],
        context: 'Dua Kumayl — $arabic',
        language: 'ur',
      );
      final text = jsonEncode(b);
      expect(text, contains(arabic));
    });

    test('the app language picks the instruction', () {
      Get.locale = const Locale('ur', 'PK');
      expect(GroqService.appLanguage, 'ur');
      Get.locale = const Locale('en', 'US');
      expect(GroqService.appLanguage, 'en');
    });

    for (final (lang, word) in [('ur', 'Urdu'), ('en', 'English')]) {
      test('the request to Groq carries the $word rule', () async {
        Get.reset();
        final rc = Get.put(RemoteConfigService());
        rc.debugSet(RcKeys.groqApiKey, 'test-key');
        late Map<String, dynamic> sent;
        late http.BaseRequest req;
        final g = GroqService()
          ..clientFactory = () => MockClient.streaming((r, body) async {
            req = r;
            sent =
                jsonDecode(await body.bytesToString()) as Map<String, dynamic>;
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  'data: {"choices":[{"delta":{"content":"ok"}}]}\n\ndata: [DONE]\n',
                ),
              ),
              200,
            );
          });
        final out = await g.streamChat(history, language: lang).join();
        expect(out, 'ok');
        expect(req.url.toString(), GroqService.endpoint);
        expect(req.headers['Authorization'], 'Bearer test-key');
        final msgs = (sent['messages'] as List).cast<Map<String, dynamic>>();
        expect(
          msgs.any(
            (m) =>
                '${m['content']}'.startsWith('LANGUAGE:') &&
                '${m['content']}'.contains(word),
          ),
          isTrue,
        );
      });
    }

    test('a backend proxy URL is used without any key in the app', () async {
      Get.reset();
      final rc = Get.put(RemoteConfigService());
      rc.debugSet(RcKeys.groqApiUrl, 'https://proxy.example.com/chat');
      late http.BaseRequest req;
      final g = GroqService()
        ..clientFactory = () => MockClient.streaming((r, body) async {
          req = r;
          return http.StreamedResponse(Stream.value(utf8.encode('')), 200);
        });
      expect(g.hasKey, isTrue);
      await g.streamChat(history).drain<void>();
      expect(req.url.host, 'proxy.example.com');
      expect(req.headers.containsKey('Authorization'), isFalse);
    });

    test('no Groq key is written in the source', () {
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        expect(
          RegExp(r'gsk_[A-Za-z0-9]{20,}').hasMatch(f.readAsStringSync()),
          isFalse,
          reason: f.path,
        );
      }
      expect(
        File('lib/features/ai_chat/groq_default_key.dart').existsSync(),
        isFalse,
      );
    });
  });

  group('Interstitial actions', () {
    late RemoteConfigService rc;
    late AdsService ads;

    setUp(() {
      Get.reset();
      rc = Get.put(RemoteConfigService());
      // No pacing gap or count in the way: every moment is "due".
      rc.debugSet(RcKeys.interstitialInterval, 1);
      ads = fakeAds(rc);
      AdsRouteObserver.current.value = AppRoutes.home;
      AdsService.aiChatActive.value = false;
    });

    test('every configured action uses an existing switch', () {
      for (final k in AdActions.all) {
        expect(AdsDefaults.values.containsKey(k), isTrue, reason: k);
      }
    });

    test('one action is counted exactly once (double tap)', () {
      ads.onAction(AdActions.bookmark);
      ads.onAction(AdActions.bookmark);
      expect(ads.eligibleMoments, 1);
    });

    test('different actions each count once', () {
      for (final a in [
        AdActions.searchAyahs,
        AdActions.favourite,
        AdActions.prayerToAlarm,
        AdActions.addAlarm,
        AdActions.saveAlarm,
        AdActions.createTasbeeh,
      ]) {
        ads.onAction(a);
      }
      expect(ads.eligibleMoments, 6);
    });

    test('an action that also closes its screen counts once', () {
      ads.onAction(AdActions.saveAlarm, closing: 'alarm_edit');
      ads.onScreenClosed('alarm_edit');
      expect(ads.eligibleMoments, 1);
      // A later, ordinary close counts again.
      ads.onScreenClosed('alarm_edit');
      expect(ads.eligibleMoments, 2);
    });

    test('a switched-off action shows nothing and is not counted', () {
      rc.debugSet('tasbeeh_inter', 0);
      expect(ads.onAction(AdActions.saveTasbeeh), isFalse);
      expect(ads.eligibleMoments, 0);
    });

    test('ads_enabled = 0 turns every action off', () {
      rc.debugSet(RcKeys.adsEnabled, 0);
      expect(ads.onAction(AdActions.bookmark), isFalse);
      expect(ads.eligibleMoments, 0);
    });

    test('no interstitial is shown while reading the Quran or a dua', () {
      for (final route in ['/quran/reader', '/duas/reader']) {
        AdsRouteObserver.current.value = route;
        expect(ads.onAction(AdActions.bookmark), isFalse, reason: route);
        ads.onAction(AdActions.favourite);
      }
      // Counted (for later), never shown over the reading screen.
      expect(ads.eligibleMoments, greaterThan(0));
    });

    test('no ad over an active AI chat', () {
      AdsRouteObserver.current.value = '/ai';
      AdsService.aiChatActive.value = true;
      expect(ads.screenAllowsAds('ai_chat', route: '/ai'), isFalse);
      AdsService.aiChatActive.value = false;
      expect(ads.screenAllowsAds('ai_chat', route: '/ai'), isTrue);
    });

    test('a missing ad never blocks the action', () {
      // No interstitial is loaded (no SDK): the call returns at once.
      expect(ads.onAction(AdActions.saveAlarm), isFalse);
    });
  });

  group('Banners', () {
    test('only the newest banner in the app is on top', () {
      final a = Object(), b = Object();
      BannerRegistry.add(a);
      BannerRegistry.add(b);
      expect(BannerRegistry.isTop(b), isTrue);
      expect(BannerRegistry.isTop(a), isFalse);
      BannerRegistry.remove(b);
      expect(BannerRegistry.isTop(a), isTrue);
      BannerRegistry.remove(a);
      expect(BannerRegistry.mounted, 0);
    });

    test('reading screens win over their banner switch', () {
      Get.reset();
      final rc = Get.put(RemoteConfigService());
      rc.debugSet('surah_reader_banner', 1);
      rc.debugSet('dua_reader_banner', 1);
      final ads = fakeAds(rc);
      expect(ads.screenAllowsAds('surah_reader'), isFalse);
      expect(ads.screenAllowsAds('dua_reader'), isFalse);
      expect(ads.screenAllowsAds('qibla', route: '/qibla'), isTrue);
      rc.debugSet(RcKeys.adsExcludedRoutes, '["/qibla", "calendar"]');
      expect(ads.screenAllowsAds('qibla', route: '/qibla'), isFalse);
      expect(ads.screenAllowsAds('calendar'), isFalse);
      expect(ads.screenAllowsAds('library', route: '/library'), isTrue);
    });

    test('resume app open respects background time and first launch', () {
      Get.reset();
      final rc = Get.put(RemoteConfigService());
      final ads = fakeAds(rc);
      AdsRouteObserver.current.value = AppRoutes.home;
      final now = DateTime(2026, 12, 10, 12);
      ads.debugSetBackgroundAt(now.subtract(const Duration(seconds: 5)));
      expect(ads.resumeAllowed(now), isFalse);
      ads.debugSetBackgroundAt(now.subtract(const Duration(seconds: 60)));
      expect(ads.resumeAllowed(now), isTrue);
      ads.firstLaunch = true;
      expect(ads.resumeAllowed(now), isFalse);
      rc.debugSet(RcKeys.appOpenSkipFirstLaunch, 0);
      expect(ads.resumeAllowed(now), isTrue);
      AdsRouteObserver.current.value = '/quran/reader';
      expect(ads.resumeAllowed(now), isFalse);
    });
  });

  group('Centralized Remote Config JSON', () {
    final file = jsonDecode(
      File('firebase/remote_config.json').readAsStringSync(),
    ) as Map<String, dynamic>;

    test('one object with every key of sections A–D', () {
      const keys = [
        // A
        'all', 'allads', 'banner', 'interstitial', 'native', 'app_open',
        'rewarded', 'interstitial_interval', 'app_open_interval',
        'banner_refresh', 'test_mode', 'splash_app_open', 'splash_inter',
        'resume_app_open',
        // C
        'admob_app_open_unit_id', 'admob_interstitial_unit_id',
        'ads_enabled', 'ads_excluded_routes', 'ads_max_content_rating',
        'app_open_enabled', 'app_open_min_background_seconds',
        'app_open_resume_cooldown_seconds', 'app_open_resume_enabled',
        'app_open_skip_first_launch', 'app_open_splash_enabled',
        'interstitial_enabled', 'interstitial_every_n_taps',
        'interstitial_min_seconds',
        // D
        'contact_email', 'groq_api_key', 'groq_api_url', 'groq_model',
        'privacy_policy_url', 'terms_url',
      ];
      for (final k in keys) {
        expect(file.containsKey(k), isTrue, reason: k);
      }
      // B: every screen placement of the app.
      for (final n in AdScreens.names) {
        expect(file.containsKey('${n}_banner'), isTrue, reason: n);
        expect(file.containsKey('${n}_inter'), isTrue, reason: n);
      }
      // Existing v1.6 keys are kept.
      for (final k in AdsDefaults.values.keys) {
        expect(file.containsKey(k), isTrue, reason: k);
      }
      for (final k in RemoteConfigService.appDefaults.keys) {
        expect(file.containsKey(k), isTrue, reason: k);
      }
    });

    test('no secret is in the file', () {
      expect(file['groq_api_key'], '');
      expect(file['groq_api_url'], '');
    });

    test('read by the app: all = 0 turns every ad off', () {
      final rc = RemoteConfigService()..debugSetJson(ads: jsonEncode(file));
      expect(rc.adsMasterOn, isFalse);
      expect(rc.placementOn('home_banner', RcKeys.banner), isFalse);
      expect(rc.testMode, isTrue);
    });

    test('read by the app with all = 1', () {
      final on = {...file, 'all': 1};
      final rc = RemoteConfigService()..debugSetJson(ads: jsonEncode(on));
      expect(rc.adsMasterOn, isTrue);
      expect(rc.placementOn('home_banner', RcKeys.banner), isTrue);
      expect(rc.placementOn('surah_reader_banner', RcKeys.banner), isFalse);
      expect(rc.interstitialInterval, 3);
      expect(rc.interstitialMinGap, const Duration(seconds: 30));
      expect(rc.excludedRoutes, isEmpty);
    });

    test('all, allads and ads_enabled: any 0 turns ads off', () {
      for (final k in ['all', 'allads', 'ads_enabled']) {
        final rc = RemoteConfigService()
          ..debugSetJson(ads: jsonEncode({...file, 'all': 1, k: 0}));
        expect(rc.adsMasterOn, isFalse, reason: k);
      }
    });

    test('the new format switches are aliases', () {
      final rc = RemoteConfigService()
        ..debugSetJson(
          ads: jsonEncode({...file, 'all': 1, 'interstitial_enabled': 0}),
        );
      expect(rc.placementOn('qibla_inter', RcKeys.interstitial), isFalse);
      expect(rc.placementOn('qibla_banner', RcKeys.banner), isTrue);
    });

    test('a typo in the JSON keeps safe defaults', () {
      final rc = RemoteConfigService()..debugSetJson(ads: '{"all": 1,');
      expect(rc.adsMasterOn, isTrue);
      expect(rc.interstitialMinGap.inSeconds, 180);
    });
  });

  group('Text to speech controls', () {
    testWidgets('pause and resume buttons while reading', (t) async {
      Get.reset();
      final tts = TtsService.to;
      await t.pumpWidget(const GetMaterialApp(home: Scaffold()));
      showSpeakSheet(
        title: 'Dua',
        items: const [SpeakItem('Listen', 'بِسْمِ ٱللَّهِ', language: 'ar-SA')],
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('tts-pause')), findsNothing);
      tts.speaking.value = true;
      await t.pump();
      expect(find.byKey(const Key('tts-pause')), findsOneWidget);
      expect(find.byKey(const Key('tts-stop')), findsOneWidget);
      tts.speaking.value = false;
      tts.paused.value = true;
      await t.pump();
      expect(find.byKey(const Key('tts-resume')), findsOneWidget);
      tts.paused.value = false;
      await t.pump();
      expect(find.byKey(const Key('tts-resume')), findsNothing);
    });

    test('pause / resume do nothing when nothing is playing', () async {
      final tts = TtsService();
      await tts.pause();
      expect(tts.paused.value, isFalse);
      expect(await tts.resume(), isNull);
    });

    test('long text is split; the Arabic itself is not changed', () {
      final arabic = List.filled(300, 'سُبْحَانَ اللَّهِ').join(' ');
      final parts = TtsService.chunks(arabic, max: 400);
      expect(parts.every((p) => p.length <= 400), isTrue);
      expect(parts.join(' '), arabic);
    });
  });

  group('Alarm and tasbeeh saves with ads on', () {
    testWidgets('add and save an alarm: saved, scheduled, ad rules once', (
      t,
    ) async {
      mockPlatform();
      await t.runAsync(() => bootAll(lang: 'en'));
      final rc = Get.put(RemoteConfigService());
      rc.debugSet(RcKeys.banner, 0); // no banner SDK calls in the test
      rc.debugSet(RcKeys.interstitialInterval, 1);
      final ads = fakeAds(rc);
      await t.pumpWidget(probeApp());
      await settleFor(t);
      await openRoute(t, AppRoutes.alarms);
      await t.tap(find.byType(FloatingActionButton));
      await settleFor(t);
      expect(ads.eligibleMoments, 1); // Add alarm
      await t.enterText(find.byType(TextField).first, 'Tahajjud');
      await t.tap(find.text('Save'.tr));
      await t.tap(find.text('Save'.tr), warnIfMissed: false); // double tap
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await settleFor(t);
      final svc = customAlarms();
      expect(svc.alarms.length, 1);
      expect(svc.alarms.single.title, 'Tahajjud');
      expect(svc.plan(), isNotEmpty); // it is actually scheduled
      expect(ads.eligibleMoments, 2); // Save alarm, counted once
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });

    test('create and save a tasbeeh with the ad rule after the save', () async {
      Get.reset();
      SharedPreferences.setMockInitialValues({});
      final rc = Get.put(RemoteConfigService());
      rc.debugSet(RcKeys.interstitialInterval, 1);
      AdsRouteObserver.current.value = AppRoutes.home;
      final ads = fakeAds(rc);
      final prefs = await SharedPreferences.getInstance();
      final c = TasbeehController(prefs: prefs, hapticsEnabled: false)
        ..onInit();
      ads.onAction(AdActions.createTasbeeh);
      final p = await c.addCustom('Ya Ali', 'يا علي', 100);
      await Future<void>.delayed(const Duration(seconds: 1));
      ads.onAction(AdActions.saveTasbeeh);
      expect(c.custom.single.id, p.id);
      expect(c.presetId.value, p.id);
      expect(ads.eligibleMoments, 2);
      final again = TasbeehController(prefs: prefs, hapticsEnabled: false)
        ..onInit();
      expect(again.custom.single.name, 'Ya Ali');
    });
  });

  group('Islamic book catalogue', () {
    setUp(() async {
      Get.reset();
      SharedPreferences.setMockInitialValues({});
      await Get.putAsync<SettingsService>(() => SettingsService().init());
    });

    test('Nahj al-Balagha and al-Kafi load with their content', () async {
      final lib = LibraryService().init();
      final nahj = await lib.nahj();
      expect(nahj, isNotEmpty);
      expect(nahj.values.expand((e) => e), isNotEmpty);
      final kafi = await lib.kafi();
      expect(kafi, isNotEmpty);
      expect(kafi.expand((v) => v.$2), isNotEmpty);
    });

    test('saving a library page is kept', () async {
      final lib = Get.put(LibraryService().init());
      await lib.toggleBookmark('nahj:1');
      expect(lib.isBookmarked('nahj:1'), isTrue);
      await lib.toggleBookmark('nahj:1');
      expect(lib.isBookmarked('nahj:1'), isFalse);
    });
  });
}
