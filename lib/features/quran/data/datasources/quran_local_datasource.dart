import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/constants/asset_paths.dart';
import '../../../../core/constants/quran_languages.dart';
import '../../../../core/utils/arabic_utils.dart';
import '../models/chapter_model.dart';
import '../models/surah_info_model.dart';

/// Reads the bundled Quran JSON. Nothing here edits the text.
class QuranLocalDataSource {
  List<SurahInfoModel>? _index;
  final Map<String, Map<int, String>> _translatedNames = {};
  final Map<int, ChapterModel> _chapters = {};
  final Map<String, Map<int, String>> _translations = {}; // "lang:surah"
  final Map<String, List<SearchEntry>> _searchIndex = {}; // by lang

  Future<List<SurahInfoModel>> loadIndex() async {
    if (_index != null) return _index!;
    final raw = await rootBundle.loadString(AssetPaths.surahIndex);
    final list = jsonDecode(raw) as List<dynamic>;
    _index = list
        .map((e) => SurahInfoModel.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _index!;
  }

  /// Surah meanings ("The Opener", "کھولنے والی") from
  /// chapters/<lang>/index.json. Empty map if the file is not bundled.
  Future<Map<int, String>> loadTranslatedNames(String lang) async {
    if (_translatedNames.containsKey(lang)) return _translatedNames[lang]!;
    try {
      final raw = await rootBundle.loadString(AssetPaths.translatedIndex(lang));
      final list = jsonDecode(raw) as List<dynamic>;
      final map = <int, String>{
        for (final e in list.cast<Map<String, dynamic>>())
          if (e['translation'] != null)
            e['id'] as int: e['translation'] as String,
      };
      _translatedNames[lang] = map;
    } catch (_) {
      _translatedNames[lang] = const {};
    }
    return _translatedNames[lang]!;
  }

  /// Primary source: chapters/<n>.json (Arabic, transliteration, English).
  Future<ChapterModel> loadChapter(int surahId) async {
    final cached = _chapters[surahId];
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(AssetPaths.chapter(surahId));
    final model = await compute(_parseChapter, raw);
    _chapters[surahId] = model;
    return model;
  }

  /// verseId -> translation for [lang]. For the primary language the
  /// translation embedded in the primary chapter file is used. Returns an
  /// empty map when no file is bundled for [lang] (never generated text).
  Future<Map<int, String>> loadTranslation(String lang, int surahId) async {
    final key = '$lang:$surahId';
    final cached = _translations[key];
    if (cached != null) return cached;

    Map<int, String> result;
    if (lang == QuranLanguages.primaryCode) {
      final chapter = await loadChapter(surahId);
      result = {
        for (final v in chapter.verses)
          if (v.translation != null) v.id: v.translation!,
      };
    } else {
      try {
        final raw = await rootBundle.loadString(
          AssetPaths.translatedChapter(lang, surahId),
        );
        final model = await compute(_parseChapter, raw);
        result = {
          for (final v in model.verses)
            if (v.translation != null) v.id: v.translation!,
        };
      } catch (_) {
        result = const {};
      }
    }
    _translations[key] = result;
    return result;
  }

  /// Builds (once per language) a flat search index of all 6236 ayahs.
  Future<List<SearchEntry>> loadSearchIndex(String lang) async {
    final cached = _searchIndex[lang];
    if (cached != null) return cached;

    final index = await loadIndex();
    final entries = <SearchEntry>[];
    for (final s in index) {
      final chapter = await loadChapter(s.id);
      final tr = await loadTranslation(lang, s.id);
      for (final v in chapter.verses) {
        entries.add(
          SearchEntry(
            surahId: s.id,
            ayahId: v.id,
            arabicKey: ArabicUtils.searchKey(v.text),
            translation: (tr[v.id] ?? '').toLowerCase(),
            transliteration: (v.transliteration ?? '').toLowerCase(),
          ),
        );
      }
    }
    _searchIndex[lang] = entries;
    return entries;
  }
}

ChapterModel _parseChapter(String raw) =>
    ChapterModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);

/// Normalised copy of an ayah used only for matching.
class SearchEntry {
  const SearchEntry({
    required this.surahId,
    required this.ayahId,
    required this.arabicKey,
    required this.translation,
    required this.transliteration,
  });

  final int surahId;
  final int ayahId;
  final String arabicKey;
  final String translation;
  final String transliteration;
}
