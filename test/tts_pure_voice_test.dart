import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/tts_service.dart';
import 'package:shia_companion/core/widgets/reader_actions.dart';

/// v1.6.0: each language is read with its own pure voice — Arabic only with
/// the Arabic voice, Urdu only with the Urdu voice, English only with the
/// English voice. No switching to another language's voice mid-text.
void main() {
  group('pure voice plan', () {
    test('Arabic text uses only the Arabic voice', () {
      final plan = TtsService.plan(
        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nالْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
        'ar-SA',
      );
      expect(plan, isNotEmpty);
      expect(plan.map((p) => p.language).toSet(), {'ar-SA'});
    });

    test('Urdu with Arabic words inside uses only the Urdu voice', () {
      final plan = TtsService.plan(
        'اے ایمان والو، رَاعِنَا نہ کہا کرو اور ٱللَّهِ کا ذکر کرو',
        'ur-PK',
      );
      expect(plan, isNotEmpty);
      expect(plan.map((p) => p.language).toSet(), {'ur-PK'});
      expect(plan.map((p) => p.text).join(' '), contains('رَاعِنَا'));
    });

    test('Urdu keeps honorifics and Muqatta\'at read in Urdu', () {
      final h = TtsService.plan('محمدؐ اللہ کے رسول ہیں', 'ur-PK');
      expect(h.single.language, 'ur-PK');
      expect(h.single.text, contains('صلی اللہ علیہ وآلہ وسلم'));
      final m = TtsService.plan('ح م', 'ur-PK');
      expect(m.single.language, 'ur-PK');
      expect(m.single.text, 'حا میم');
    });

    test('English text uses only the English voice', () {
      final plan = TtsService.plan(
        'In the name of Allah, the Beneficent, the Merciful.',
        'en-US',
      );
      expect(plan.map((p) => p.language).toSet(), {'en-US'});
    });

    test('empty text plans nothing', () {
      expect(TtsService.plan('   ', 'ur-PK'), isEmpty);
      expect(TtsService.plan('', 'en-US'), isEmpty);
    });
  });

  group('whole text listen items', () {
    test('one item per language the text has, each with its pure voice', () {
      final t = WholeText.join(
        arabic: ['بِسْمِ اللَّهِ', null, ''],
        urdu: ['اللہ کے نام سے'],
        english: const [],
      );
      expect(t.english, isNull);
      expect(t.items.map((i) => i.language), ['ar-SA', 'ur-PK']);
    });

    test('lines are joined with new lines', () {
      final t = WholeText.join(english: ['One', ' Two ']);
      expect(t.english, 'One\nTwo');
      expect(t.items.single.language, 'en-US');
      expect(const WholeText().isEmpty, isTrue);
    });
  });
}
