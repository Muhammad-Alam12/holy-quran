/// All bundled asset paths live here so content files can be
/// swapped or extended without touching feature code.
class AssetPaths {
  AssetPaths._();

  static const String quranRoot = 'assets/quran';

  /// Index of all 114 surahs (id, name, transliteration, type, total_verses).
  static const String surahIndex = '$quranRoot/surahs_index.json';

  /// Primary source: Arabic text + transliteration (+ English translation).
  static String chapter(int surahId) => '$quranRoot/chapters/$surahId.json';

  /// Translation file for a language folder, e.g. chapters/ur/2.json.
  static String translatedChapter(String lang, int surahId) =>
      '$quranRoot/chapters/$lang/$surahId.json';

  /// Index with translated surah names, e.g. chapters/en/index.json.
  static String translatedIndex(String lang) =>
      '$quranRoot/chapters/$lang/index.json';

  static const String duaRoot = 'assets/duas';

  /// Dua library index: id, name, category, lines, opening.
  static const String duaIndex = '$duaRoot/index.json';

  /// Curated collections (ordered dua ids) shown on the Duas home.
  static const String duaCollections = '$duaRoot/collections.json';

  /// One dua / ziyarat text.
  static String duaText(int id) => '$duaRoot/texts/$id.json';

  static const String dataRoot = 'assets/data';
  static const String masumeen = '$dataRoot/masumeen.json';
  static const String shiaEvents = '$dataRoot/shia_events.json';
}
