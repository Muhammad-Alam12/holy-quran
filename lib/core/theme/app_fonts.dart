import 'package:get/get.dart';

import '../services/settings_service.dart';

/// One selectable font.
class FontOption {
  const FontOption(this.family, this.label, this.license);
  final String family;
  final String label;
  final String license;
}

/// Font families declared in pubspec.yaml, and the user's current choice.
///
/// The getters read the live selection from [SettingsService], so every
/// widget that rebuilds picks up a new font immediately.
class AppFonts {
  AppFonts._();

  static const String defaultQuran = 'AmiriQuran';
  static const String defaultUrdu = 'NotoNastaliqUrdu';
  static const String defaultEnglish = 'Poppins';

  /// Quran-compatible Arabic fonts (full harakat, Quranic annotation marks).
  static const List<FontOption> quranFonts = [
    FontOption('AmiriQuran', 'Amiri Quran', 'SIL OFL 1.1'),
    FontOption('ScheherazadeNew', 'Scheherazade New', 'SIL OFL 1.1'),
    FontOption('NotoNaskhArabic', 'Noto Naskh Arabic', 'SIL OFL 1.1'),
    FontOption('Amiri', 'Amiri', 'SIL OFL 1.1'),
  ];

  static const List<FontOption> urduFonts = [
    FontOption('NotoNastaliqUrdu', 'Noto Nastaliq Urdu', 'SIL OFL 1.1'),
    FontOption('Gulzar', 'Gulzar', 'SIL OFL 1.1'),
    FontOption('NotoNaskhArabic', 'Noto Naskh Arabic', 'SIL OFL 1.1'),
    FontOption('NotoSansArabic', 'Noto Sans Arabic', 'SIL OFL 1.1'),
  ];

  static const List<FontOption> englishFonts = [
    FontOption('Poppins', 'Poppins', 'SIL OFL 1.1'),
    FontOption('Inter', 'Inter', 'SIL OFL 1.1'),
    FontOption('Roboto', 'Roboto', 'SIL OFL 1.1'),
    FontOption('Lato', 'Lato', 'SIL OFL 1.1'),
    FontOption('Merriweather', 'Merriweather', 'SIL OFL 1.1'),
  ];

  static SettingsService? get _s =>
      Get.isRegistered<SettingsService>() ? Get.find<SettingsService>() : null;

  /// Quranic and dua Arabic text.
  static String get quran => _s?.quranFont.value ?? defaultQuran;

  /// Arabic headings and names (follows the Quran font choice, except that
  /// Amiri Quran falls back to Amiri, which has a bold face for headings).
  static String get arabic {
    final q = quran;
    return q == 'AmiriQuran' ? 'Amiri' : q;
  }

  /// Urdu text (translations and Urdu UI).
  static String get urdu => _s?.urduFont.value ?? defaultUrdu;

  /// Latin UI and English translations.
  static String get english => _s?.englishFont.value ?? defaultEnglish;

  /// Nastaliq needs more line height than Naskh.
  static double get urduHeight => urdu == 'NotoNastaliqUrdu' ? 2.1 : 1.8;
}
