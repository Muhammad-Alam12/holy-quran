import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/settings_service.dart';
import 'app_fonts.dart';

/// A bundled font the reader can pick for one of the three text families.
class FontOption {
  const FontOption({
    required this.key,
    required this.label,
    required this.family,
    this.height,
    this.boost = 0,
    this.urduLabel,
  });

  /// Stored in settings; equals the pubspec family name.
  final String key;

  /// Name shown in the picker (the font's own name, a brand name).
  final String label;

  /// The name written in Urdu letters, for the Urdu interface.
  final String? urduLabel;

  /// [label] in the English UI, [urduLabel] in the Urdu UI.
  String get displayLabel =>
      (Get.locale?.languageCode == 'ur' ? urduLabel : null) ?? label;
  final String family;

  /// Line height multiplier the face needs so marks never clip.
  final double? height;

  /// Points added to the nominal size (Nastaliq looks smaller than Naskh).
  final double boost;
}

/// The fonts offered for Urdu, English and Quranic Arabic text. All are
/// SIL OFL fonts bundled under assets/fonts (see assets/fonts/FONTS.md).
class AppFontChoices {
  AppFontChoices._();

  static const urdu = <FontOption>[
    FontOption(
      key: 'NotoNastaliqUrdu',
      label: 'نوٹو نستعلیق اردو',
      family: AppFonts.urduReading,
      height: AppFonts.nastaliqHeight,
      boost: AppFonts.nastaliqBoost,
    ),
    FontOption(
      key: 'Gulzar',
      label: 'گلزار',
      family: 'Gulzar',
      height: 2.3,
      boost: AppFonts.nastaliqBoost,
    ),
    FontOption(
      key: 'NotoNaskhArabic',
      label: 'نوٹو نسخ عربی',
      family: AppFonts.urdu,
      height: 1.8,
    ),
    FontOption(
      key: 'NotoSansArabic',
      label: 'نوٹو سانس عربی',
      family: 'NotoSansArabic',
      height: 1.8,
    ),
  ];

  static const english = <FontOption>[
    FontOption(
      key: 'Roboto',
      label: 'Roboto',
      urduLabel: 'روبوٹو',
      family: 'Roboto',
    ),
    FontOption(
      key: 'Inter',
      label: 'Inter',
      urduLabel: 'انٹر',
      family: 'Inter',
    ),
    FontOption(
      key: 'Poppins',
      label: 'Poppins',
      urduLabel: 'پاپنز',
      family: 'Poppins',
    ),
    FontOption(key: 'Lato', label: 'Lato', urduLabel: 'لاٹو', family: 'Lato'),
    FontOption(
      key: 'Merriweather',
      label: 'Merriweather',
      urduLabel: 'میری ویدر',
      family: 'Merriweather',
    ),
  ];

  static const quran = <FontOption>[
    FontOption(
      key: 'AmiriQuran',
      label: 'Amiri Quran',
      urduLabel: 'امیری قرآن',
      family: AppFonts.quran,
      height: 2.1,
    ),
    FontOption(
      key: 'Amiri',
      label: 'Amiri',
      urduLabel: 'امیری',
      family: 'Amiri',
      height: 2.1,
    ),
    FontOption(
      key: 'ScheherazadeNew',
      label: 'Scheherazade New',
      urduLabel: 'شہرزاد نیو',
      family: 'ScheherazadeNew',
      height: 2.2,
    ),
    FontOption(
      key: 'NotoNaskhArabic',
      label: 'Noto Naskh Arabic',
      urduLabel: 'نوٹو نسخ عربی',
      family: AppFonts.urdu,
      height: 2.0,
    ),
  ];

  static const defaultUrdu = 'NotoNastaliqUrdu';
  static const defaultEnglish = 'Roboto';
  static const defaultQuran = 'AmiriQuran';

  static FontOption _by(List<FontOption> list, String key) =>
      list.firstWhere((f) => f.key == key, orElse: () => list.first);

  static FontOption urduBy(String key) => _by(urdu, key);
  static FontOption englishBy(String key) => _by(english, key);
  static FontOption quranBy(String key) => _by(quran, key);
}

/// The reader's three independent text families and sizes, carried in the
/// theme so every screen rebuilds the moment one changes. Quranic Arabic,
/// Urdu and English styles never share a family: changing one leaves the
/// other two exactly as they were.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.quranFont,
    required this.urduFont,
    required this.englishFont,
    required this.quranSize,
    required this.urduSize,
    required this.englishSize,
  });

  static const defaults = AppTypography(
    quranFont: FontOption(
      key: 'AmiriQuran',
      label: 'Amiri Quran',
      urduLabel: 'امیری قرآن',
      family: AppFonts.quran,
      height: 2.1,
    ),
    urduFont: FontOption(
      key: 'NotoNastaliqUrdu',
      label: 'نوٹو نستعلیق اردو',
      family: AppFonts.urduReading,
      height: AppFonts.nastaliqHeight,
      boost: AppFonts.nastaliqBoost,
    ),
    englishFont: FontOption(
      key: 'Roboto',
      label: 'Roboto',
      urduLabel: 'روبوٹو',
      family: 'Roboto',
    ),
    quranSize: SettingsService.defaultArabicSize,
    urduSize: SettingsService.defaultUrduSize,
    englishSize: SettingsService.defaultTranslationSize,
  );

  /// The current choice from [SettingsService] (defaults in plain tests).
  factory AppTypography.fromSettings() {
    if (!Get.isRegistered<SettingsService>()) return defaults;
    final s = Get.find<SettingsService>();
    // Every value is read on each call (so an Obx around the caller still
    // rebuilds when one changes); v1.3.1 reuses the last instance while
    // they are unchanged instead of rebuilding it for every ayah / line.
    final key = (
      s.quranFont.value,
      s.urduFont.value,
      s.englishFont.value,
      s.arabicFontSize.value,
      s.urduFontSize.value,
      s.translationFontSize.value,
    );
    final cached = _cache;
    if (cached != null && _cacheKey == key) return cached;
    final t = AppTypography(
      quranFont: AppFontChoices.quranBy(key.$1),
      urduFont: AppFontChoices.urduBy(key.$2),
      englishFont: AppFontChoices.englishBy(key.$3),
      quranSize: key.$4,
      urduSize: key.$5,
      englishSize: key.$6,
    );
    _cache = t;
    _cacheKey = key;
    return t;
  }

  static AppTypography? _cache;
  static Object? _cacheKey;

  static AppTypography of(BuildContext context) =>
      Theme.of(context).extension<AppTypography>() ??
      AppTypography.fromSettings();

  final FontOption quranFont;
  final FontOption urduFont;
  final FontOption englishFont;
  final double quranSize;
  final double urduSize;
  final double englishSize;

  /// Quranic Arabic at [size] (default: the reader's Quran size).
  TextStyle quran({double? size, Color? color, double? height}) => TextStyle(
    fontFamily: quranFont.family,
    fontFamilyFallback: const [AppFonts.quran, AppFonts.arabic],
    fontSize: size ?? quranSize,
    height: height ?? quranFont.height,
    color: color,
  );

  /// Urdu reading text. Without [size] it uses the reader's Urdu size; a
  /// fixed [size] (biographies, calendar notes) moves with the Urdu size
  /// slider by the same amount.
  TextStyle urdu({double? size, Color? color, FontWeight? fontWeight}) {
    final nominal = size == null
        ? urduSize
        : size + (urduSize - SettingsService.defaultUrduSize);
    return TextStyle(
      fontFamily: urduFont.family,
      fontFamilyFallback: const [AppFonts.urdu],
      fontSize: nominal + urduFont.boost,
      height: urduFont.height,
      color: color,
      fontWeight: fontWeight,
    );
  }

  /// English reading text (translations) at the reader's English size.
  TextStyle english({double? size, Color? color, FontStyle? fontStyle}) =>
      TextStyle(
        fontFamily: englishFont.family,
        fontFamilyFallback: const [AppFonts.urdu],
        fontSize: size ?? englishSize,
        height: englishFont.height ?? 1.55,
        color: color,
        fontStyle: fontStyle,
      );

  @override
  AppTypography copyWith({
    FontOption? quranFont,
    FontOption? urduFont,
    FontOption? englishFont,
    double? quranSize,
    double? urduSize,
    double? englishSize,
  }) => AppTypography(
    quranFont: quranFont ?? this.quranFont,
    urduFont: urduFont ?? this.urduFont,
    englishFont: englishFont ?? this.englishFont,
    quranSize: quranSize ?? this.quranSize,
    urduSize: urduSize ?? this.urduSize,
    englishSize: englishSize ?? this.englishSize,
  );

  /// Font choices apply at once: no cross-fade between two families or
  /// sizes while the theme animates.
  @override
  AppTypography lerp(AppTypography? other, double t) =>
      (other == null || t == 0) ? this : other;
}
