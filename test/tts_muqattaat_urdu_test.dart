import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/tts_service.dart';
import 'package:shia_companion/core/utils/arabic_tts.dart';
import 'package:shia_companion/core/utils/urdu_tts.dart';

/// v1.5.0: Huroof al-Muqatta'at are spelled out, Urdu translations read
/// honorifics and Arabic words properly.
void main() {
  group('Muqatta\'at in the Arabic (bundled Uthmani text)', () {
    final cases = {
      'الٓمٓ': 'أَلِفْ لَامْ مِيمْ',
      'الٓمٓصٓ': 'أَلِفْ لَامْ مِيمْ صَادْ',
      'الٓمٓرۚ': 'أَلِفْ لَامْ مِيمْ رَا',
      'كٓهيعٓصٓ': 'كَافْ هَا يَا عَيْنْ صَادْ',
      'طه': 'طَا هَا',
      'طسٓمٓ': 'طَا سِينْ مِيمْ',
      'يسٓ': 'يَا سِينْ',
      'حمٓ': 'حَا مِيمْ',
      'عٓسٓقٓ': 'عَيْنْ سِينْ قَافْ',
    };
    cases.forEach((input, spoken) {
      test(input, () => expect(ArabicTts.prepare(input), spoken));
    });

    test('opening letters followed by the ayah', () {
      expect(
        ArabicTts.prepare('الٓرۚ تِلۡكَ ءَايَٰتُ ٱلۡكِتَٰبِ ٱلۡحَكِيمِ'),
        'أَلِفْ لَامْ رَا تِلْكَ ءَايَٰتُ الْكِتَٰبِ الْحَكِيمْ',
      );
      expect(
        ArabicTts.prepare('قٓۚ وَٱلۡقُرۡءَانِ ٱلۡمَجِيدِ'),
        startsWith('قَافْ وَ'),
      );
      expect(
        ArabicTts.prepare('نٓۚ وَٱلۡقَلَمِ وَمَا يَسۡطُرُونَ'),
        startsWith('نُونْ '),
      );
      expect(ArabicTts.prepare('صٓۚ وَٱلۡقُرۡءَانِ'), startsWith('صَادْ '));
    });

    test('ordinary vowelled words are not spelled', () {
      expect(ArabicTts.prepare('أَلَمۡ تَرَ'), 'أَلَمْ تَرْ');
      expect(ArabicTts.prepare('وَٱلۡقَلَمِ'), 'وَالْقَلَمْ');
    });

    test('small waw / yaa become long vowels', () {
      expect(ArabicTts.clean('لَهُۥ'), 'لَهُو');
      expect(ArabicTts.clean('بِهِۦ'), 'بِهِي');
    });
  });

  group('Urdu translation', () {
    test('Muqatta\'at at the start are spelled with letter names', () {
      expect(UrduTts.expandMuqattaat('ح م'), 'حا میم');
      expect(UrduTts.expandMuqattaat('ع س ق'), 'عین سین قاف');
      expect(UrduTts.expandMuqattaat('ک، ہ، ی، ع، ص'), 'کاف، ہا، یا، عین، صاد');
      expect(UrduTts.expandMuqattaat('طٰہٰ'), 'طا ہا');
      expect(UrduTts.expandMuqattaat('یٰس'), 'یا سین');
      expect(UrduTts.expandMuqattaat('الم'), 'الف لام میم');
      expect(UrduTts.expandMuqattaat('الف ل م'), 'الف لام میم');
      expect(
        UrduTts.expandMuqattaat('ا ل ر، یہ اُس کتاب کی آیات ہیں'),
        'الف لام را، یہ اُس کتاب کی آیات ہیں',
      );
      expect(
        UrduTts.expandMuqattaat('ق، قسم ہے قرآن مجید کی'),
        'قاف، قسم ہے قرآن مجید کی',
      );
      expect(UrduTts.expandMuqattaat('الف لام میم'), 'الف لام میم');
    });

    test('ordinary Urdu is left alone', () {
      const t = 'تعریف اللہ ہی کے لیے ہے جو تمام کائنات کا رب ہے';
      expect(UrduTts.expandMuqattaat(t), t);
      expect(UrduTts.expandMuqattaat('و ہ لوگ'), 'و ہ لوگ');
    });

    test('honorifics are read in full', () {
      expect(UrduTts.expandHonorifics('محمدؐ'), 'محمد صلی اللہ علیہ وآلہ وسلم');
      expect(UrduTts.expandHonorifics('زکریاؑ پر'), 'زکریا علیہ السلام پر');
    });

    test('Arabic words inside Urdu stay with the Urdu voice (pure)', () {
      final parts = UrduTts.parts('اے ایمان والو، رَاعِنَا نہ کہا کرو');
      expect(parts.map((p) => p.language), ['ur-PK']);
      expect(parts.single.text, contains('رَاعِنَا'));
      expect(UrduTts.parts('یہ اللہ کی کتاب ہے').single.language, 'ur-PK');
    });

    test('Urdu with no rare letters is still detected as Urdu', () {
      expect(TtsService.detectLanguage('الف لام میم'), 'ur-PK');
      expect(TtsService.detectLanguage('ح م'), 'ar-SA'); // passed explicitly
      expect(TtsService.detectLanguage('بِسۡمِ ٱللَّهِ'), 'ar-SA');
    });

    test('plan reads Muqatta\'at and Arabic parts for the Urdu voice', () {
      final plan = TtsService.plan('ح م', 'ur-PK');
      expect(plan.single.text, 'حا میم');
    });
  });

  test('picks the most natural installed voice', () {
    final v = TtsService.pickVoice([
      {
        'name': 'ar-xa-x-arc-network',
        'locale': 'ar',
        'quality': 'very high',
        'network_required': '1',
        'features': '',
      },
      {
        'name': 'ar-xa-x-arz-local',
        'locale': 'ar',
        'quality': 'very high',
        'network_required': '0',
        'features': '',
      },
      {
        'name': 'ar-xa-x-old',
        'locale': 'ar',
        'quality': 'normal',
        'network_required': '0',
        'features': '',
      },
      {
        'name': 'ur-pk-x-cfn-local',
        'locale': 'ur-PK',
        'quality': 'high',
        'network_required': '0',
        'features': '',
      },
    ], 'ar-SA');
    expect(v!['name'], 'ar-xa-x-arz-local');
  });
}
