import '../../domain/entities/surah_info.dart';

/// Maps an entry of surahs_index.json:
/// {"id":1,"name":"الفاتحة","transliteration":"Al-Fatihah",
///  "type":"meccan","total_verses":7}
class SurahInfoModel {
  const SurahInfoModel({
    required this.id,
    required this.name,
    required this.transliteration,
    required this.type,
    required this.totalVerses,
    this.translation,
  });

  final int id;
  final String name;
  final String transliteration;
  final String type;
  final int totalVerses;

  /// Present only in chapters/<lang>/index.json entries.
  final String? translation;

  factory SurahInfoModel.fromJson(Map<String, dynamic> json) {
    return SurahInfoModel(
      id: json['id'] as int,
      name: json['name'] as String,
      transliteration: json['transliteration'] as String,
      type: json['type'] as String,
      totalVerses: json['total_verses'] as int,
      translation: json['translation'] as String?,
    );
  }

  SurahInfo toEntity({String? translatedName}) => SurahInfo(
        id: id,
        nameArabic: name,
        transliteration: transliteration,
        revelationType: type,
        totalVerses: totalVerses,
        translatedName: translatedName ?? translation,
      );
}
