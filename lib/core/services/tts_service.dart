import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';

import '../utils/arabic_tts.dart';

/// Device text-to-speech for learners: reads Arabic, Urdu or English aloud.
/// Uses the voices installed on the phone (Google Speech Services on most
/// Android phones). Nothing is sent to the internet.
class TtsService extends GetxService {
  static TtsService get to => Get.isRegistered<TtsService>()
      ? Get.find<TtsService>()
      : Get.put(TtsService(), permanent: true);

  FlutterTts? _tts;
  final RxBool speaking = false.obs;

  /// Text currently being read (used to highlight the active button).
  final RxString current = ''.obs;

  /// 1.0 normal, 0.7 slow, 0.45 very slow (learner mode).
  final RxDouble speed = 0.7.obs;

  bool _stopRequested = false;

  FlutterTts get _engine {
    final t = _tts;
    if (t != null) return t;
    final n = FlutterTts();
    try {
      n.setStartHandler(() => speaking.value = true);
      n.setCompletionHandler(() {});
      n.setCancelHandler(() => speaking.value = false);
      n.setErrorHandler((_) => speaking.value = false);
      n.awaitSpeakCompletion(true);
    } catch (_) {}
    return _tts = n;
  }

  static final _urduOnly = RegExp('[ٹڈڑںےۓہھپچژگ]');
  static final _arabicScript = RegExp('[\u0600-\u06FF\u0750-\u077F]');

  /// Picks a voice language from the script of [text].
  static String detectLanguage(String text) {
    if (_arabicScript.hasMatch(text)) {
      return _urduOnly.hasMatch(text) ? 'ur-PK' : 'ar-SA';
    }
    return 'en-US';
  }

  /// Splits long text into pieces the engine accepts (< 3,500 chars).
  static List<String> chunks(String text, {int max = 3500}) {
    final out = <String>[];
    var rest = text.trim();
    while (rest.length > max) {
      var cut = rest.lastIndexOf(RegExp(r'[.!?۔؟\n،,]'), max);
      if (cut < max ~/ 3) cut = rest.lastIndexOf(' ', max);
      if (cut <= 0) cut = max;
      out.add(rest.substring(0, cut + 1).trim());
      rest = rest.substring(cut + 1).trim();
    }
    if (rest.isNotEmpty) out.add(rest);
    return out;
  }

  /// Reads [text] aloud. Returns an error message for the user, or null.
  Future<String?> speak(String text, {String? language, double? rate}) async {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return null;
    await stop();
    _stopRequested = false;
    final lang = language ?? detectLanguage(clean);
    try {
      final e = _engine;
      final ok = await e.isLanguageAvailable(lang);
      if (ok == false || ok == 0) {
        // Fall back to the base language (e.g. 'ar') before giving up.
        final base = lang.split('-').first;
        final ok2 = await e.isLanguageAvailable(base);
        if (ok2 == false || ok2 == 0) {
          return _missingVoice(lang);
        }
        await e.setLanguage(base);
      } else {
        await e.setLanguage(lang);
      }
      // Android engine: 0.5 is normal speed.
      await e.setSpeechRate(0.5 * (rate ?? speed.value));
      await e.setPitch(1.0);
      current.value = clean;
      speaking.value = true;
      // Arabic (Quran / dua): no markers, pausal form (waqf) on the last
      // word of each ayah or phrase, and a short silence between them.
      final parts = lang.startsWith('ar') ? ArabicTts.segments(text) : [clean];
      for (var p = 0; p < parts.length; p++) {
        for (final part in chunks(parts[p])) {
          if (_stopRequested) break;
          await e.speak(part);
        }
        if (_stopRequested) break;
        if (p < parts.length - 1) {
          await Future<void>.delayed(const Duration(milliseconds: 650));
        }
      }
      return null;
    } catch (_) {
      return 'Text-to-speech is not available on this device.'.tr;
    } finally {
      speaking.value = false;
      current.value = '';
    }
  }

  String _missingVoice(String lang) {
    final name = switch (lang.split('-').first) {
      'ar' => 'Arabic'.tr,
      'ur' => 'Urdu language'.tr,
      _ => 'English language'.tr,
    };
    return 'No @lang voice is installed. Open phone Settings → Accessibility → Text-to-speech → Speech Services by Google → Install voice data, and add @lang.'
        .trParams({'lang': name});
  }

  Future<void> stop() async {
    _stopRequested = true;
    try {
      await _tts?.stop();
    } catch (_) {}
    speaking.value = false;
    current.value = '';
  }

  @override
  void onClose() {
    stop();
    super.onClose();
  }
}
