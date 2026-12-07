@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/features/ai_chat/groq_service.dart';

/// Real request to Groq through the app's own client. Runs only when a key
/// is passed at test time (never stored in the repo):
///   flutter test test/groq_live_test.dart --dart-define=GROQ_LIVE=true
void main() {
  test(
    'Groq streams an answer with the built-in key',
    () async {
      final g = GroqService();
      final buf = StringBuffer();
      await for (final t in g.streamChat([
        ChatMessage(
          'user',
          'In one short sentence: what is Surah Al-Ikhlas about?',
        ),
      ], context: 'Quran 112:1 — قُلْ هُوَ ٱللَّهُ أَحَدٌ')) {
        buf.write(t);
      }
      expect(buf.toString().trim(), isNotEmpty);
      // ignore: avoid_print
      print('Groq answer: ${buf.toString().trim()}');
    },
    skip: const bool.fromEnvironment('GROQ_LIVE')
        ? false
        : 'live test: --dart-define=GROQ_LIVE=true',
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
