import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/utils/arabic_tts.dart';

/// Marks in canonical order (the mushaf writes shadda before the vowel).
String norm(String s) {
  const ccc = {
    '\u064B': 27, '\u064C': 28, '\u064D': 29, '\u064E': 30, //
    '\u064F': 31, '\u0650': 32, '\u0651': 33, '\u0652': 34,
    '\u0653': 230, '\u0654': 230, '\u0655': 220,
  };
  final out = StringBuffer();
  final run = <String>[];
  for (final ch in s.split('')) {
    if (ccc.containsKey(ch)) {
      run.add(ch);
    } else {
      run.sort((a, b) => ccc[a]!.compareTo(ccc[b]!));
      out
        ..writeAll(run)
        ..write(ch);
      run.clear();
    }
  }
  run.sort((a, b) => ccc[a]!.compareTo(ccc[b]!));
  out.writeAll(run);
  return out.toString();
}

void eq(String actual, String expected) => expect(norm(actual), norm(expected));

String ayah(int s, int a) {
  final d = jsonDecode(
    File('assets/quran/chapters/$s.json').readAsStringSync(),
  );
  return (d['verses'] as List).firstWhere((v) => v['id'] == a)['text'];
}

/// v1.7.3: Arabic reading rules the engine cannot see in the script.
void main() {
  group('Dagger alif is a long aa', () {
    test('مَٰلِكِ / ٱلصَّلَوٰةَ / عَلَىٰ', () {
      expect(ArabicTts.clean('مَٰلِكِ'), 'مَالِكِ');
      expect(ArabicTts.clean('ٱلصَّلَوٰةَ'), 'الصَّلَاةَ');
      expect(ArabicTts.clean('عَلَىٰ'), 'عَلَى');
      expect(ArabicTts.clean('ٱلرَّـٰكِعِينَ'), 'الرَّاكِعِينَ');
    });
    test('Hamza on a tatweel keeps its seat', () {
      expect(ArabicTts.clean('يَـُٔودُهُۥ'), 'يَئُودُهُو');
    });
  });

  group('Hamzat al-wasl', () {
    test('ibtida: a / i / u', () {
      expect(ArabicTts.wasl('ٱللَّهُ'), 'أَللَّهُ');
      expect(ArabicTts.wasl('ٱهۡدِنَا'), 'إِهۡدِنَا');
      expect(ArabicTts.wasl('ٱدۡعُواْ'), 'أُدۡعُواْ');
    });
    test('wasl joins the words and drops the sun lam', () {
      eq(ArabicTts.prepare(ayah(1, 1)), 'بِسْمِلَّهِرَّحْمَانِرَّحِيمْ');
      eq(ArabicTts.prepare(ayah(1, 4)), 'مَالِكِ يَوْمِدِّينْ');
    });
    test('long vowel shortened, tanween takes noon kasra', () {
      eq(ArabicTts.prepare(ayah(81, 1)), 'إِذَشَّمْسُ كُوِّرَتْ');
      eq(ArabicTts.prepare('نُوحٌ ٱبۡنَهُۥ'), 'نُوحُنِبْنَهْ');
      expect(
        ArabicTts.prepare('وَأَقِيمُواْ ٱلصَّلَوٰةَ'),
        'وَأَقِيمُصَّلَاهْ',
      );
    });
    test('a prefix before the wasla', () {
      eq(ArabicTts.prepare('بِٱلۡغَيۡبِ'), 'بِلْغَيْبْ');
      eq(ArabicTts.prepare('وَٱتَّقُواْ'), 'وَتَّقُو');
    });
    test('no join after a stop: the next phrase starts with a vowel', () {
      eq(ArabicTts.prepare('عَلِيمٌۚ ٱللَّهُ'), 'عَلِيمْ، أَللَّهْ');
    });
    test('unvowelled dua text is left alone', () {
      eq(ArabicTts.prepare('بسم الله'), 'بسم الله');
    });
  });
}
