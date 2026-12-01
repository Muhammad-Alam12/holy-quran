import 'surah_info_model.dart';
import 'verse_model.dart';

/// Maps chapters/<n>.json and chapters/<lang>/<n>.json:
/// {"id":1,"name":"...","transliteration":"...","type":"meccan",
///  "total_verses":7,"verses":[{...}]}
/// (language files also carry a surah-level "translation" field).
class ChapterModel {
  const ChapterModel({required this.info, required this.verses});

  final SurahInfoModel info;
  final List<VerseModel> verses;

  factory ChapterModel.fromJson(Map<String, dynamic> json) {
    return ChapterModel(
      info: SurahInfoModel.fromJson(json),
      verses: (json['verses'] as List<dynamic>)
          .map((v) => VerseModel.fromJson(v as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
