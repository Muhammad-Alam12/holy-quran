import 'package:flutter/widgets.dart';

import 'app_typography.dart';

/// Font family names declared in pubspec.yaml.
class AppFonts {
  AppFonts._();

  /// Used ONLY for Quranic Arabic text (supports Uthmani marks).
  static const String quran = 'AmiriQuran';

  /// General Arabic UI text (surah names, headings).
  static const String arabic = 'Amiri';

  /// Urdu interface text (buttons, navigation, labels, chips): Noto Naskh
  /// Arabic stays legible at small sizes where Nastaliq does not.
  static const String urdu = 'NotoNaskhArabic';

  /// Urdu reading text (translations of Quran, duas, ziyarat, Nahj al-Balagha,
  /// hadith; biographies and calendar descriptions): Noto Nastaliq Urdu.
  static const String urduReading = 'NotoNastaliqUrdu';

  /// Nastaliq needs a tall line box: the font's own ascent+descent is 2.5 em.
  static const double nastaliqHeight = 2.25;

  /// Nastaliq looks about two sizes smaller than Naskh at the same size.
  static const double nastaliqBoost = 2;

  /// Style for a block of Urdu reading text in the reader's chosen Urdu
  /// font. Without [size] it uses the Urdu text size from Settings; a fixed
  /// [size] (the size a Latin text would use) moves with that slider.
  static TextStyle urduReadingStyle(double? size, {Color? color}) =>
      AppTypography.fromSettings().urdu(size: size, color: color);

  /// English reading text (translations) in the chosen English font.
  static TextStyle englishReadingStyle({
    double? size,
    Color? color,
    FontStyle? fontStyle,
  }) => AppTypography.fromSettings().english(
    size: size,
    color: color,
    fontStyle: fontStyle,
  );

  /// Quranic Arabic in the chosen Quran font.
  static TextStyle quranStyle({double? size, Color? color, double? height}) =>
      AppTypography.fromSettings().quran(
        size: size,
        color: color,
        height: height,
      );
}
