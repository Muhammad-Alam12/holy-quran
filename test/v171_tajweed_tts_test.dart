import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/tts_service.dart';
import 'package:shia_companion/core/utils/arabic_tts.dart';

/// v1.7.1: Tajweed-aware speech text for the Arabic TTS. Every input is
/// copied from the bundled Uthmani (Hafs) mushaf text. The displayed text is
/// never changed; these strings only go to the speech engine.
String ayah(int surah, int verse) {
  final f = File('assets/quran/chapters/$surah.json');
  final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  final v = (d['verses'] as List).firstWhere((v) => v['id'] == verse);
  return v['text'] as String;
}

/// Puts each letter's marks in Unicode canonical order, so a test typed
/// as vowel + shadda matches the mushaf's shadda + vowel.
String norm(String s) {
  const ccc = {
    '\u064B': 27, '\u064C': 28, '\u064D': 29, '\u064E': 30, //
    '\u064F': 31, '\u0650': 32, '\u0651': 33, '\u0652': 34,
    '\u0653': 230, '\u0654': 230, '\u0655': 220, '\u0670': 35,
  };
  final out = StringBuffer();
  final run = <String>[];
  void flush() {
    run.sort((a, b) => ccc[a]!.compareTo(ccc[b]!));
    out.writeAll(run);
    run.clear();
  }

  for (final ch in s.split('')) {
    if (ccc.containsKey(ch)) {
      run.add(ch);
    } else {
      flush();
      out.write(ch);
    }
  }
  flush();
  return out.toString();
}

void main() {
  group('Noon sakinah and tanween', () {
    test('Idgham without ghunnah (ر): مِن رَّبِّهِمۡ → mir-rabbihim', () {
      expect(ArabicTts.assimilate('مِن رَّبِّهِمْ'), 'مِرَّبِّهِمْ');
    });
    test('Idgham of tanween (ر): غَفُورٌ رَّحِيمٌ → ghafoorur-raheem', () {
      expect(
        ArabicTts.prepare('إِنَّ ٱللَّهَ غَفُورٌ رَّحِيمٌ'),
        'إِنَّلَّهَ غَفُورُرَّحِيمْ',
      );
    });
    test('Idgham of fatha tanween drops its alif seat (هُدًى لِّلۡ)', () {
      expect(
        ArabicTts.assimilate('هُدًى لِّلْمُتَّقِينَ'),
        'هُدَلِّلْمُتَّقِينَ',
      );
    });
    test('Idgham with ghunnah (م): مِن مِّثۡقَالِ → mim-mithqaali', () {
      expect(ArabicTts.assimilate('مِن مِّثْقَالِ'), 'مِمِّثْقَالِ');
    });
    test('Iqlab: مِنۢ بَعۡدِ → mim ba\'di', () {
      expect(ArabicTts.prepare('مِنۢ بَعۡدِ'), 'مِمْ بَعْدْ');
    });
    test('Iqlab on tanween: سَمِيعُۢ بَصِيرٌ → samee\'um baseer', () {
      expect(
        ArabicTts.prepare('إِنَّ ٱللَّهَ سَمِيعُۢ بَصِيرٌ'),
        'إِنَّلَّهَ سَمِيعُمْ بَصِيرْ',
      );
    });
    test('Izhar keeps the noon (noon with sukun is never merged)', () {
      expect(ArabicTts.assimilate('مَنْ ءَامَنَ'), 'مَنْ ءَامَنَ');
    });
    test('Ikhfa and idgham naqis (no shadda) are left to the engine', () {
      expect(ArabicTts.assimilate('مَن يَشَآءُ'), 'مَن يَشَآءُ');
      expect(ArabicTts.assimilate('مِن قَبْلُ'), 'مِن قَبْلُ');
    });
  });

  group('Meem sakinah', () {
    test('Idgham shafawi: لَهُم مَّا → lahum-maa', () {
      expect(ArabicTts.assimilate('لَهُم مَّا'), 'لَهُمَّا');
    });
    test('Ikhfa shafawi (م before ب) is kept', () {
      expect(
        ArabicTts.assimilate('تَرْمِيهِم بِحِجَارَةٍ'),
        'تَرْمِيهِم بِحِجَارَةٍ',
      );
    });
    test('Izhar shafawi (meem with sukun) is kept', () {
      expect(ArabicTts.assimilate('لَكُمْ فِيهَا'), 'لَكُمْ فِيهَا');
    });
  });

  group('Other assimilation the mushaf marks', () {
    test('Lam into ra: قُل رَّبِّ → qur-rabbi', () {
      expect(ArabicTts.assimilate('قُل رَّبِّ'), 'قُرَّبِّ');
    });
    test('Dal into ta: قَد تَّبَيَّنَ → qat-tabayyana', () {
      expect(ArabicTts.assimilate('قَد تَّبَيَّنَ'), 'قَتَّبَيَّنَ');
    });
    test('Long vowel letters never merge', () {
      expect(ArabicTts.assimilate('قَالُوا رَّبَّنَا'), 'قَالُوا رَّبَّنَا');
    });
  });

  group('Uthmani letters and marks', () {
    test('Small yaa ۧ is read as a long ee (ٱلنَّبِيِّـۧنَ)', () {
      expect(ArabicTts.prepare('ٱلنَّبِيِّـۧنَ'), 'أَلنَّبِيِّينْ');
    });
    test('Small noon ۨ is read (نُـۨجِي → nunjee)', () {
      expect(ArabicTts.tajweed('نُـۨجِي'), contains('ن'));
      expect(ArabicTts.prepare('نُـۨجِي').contains('\u06E8'), isFalse);
    });
    test('Silent alif ۠ dropped in wasl, read at a stop (أَنَا۠)', () {
      expect(ArabicTts.prepare('وَأَنَا۠ بَرِيٓءٌ'), 'وَأَنَ بَرِيٓءْ');
      expect(ArabicTts.prepare('وَمَآ أَنَا۠'), 'وَمَآ أَنَا');
    });
    test('Madd silah dropped at a stop (رَبِّهِۦ → rabbih)', () {
      expect(ArabicTts.prepare('مِن رَّبِّهِۦ'), 'مِرَّبِّهْ');
    });
    test('Madd silah kept in wasl (إِنَّهُۥ كَانَ → innahoo kaana)', () {
      expect(ArabicTts.prepare('إِنَّهُۥ كَانَ'), 'إِنَّهُو كَانْ');
    });
    test('Shadda, sukun, maddah, hamza and dagger alif are kept', () {
      final s = ArabicTts.prepare('ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ');
      expect(s, 'أَلْحَمْدُ لِلَّهِ رَبِّلْعَالَمِينْ');
      expect(
        norm(ArabicTts.prepare('وَلَا ٱلضَّآلِّينَ')),
        norm('وَلَضَّآلِّينْ'),
      );
      expect(ArabicTts.prepare('ءَامَنُوا'), contains('ء'));
    });
  });

  group('Waqf and ibtida (stop signs)', () {
    test('Stops at ۚ with pausal form and a breath', () {
      expect(
        ArabicTts.prepare('لَا رَيۡبَۛ فِيهِۛ هُدٗى لِّلۡمُتَّقِينَ'),
        isNot(contains('،')),
      );
      expect(
        ArabicTts.prepare('وَٱللَّهُ عَلِيمٌۚ وَهُوَ ٱلۡحَكِيمُ'),
        'وَلَّهُ عَلِيمْ، وَهُوَلْحَكِيمْ',
      );
    });
    test('Continues over ۖ (wasl preferred)', () {
      expect(
        ArabicTts.prepare('فَمَن تَبِعَ هُدَايَ فَلَا خَوۡفٌ عَلَيۡهِمۡ'),
        isNot(contains('،')),
      );
      // Tanween into م, then noon into ر: aayatum-mir-rabbihee faqul.
      expect(
        norm(ArabicTts.prepare('ءَايَةٌ مِّن رَّبِّهِۦۖ فَقُلۡ')),
        norm('ءَايَتُمِّرَّبِّهِي فَقُلْ'),
      );
    });
    test('Saktah ۜ stops without idgham (مَنۡۜ رَاقٍ)', () {
      expect(ArabicTts.prepare('وَقِيلَ مَنۡۜ رَاقٍ'), 'وَقِيلَ مَنْ، رَاقْ');
    });
    test('No merging across a stop', () {
      final s = ArabicTts.prepare('عَلِيمٌۚ رَّبُّكُمۡ');
      expect(s, startsWith('عَلِيمْ، '));
    });
  });

  group('Real ayat from the bundled mushaf', () {
    test('Al-Fatiha 1:1', () {
      expect(
        norm(ArabicTts.prepare(ayah(1, 1))),
        norm('بِسْمِلَّهِرَّحْمَانِرَّحِيمْ'),
      );
    });
    test(
      'Al-Baqarah 2:5: hudam-mir-rabbihim (tanween into م, noon into ر)',
      () {
        final s = norm(ArabicTts.prepare(ayah(2, 5)));
        expect(s, contains(norm('هُدَمِّرَّبِّهِمْ')));
        expect(s, endsWith(norm('هُمُلْمُفْلِحُونْ')));
      },
    );
    test('Al-Ikhlas 112:4: yakul-lahoo, and no iqlab at the final stop', () {
      final s = norm(ArabicTts.prepare(ayah(112, 4)));
      expect(s, contains(norm('يَكُلَّهُو')));
      expect(s, endsWith(norm('أَحَدْ')));
    });
    test('Every ayah prepares without leftover Uthmani signs', () {
      final leftovers = RegExp('[\u06D6-\u06ED\u0671\u0640\u08F0-\u08F2]');
      var count = 0;
      for (var s = 1; s <= 114; s++) {
        final f = File('assets/quran/chapters/$s.json');
        final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final v in d['verses'] as List) {
          final out = ArabicTts.prepare(v['text'] as String);
          expect(out.trim(), isNotEmpty, reason: '$s:${v['id']}');
          expect(
            leftovers.hasMatch(out),
            isFalse,
            reason: '$s:${v['id']} → $out',
          );
          count++;
        }
      }
      expect(count, 6236);
    });
    test('The displayed text is not changed', () {
      final before = ayah(2, 5);
      ArabicTts.prepare(before);
      expect(ayah(2, 5), before);
    });
  });

  group('Engine', () {
    test("Google's neural engine is preferred when installed", () {
      expect(
        TtsService.pickEngine(['com.samsung.SMT', 'com.google.android.tts']),
        'com.google.android.tts',
      );
      expect(TtsService.pickEngine(['com.samsung.SMT']), isNull);
    });
  });
}
