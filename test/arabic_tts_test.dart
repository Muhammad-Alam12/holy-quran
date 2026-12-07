import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/utils/arabic_tts.dart';

/// Pausal (waqf) form of the last word before text-to-speech.
void main() {
  group('Pausal form (waqf) of the final word', () {
    test('kasra / fatha / damma become sukun', () {
      // Bundled Uthmani text of al-Fatiha.
      expect(ArabicTts.prepare('ٱلرَّحِيمِ'), 'الرَّحِيمْ'); // ar-raheem
      expect(
        ArabicTts.prepare('ٱلۡعَٰلَمِينَ'),
        'الْعَٰلَمِينْ',
      ); // al-aalameen
      expect(ArabicTts.prepare('ٱلدِّينِ'), 'الدِّينْ');
      expect(ArabicTts.prepare('نَسۡتَعِينُ'), 'نَسْتَعِينْ');
    });

    test('kasra / damma tanween become sukun', () {
      expect(ArabicTts.pausal('قَدِيرٌ'), 'قَدِيرْ');
      expect(ArabicTts.pausal('عَظِيمٍ'), 'عَظِيمْ');
    });

    test('fatha tanween becomes a long aa (alif kept)', () {
      expect(ArabicTts.pausal('عَلِيمًا'), 'عَلِيمَا');
      expect(ArabicTts.pausal('حَقًّا'), 'حَقَّا');
      expect(ArabicTts.pausal('سَمَاءً'), 'سَمَاءَا');
    });

    test('ta marbuta becomes a stopped ha', () {
      expect(ArabicTts.pausal('رَحْمَةً'), 'رَحْمَهْ');
      expect(ArabicTts.pausal('رَحْمَةٌ'), 'رَحْمَهْ');
      expect(ArabicTts.pausal('ٱلصَّلَوٰةِ'), 'ٱلصَّلَوٰهْ');
    });

    test('long vowels and existing sukun stay', () {
      expect(ArabicTts.pausal('مُوسَىٰ'), 'مُوسَىٰ');
      expect(ArabicTts.pausal('قَالُوا'), 'قَالُوا');
      expect(ArabicTts.pausal('فِي'), 'فِي');
      expect(ArabicTts.pausal('لَمْ'), 'لَمْ');
    });

    test('shadda is kept', () {
      expect(ArabicTts.pausal('ٱلۡحَقِّ'), 'ٱلۡحَقّْ');
    });

    test('only the last word changes', () {
      expect(
        ArabicTts.prepare('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ'),
        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمْ',
      );
    });
  });

  group('Markers are not spoken', () {
    test('waqf signs, ayah-end sign and numbers are removed', () {
      final s = ArabicTts.prepare(
        'ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدٗى لِّلۡمُتَّقِينَ ۝٢',
      );
      expect(s.contains('ۛ'), isFalse);
      expect(s.contains('۝'), isFalse);
      expect(s.contains('٢'), isFalse);
      expect(s.endsWith('لِّلْمُتَّقِينْ'), isTrue);
    });

    test('several ayat become separate segments, each in pausal form', () {
      final parts = ArabicTts.segments(
        'ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ۝٢ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ۝٣',
      );
      expect(parts, [
        'الْحَمْدُ لِلَّهِ رَبِّ الْعَٰلَمِينْ',
        'الرَّحْمَٰنِ الرَّحِيمْ',
      ]);
    });
  });
}
