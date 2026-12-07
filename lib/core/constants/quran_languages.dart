/// A translation that is bundled under assets/quran/chapters/<code>/.
class QuranLanguage {
  const QuranLanguage({
    required this.code,
    required this.label,
    required this.isRtl,
    required this.sourceNote,
  });

  final String code;

  /// English name; shown through `.tr` (انگریزی / اردو in the Urdu UI).
  final String label;
  final bool isRtl;
  final String sourceNote;
}

/// Languages bundled in Phase 1.
///
/// 'en' is read straight from the primary chapter files
/// (assets/quran/chapters/<n>.json), whose `translation` field is English.
/// Every other language is read from its own folder.
///
/// To add another language from your quran_data folder (bn, es, fr, id,
/// ru, sv, tr, zh): copy chapters/<code>/ into assets/quran/chapters/<code>/,
/// declare the folder in pubspec.yaml, and add an entry here.
class QuranLanguages {
  QuranLanguages._();

  static const String primaryCode = 'en';

  static const List<QuranLanguage> all = [
    QuranLanguage(
      code: 'en',
      label: 'English',
      isRtl: false,
      sourceNote: 'quran-json v3.1.2 (English)',
    ),
    QuranLanguage(
      code: 'ur',
      label: 'Urdu',
      isRtl: true,
      sourceNote: 'quran-json v3.1.2 (Urdu)',
    ),
  ];

  static QuranLanguage byCode(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => all.first);
}
