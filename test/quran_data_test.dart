import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/utils/arabic_utils.dart';
import 'package:shia_companion/features/quran/data/models/chapter_model.dart';
import 'package:shia_companion/features/quran/data/models/surah_info_model.dart';

/// Verifies the bundled Quran JSON is complete and parsed without changes.
void main() {
  final index =
      (jsonDecode(File('assets/quran/surahs_index.json').readAsStringSync())
              as List)
          .map((e) => SurahInfoModel.fromJson(e as Map<String, dynamic>))
          .toList();

  test('114 surahs and 6236 ayahs in order', () {
    expect(index.length, 114);
    var total = 0;
    for (final s in index) {
      final raw = File('assets/quran/chapters/${s.id}.json').readAsStringSync();
      final chapter = ChapterModel.fromJson(jsonDecode(raw));
      expect(chapter.verses.length, s.totalVerses, reason: 'surah ${s.id}');
      expect(
        chapter.verses.map((v) => v.id).toList(),
        List.generate(s.totalVerses, (i) => i + 1),
      );
      total += chapter.verses.length;
    }
    expect(total, 6236);
  });

  test('Arabic text is byte-identical to the source JSON', () {
    for (final id in [1, 2, 9, 114]) {
      final raw = File('assets/quran/chapters/$id.json').readAsStringSync();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final chapter = ChapterModel.fromJson(json);
      final source = (json['verses'] as List).map((v) => v['text']).toList();
      expect(chapter.verses.map((v) => v.text).toList(), source);
    }
  });

  test('Urdu translation files align with the Arabic', () {
    for (final s in index) {
      final ar = ChapterModel.fromJson(
        jsonDecode(
          File('assets/quran/chapters/${s.id}.json').readAsStringSync(),
        ),
      );
      final ur = ChapterModel.fromJson(
        jsonDecode(
          File('assets/quran/chapters/ur/${s.id}.json').readAsStringSync(),
        ),
      );
      expect(
        ur.verses.map((v) => v.text).toList(),
        ar.verses.map((v) => v.text).toList(),
        reason: 'surah ${s.id}',
      );
    }
  });

  test('Plain Arabic search finds Ayat al-Kursi', () {
    final ch = ChapterModel.fromJson(
      jsonDecode(File('assets/quran/chapters/2.json').readAsStringSync()),
    );
    final key = ArabicUtils.searchKey('الحي القيوم');
    expect(ArabicUtils.searchKey(ch.verses[254].text).contains(key), isTrue);
  });
}
