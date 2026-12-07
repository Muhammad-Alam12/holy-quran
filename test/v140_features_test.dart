import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/core/services/tts_service.dart';
import 'package:shia_companion/features/ai_chat/ai_chat_page.dart';
import 'package:shia_companion/features/ai_chat/groq_service.dart';
import 'package:shia_companion/features/duas/data/dua_repository.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';
import 'package:shia_companion/features/library/library.dart';
import 'package:shia_companion/features/search/text_search_service.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Groq client', () {
    test('parses streamed SSE deltas', () {
      expect(
        GroqService.parseSseLine(
          'data: {"choices":[{"delta":{"content":"Salam"}}]}',
        ),
        'Salam',
      );
      expect(GroqService.parseSseLine('data: [DONE]'), isNull);
      expect(GroqService.parseSseLine(': keep-alive'), isNull);
    });

    test('request body hides reasoning for GPT-OSS', () {
      final b = GroqService.buildBody('openai/gpt-oss-120b', [
        ChatMessage('user', 'What is 2:255?'),
      ], context: 'Quran 2:255');
      expect(b['stream'], true);
      expect(b['include_reasoning'], false);
      final msgs = b['messages'] as List;
      expect(msgs.first['role'], 'system');
      expect(msgs.last['content'], 'What is 2:255?');
      final llama = GroqService.buildBody('llama-3.3-70b-versatile', [
        ChatMessage('user', 'hi'),
      ]);
      expect(llama.containsKey('include_reasoning'), false);
    });
  });

  group('Text to speech helpers', () {
    test('detects Arabic, Urdu and English voices', () {
      expect(TtsService.detectLanguage('بِسْمِ ٱللَّهِ'), 'ar-SA');
      expect(TtsService.detectLanguage('اللہ کے نام سے'), 'ur-PK');
      expect(TtsService.detectLanguage('In the name of Allah'), 'en-US');
    });

    test('splits long text for the speech engine', () {
      final long = List.filled(400, 'Peace be upon you.').join(' ');
      final parts = TtsService.chunks(long, max: 500);
      expect(parts.every((p) => p.length <= 500), isTrue);
      expect(
        parts.join(' ').replaceAll(' ', '').length,
        long.replaceAll(' ', '').length,
      );
    });
  });

  testWidgets('Full-text search finds words inside duas and the library', (
    t,
  ) async {
    late List<TextHit> duas, lib;
    await t.runAsync(() async {
      Get.reset();
      Get.testMode = true;
      await Get.putAsync<SettingsService>(() => SettingsService().init());
      final s = Get.find<SettingsService>();
      Get.put(DuaRepository(prefs: s.prefs));
      Get.put(LibraryService().init());
      duas = await TextSearchService.to.searchDuas('kumayl');
      lib = await TextSearchService.to.searchLibrary('patience');
    });
    expect(duas, isNotEmpty);
    expect(lib, isNotEmpty);
    expect(
      lib.any(
        (h) => h.source == SearchSource.kafi || h.source == SearchSource.nahj,
      ),
      isTrue,
    );
  });

  testWidgets('AI chat opens ready to use with the built-in key', (t) async {
    await t.runAsync(() async {
      Get.reset();
      Get.testMode = true;
      await Get.putAsync<SettingsService>(() => SettingsService().init());
      final s = Get.find<SettingsService>();
      Get.put(DuaRepository(prefs: s.prefs));
      Get.put(DuasController(Get.find<DuaRepository>()));
    });
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(const GetMaterialApp(home: AiChatPage()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Add Groq API key'), findsNothing);
    expect(
      find.text('Explain Ayat al-Kursi (2:255) in simple words'),
      findsOneWidget,
    );
  });
}
