import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';

import '../utils/arabic_tts.dart';
import '../utils/urdu_tts.dart';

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

  /// 1.0 normal, 0.7 slow, 0.45 very slow (learner mode). Normal is the
  /// default: it is the engine's natural, human pace.
  final RxDouble speed = 1.0.obs;

  /// Quran / dua Arabic is read a little slower than speech (tarteel).
  static const double arabicPace = 0.85;

  /// Language → voice already chosen for it.
  final Map<String, Map<String, String>?> _voices = {};
  List<Map<String, String>>? _allVoices;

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

  static final _urduOnly = RegExp('[ٹڈڑںےۓہھپچژگیکۂۃ]');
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

  /// Pieces to speak. v1.6.0: every piece uses the voice of [lang] only
  /// (pure Arabic for Arabic, pure Urdu for Urdu, pure English for
  /// English). Arabic is split per ayah / phrase (pausal form, Muqatta'at
  /// spelled out); Urdu has honorifics read in full and Muqatta'at spelled
  /// with Urdu letter names.
  static List<SpeechPart> plan(String text, String lang) {
    if (lang.startsWith('ar')) {
      return [
        for (final s in ArabicTts.segments(text))
          if (s.trim().isNotEmpty) SpeechPart(lang, s),
      ];
    }
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return const [];
    if (lang.startsWith('ur')) {
      return [
        for (final p in UrduTts.parts(clean, urdu: lang))
          SpeechPart(lang, p.text),
      ];
    }
    return [SpeechPart(lang, clean)];
  }

  /// v1.7.0: each speak() is a new session; an older one still looping
  /// stops at its next piece, so two texts never play over each other.
  int _session = 0;

  /// True while reading is paused (resume() continues where it stopped).
  final RxBool paused = false.obs;

  /// Where a paused reading continues.
  _Resume? _resume;

  /// Reads [text] aloud. Returns an error message for the user, or null.
  Future<String?> speak(String text, {String? language, double? rate}) async {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return null;
    await stop();
    final lang = language ?? detectLanguage(clean);
    final parts = plan(text, lang);
    if (parts.isEmpty) return null;
    return _run(++_session, _Resume(clean, parts, 0, 0, rate));
  }

  /// Pauses the reading (the engine stops; resume() continues from the
  /// sentence that was playing).
  Future<void> pause() async {
    if (!speaking.value || _resume == null) return;
    _session++; // ends the running loop
    paused.value = true;
    try {
      await _tts?.stop();
    } catch (_) {}
    speaking.value = false;
  }

  /// Continues a paused reading.
  Future<String?> resume() async {
    final r = _resume;
    if (!paused.value || r == null) return null;
    paused.value = false;
    return _run(++_session, r);
  }

  Future<String?> _run(int session, _Resume r) async {
    _stopRequested = false;
    _resume = r;
    bool over() => _stopRequested || session != _session;
    try {
      final e = _engine;
      current.value = r.text;
      speaking.value = true;
      paused.value = false;
      String? activeLang;
      for (var p = r.part; p < r.parts.length; p++) {
        final part = r.parts[p];
        if (part.language != activeLang) {
          // Pure voice: no fallback to another language's voice. When the
          // voice is missing the user is told how to install it.
          final err = await _useLanguage(e, part.language);
          if (err != null) return err;
          if (over()) return null;
          activeLang = part.language;
          final base = r.rate ?? speed.value;
          final pace = part.language.startsWith('ar') ? arabicPace : 1.0;
          // Android engine: 0.5 is the natural speaking rate.
          await e.setSpeechRate((0.5 * base * pace).clamp(0.15, 1.0));
          await e.setPitch(1.0);
        }
        final pieces = chunks(part.text);
        for (var c = p == r.part ? r.chunk : 0; c < pieces.length; c++) {
          if (over()) return null;
          r.part = p;
          r.chunk = c;
          await e.speak(pieces[c]);
        }
        if (over()) return null;
        if (p < r.parts.length - 1) {
          // A breath between ayat / phrases.
          await Future<void>.delayed(const Duration(milliseconds: 550));
        }
      }
      if (session == _session) _resume = null;
      return null;
    } catch (_) {
      if (session == _session) _resume = null;
      return 'Text-to-speech is not available on this device.'.tr;
    } finally {
      // Only the newest session owns the state (a pause keeps the text).
      if (session == _session) {
        speaking.value = false;
        if (!paused.value) current.value = '';
      }
    }
  }

  /// Sets the engine to [lang] with its most natural installed voice.
  /// Returns an error message when no voice exists for it.
  Future<String?> _useLanguage(FlutterTts e, String lang) async {
    await _pickEngine(e);
    final ok = await e.isLanguageAvailable(lang);
    if (ok == false || ok == 0) {
      final base = lang.split('-').first;
      final ok2 = await e.isLanguageAvailable(base);
      if (ok2 == false || ok2 == 0) return _missingVoice(lang);
      await e.setLanguage(base);
    } else {
      await e.setLanguage(lang);
    }
    final voice = _voices.containsKey(lang)
        ? _voices[lang]
        : _voices[lang] = await _bestVoice(e, lang);
    if (voice != null) {
      try {
        await e.setVoice(voice);
      } catch (_) {}
    }
    return null;
  }

  bool _enginePicked = false;

  /// Google's engine (Speech Services by Google) has the neural Arabic
  /// voices. Some phones default to another engine (Samsung, Pico, eSpeak)
  /// whose Arabic is robotic and ignores harakat, so Google's engine is used
  /// whenever it is installed; otherwise the phone's default stays.
  Future<void> _pickEngine(FlutterTts e) async {
    if (_enginePicked) return;
    _enginePicked = true;
    try {
      final raw = await e.getEngines;
      final engines = [
        if (raw is List)
          for (final x in raw) '$x',
      ];
      final engine = pickEngine(engines);
      if (engine != null) {
        await e.setEngine(engine);
        _allVoices = null;
        _voices.clear();
      }
    } catch (_) {}
  }

  /// Google's TTS engine package.
  static const googleEngine = 'com.google.android.tts';

  /// Engine to use from the installed [engines] (testable).
  static String? pickEngine(List<String> engines) =>
      engines.contains(googleEngine) ? googleEngine : null;

  /// Picks the most human-sounding voice installed for [lang]: highest
  /// quality (Google's neural voices report "very high"), installed on the
  /// phone so it works offline, matching the region when possible.
  Future<Map<String, String>?> _bestVoice(FlutterTts e, String lang) async {
    try {
      if (_allVoices == null) {
        final raw = await e.getVoices;
        _allVoices = [
          if (raw is List)
            for (final v in raw)
              if (v is Map)
                {for (final en in v.entries) '${en.key}': '${en.value}'},
        ];
      }
      return pickVoice(_allVoices!, lang);
    } catch (_) {
      return null;
    }
  }

  /// Best voice for [lang] from the engine's voice list (testable).
  static Map<String, String>? pickVoice(
    List<Map<String, String>> voices,
    String lang,
  ) {
    final want = lang.toLowerCase().replaceAll('_', '-');
    final prefix = want.split('-').first;
    Map<String, String>? best;
    var bestScore = -1 << 30;
    for (final v in voices) {
      final locale = (v['locale'] ?? '').toLowerCase().replaceAll('_', '-');
      if (locale.split('-').first != prefix) continue;
      final features = (v['features'] ?? '').toLowerCase();
      if (features.contains('notinstalled')) continue;
      final name = (v['name'] ?? '').toLowerCase();
      var score = switch ((v['quality'] ?? '').toLowerCase()) {
        'very high' => 500,
        'high' => 400,
        'normal' => 300,
        'low' => 200,
        _ => 100,
      };
      if (locale == want) score += 60;
      if (v['network_required'] == '1' || name.contains('network')) {
        score -= 150; // needs internet; may fall silent offline
      }
      if (name.contains('local')) score += 20;
      if (score > bestScore) {
        bestScore = score;
        best = v;
      }
    }
    if (best == null) return null;
    return {'name': best['name'] ?? '', 'locale': best['locale'] ?? ''};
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
    _session++;
    _resume = null;
    paused.value = false;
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

/// A reading in progress: its pieces and the piece / chunk playing.
class _Resume {
  _Resume(this.text, this.parts, this.part, this.chunk, this.rate);
  final String text;
  final List<SpeechPart> parts;
  int part;
  int chunk;
  final double? rate;
}
