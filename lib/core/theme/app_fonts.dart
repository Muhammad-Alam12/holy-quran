import 'package:flutter/widgets.dart';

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

  /// Style for a block of Urdu reading text at [size] (the size a Latin
  /// translation would use).
  static TextStyle urduReadingStyle(double size, {Color? color}) => TextStyle(
    fontFamily: urduReading,
    fontFamilyFallback: const [urdu],
    fontSize: size + nastaliqBoost,
    height: nastaliqHeight,
    color: color,
  );
}
