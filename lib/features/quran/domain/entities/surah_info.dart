import 'package:get/get.dart';

/// Metadata of one surah, as given by surahs_index.json.
class SurahInfo {
  const SurahInfo({
    required this.id,
    required this.nameArabic,
    required this.transliteration,
    required this.revelationType,
    required this.totalVerses,
    this.translatedName,
  });

  final int id;
  final String nameArabic;
  final String transliteration;

  /// 'meccan' or 'medinan' exactly as in the JSON.
  final String revelationType;
  final int totalVerses;

  /// Surah meaning in the selected language (from chapters/<lang>/index.json).
  final String? translatedName;

  bool get isMeccan => revelationType == 'meccan';
  String get revelationLabel => isMeccan ? 'Meccan'.tr : 'Medinan'.tr;

  /// Surah 1 already contains Bismillah as ayah 1; Surah 9 has none.
  bool get showsBismillahHeader => id != 1 && id != 9;

  SurahInfo copyWith({String? translatedName}) => SurahInfo(
    id: id,
    nameArabic: nameArabic,
    transliteration: transliteration,
    revelationType: revelationType,
    totalVerses: totalVerses,
    translatedName: translatedName ?? this.translatedName,
  );
}
