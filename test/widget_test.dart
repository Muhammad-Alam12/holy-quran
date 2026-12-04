import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/utils/arabic_utils.dart';

void main() {
  group('ArabicUtils.searchKey', () {
    test('Uthmani and plain spellings match', () {
      // Uthmani form as it appears in the bundled JSON (1:3).
      const uthmani = 'ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';
      expect(
        ArabicUtils.searchKey(uthmani)
            .contains(ArabicUtils.searchKey('الرحمن')),
        isTrue,
      );
    });

    test('Arabic-Indic digits', () {
      expect(ArabicUtils.toArabicDigits(255), '٢٥٥');
    });
  });
}
