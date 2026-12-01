/// One ayah. [arabic] is the exact text from the provided JSON.
class Ayah {
  const Ayah({
    required this.surahId,
    required this.number,
    required this.arabic,
    this.transliteration,
    this.translation,
  });

  final int surahId;
  final int number;
  final String arabic;
  final String? transliteration;

  /// Null when no translation file is available for the selected language.
  final String? translation;

  String get key => '$surahId:$number';
}
