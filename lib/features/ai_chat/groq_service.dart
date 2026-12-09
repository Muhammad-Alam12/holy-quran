import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../core/services/app_remote_config.dart';
import '../../core/services/settings_service.dart';
import 'groq_default_key.dart';

class ChatMessage {
  ChatMessage(this.role, this.content, {DateTime? at})
    : at = at ?? DateTime.now();
  final String role; // user | assistant
  String content;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'r': role,
    'c': content,
    't': at.millisecondsSinceEpoch,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    j['r'] as String,
    j['c'] as String,
    at: DateTime.fromMillisecondsSinceEpoch(j['t'] as int? ?? 0),
  );
}

class GroqException implements Exception {
  GroqException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Groq (free tier) OpenAI-compatible chat API, with streaming.
/// Get a free key at https://console.groq.com/keys.
class GroqService extends GetxService {
  static const defaultEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  /// v1.6: changeable from Firebase Remote Config (groq_api_url).
  static String get endpoint =>
      AppRemoteConfig.url(AppRemoteConfig.kGroqApiUrl);
  static const keyPref = 'groq_api_key';
  static const keyHint = 'gsk_…';
  static const modelPref = 'groq_model';

  /// Key baked in at build time: flutter build apk --dart-define=GROQ_API_KEY=gsk_...
  static const buildKey = String.fromEnvironment('GROQ_API_KEY');

  /// Models tried in order; later ones are used if an earlier one is not
  /// available on the user's Groq account.
  static const models = <String, String>{
    'openai/gpt-oss-120b': 'GPT-OSS 120B (best answers)',
    'openai/gpt-oss-20b': 'GPT-OSS 20B (fastest)',
    'qwen/qwen3.8-27b': 'Qwen 3.8 27B',
    'llama-3.3-70b-versatile': 'Llama 3.3 70B',
    'llama-3.1-8b-instant': 'Llama 3.1 8B',
  };

  static GroqService get to => Get.isRegistered<GroqService>()
      ? Get.find<GroqService>()
      : Get.put(GroqService(), permanent: true);

  http.Client Function() clientFactory = http.Client.new;

  SettingsService get _s => Get.find<SettingsService>();

  /// The key the user saved in AI settings, if any.
  String get savedKey => Get.isRegistered<SettingsService>()
      ? (_s.prefs.getString(keyPref)?.trim() ?? '')
      : '';

  /// The user's own key wins; then the key built into this APK; then the
  /// one set in Firebase Remote Config (groq_api_key); then the built-in one.
  String get apiKey => savedKey.isNotEmpty
      ? savedKey
      : buildKey.isNotEmpty
      ? buildKey
      : remoteKey.isNotEmpty
      ? remoteKey
      : GroqDefaultKey.value;

  /// v1.6: Firebase Remote Config groq_api_key (empty when not set).
  String get remoteKey => AppRemoteConfig.string(AppRemoteConfig.kGroqApiKey);

  bool get hasKey => apiKey.isNotEmpty;
  bool get usingBuildKey => savedKey.isEmpty && apiKey.isNotEmpty;

  Future<void> saveKey(String key) => _s.prefs.setString(keyPref, key.trim());

  String get model {
    final m = Get.isRegistered<SettingsService>()
        ? _s.prefs.getString(modelPref)
        : null;
    if (m != null && models.containsKey(m)) return m;
    // v1.6: the default model can be set in Remote Config (groq_model).
    final remote = AppRemoteConfig.string(AppRemoteConfig.kGroqModel);
    return models.containsKey(remote) ? remote : models.keys.first;
  }

  Future<void> saveModel(String m) => _s.prefs.setString(modelPref, m);

  static const systemPrompt = '''
You are "Noor", the AI guide inside the Tawalla (تولّا) app for Shia Muslims (Quran, duas, ziyarat, Sahifa Sajjadiya, Nahj al-Balagha, Al-Kafi, the 14 Masumeen, the Islamic calendar, prayer times and Qibla).
- Answer questions about the Holy Quran (meaning, tafsir, context of revelation, words, recitation and tajweed), duas, ziyarat, hadith, history of the Ahlul Bayt (a), and Islamic practice, following the Shia Ithna-Ashari (Ja'fari) tradition while being respectful to all Muslims.
- Quote Quranic verses with their reference (Surah name, surah:ayah). Give the Arabic when helpful, then a translation. Never invent verses, hadith, or references; if you are not sure, say so clearly.
- For a fiqh ruling (halal/haram, wajib acts, khums, etc.) give the general position and advise the user to follow their own marja' taqlid's risala.
- Reply in the user's language (English, Urdu or Arabic). Use simple words for new learners. Keep answers focused: short paragraphs and bullet points, with headings only for long answers.
- If asked about something unrelated to Islam, you may help briefly and kindly.''';

  /// Streams the assistant reply token by token.
  Stream<String> streamChat(
    List<ChatMessage> history, {
    String? context,
  }) async* {
    if (!hasKey) {
      throw GroqException(
        'Add your free Groq API key in AI settings to start chatting.'.tr,
      );
    }
    final order = [model, ...models.keys.where((m) => m != model)];
    GroqException? last;
    for (final m in order) {
      try {
        yield* _stream(m, history, context: context);
        return;
      } on GroqException catch (e) {
        last = e;
        // Only fall back when the model itself is unavailable.
        final modelProblem =
            e.status == 404 ||
            (e.status == 400 && e.message.toLowerCase().contains('model'));
        if (!modelProblem) rethrow;
      }
    }
    throw last ?? GroqException('No AI model is available right now.'.tr);
  }

  static Map<String, dynamic> buildBody(
    String model,
    List<ChatMessage> history, {
    String? context,
  }) {
    final msgs = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      if (context != null && context.isNotEmpty)
        {
          'role': 'system',
          'content':
              'Text from the app\'s offline library that may help (quote it exactly if you use it):\n$context',
        },
      for (final m
          in history.length > 16
              ? history.sublist(history.length - 16)
              : history)
        {'role': m.role, 'content': m.content},
    ];
    final isGptOss = model.startsWith('openai/gpt-oss');
    return {
      'model': model,
      'messages': msgs,
      'stream': true,
      'temperature': 0.5,
      'max_completion_tokens': 2048,
      if (isGptOss) 'include_reasoning': false,
      if (isGptOss) 'reasoning_effort': 'low',
      if (model.startsWith('qwen/')) 'reasoning_effort': 'none',
    };
  }

  /// Parses one SSE line; returns the text delta or null.
  static String? parseSseLine(String line) {
    final l = line.trim();
    if (!l.startsWith('data:')) return null;
    final data = l.substring(5).trim();
    if (data.isEmpty || data == '[DONE]') return null;
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      final choices = j['choices'] as List?;
      if (choices == null || choices.isEmpty) return null;
      final delta = (choices.first as Map)['delta'] as Map?;
      return delta?['content'] as String?;
    } catch (_) {
      return null;
    }
  }

  Stream<String> _stream(
    String model,
    List<ChatMessage> history, {
    String? context,
  }) async* {
    final client = clientFactory();
    try {
      final req = http.Request('POST', Uri.parse(endpoint))
        ..headers.addAll({
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
        })
        ..body = jsonEncode(buildBody(model, history, context: context));
      final http.StreamedResponse res;
      try {
        res = await client.send(req).timeout(const Duration(seconds: 30));
      } on TimeoutException {
        throw GroqException('The AI server took too long. Try again.'.tr);
      } catch (_) {
        throw GroqException(
          'No internet connection. The AI chat needs internet; the rest of the app works offline.'
              .tr,
        );
      }
      if (res.statusCode != 200) {
        final body = await res.stream.bytesToString();
        throw GroqException(
          _errorText(res.statusCode, body),
          status: res.statusCode,
        );
      }
      var buffer = '';
      await for (final chunk in res.stream.transform(utf8.decoder)) {
        buffer += chunk;
        var nl = buffer.indexOf('\n');
        while (nl >= 0) {
          final line = buffer.substring(0, nl);
          buffer = buffer.substring(nl + 1);
          final t = parseSseLine(line);
          if (t != null && t.isNotEmpty) yield t;
          nl = buffer.indexOf('\n');
        }
      }
      final t = parseSseLine(buffer);
      if (t != null && t.isNotEmpty) yield t;
    } finally {
      client.close();
    }
  }

  static String _errorText(int status, String body) {
    String? msg;
    try {
      msg = ((jsonDecode(body) as Map)['error'] as Map?)?['message'] as String?;
    } catch (_) {}
    return switch (status) {
      401 => 'Your Groq API key was rejected. Check it in AI settings.'.tr,
      429 =>
        'The free Groq limit was reached for now. Please wait a minute and try again.'
            .tr,
      _ =>
        msg ??
            'The AI service returned an error (@code).'.trParams({
              'code': '$status',
            }),
    };
  }

  /// Quick check that the key works (used by "Test key").
  Future<String?> testKey() async {
    try {
      final buf = StringBuffer();
      await for (final t in streamChat([ChatMessage('user', 'Say: Salam')])) {
        buf.write(t);
        if (buf.length > 4) break;
      }
      return null;
    } on GroqException catch (e) {
      return e.message;
    }
  }
}
