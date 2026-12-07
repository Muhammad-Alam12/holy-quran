import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/utils/arabic_utils.dart';
import '../duas/data/dua_models.dart';
import '../duas/data/dua_repository.dart';
import '../library/library.dart';

enum SearchSource { quran, dua, nahj, kafi }

/// One full-text hit outside the Quran (dua line, sermon, hadith).
class TextHit {
  TextHit({
    required this.source,
    required this.title,
    required this.snippet,
    required this.isArabic,
    this.duaId,
    this.lineIndex,
    this.nahj,
    this.kafi,
  });

  final SearchSource source;
  final String title;
  final String snippet;
  final bool isArabic;
  final int? duaId;
  final int? lineIndex;
  final NahjItem? nahj;
  final KafiChapter? kafi;
}

class _DuaRow {
  _DuaRow(this.id, this.line, this.ar, this.arKey, this.other);
  final int id;
  final int line;
  final String ar;
  final String arKey;
  final String other; // english + transliteration + urdu, lower-cased
}

/// Builds the dua line index in a background isolate.
List<Map<String, Object>> _indexDuas(List<String> raws) {
  final out = <Map<String, Object>>[];
  for (final raw in raws) {
    final t = DuaText.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    for (var i = 0; i < t.lines.length; i++) {
      final l = t.lines[i];
      final ar = l.arabic ?? '';
      final other = [
        l.english,
        l.transliteration,
        l.urdu,
        l.heading,
      ].whereType<String>().join(' \u2022 ');
      if (ar.isEmpty && other.isEmpty) continue;
      out.add({
        'id': t.id,
        'i': i,
        'a': ar,
        'k': ArabicUtils.searchKey(ar),
        'o': other.toLowerCase(),
        'oo': other,
      });
    }
  }
  return out;
}

/// Full-text search across every dua, ziyarat, Sahifa, Nahj al-Balagha
/// and Al-Kafi text bundled with the app (offline).
class TextSearchService extends GetxService {
  static TextSearchService get to => Get.isRegistered<TextSearchService>()
      ? Get.find<TextSearchService>()
      : Get.put(TextSearchService(), permanent: true);

  List<_DuaRow>? _duaRows;
  final Map<String, String> _duaOther = {};
  Future<void>? _loading;

  Future<void> _ensureDuas() {
    return _loading ??= () async {
      final repo = Get.find<DuaRepository>();
      final index = await repo.loadIndex();
      final raws = <String>[];
      for (final d in index) {
        try {
          raws.add(await rootBundle.loadString(AssetPaths.duaText(d.id)));
        } catch (_) {}
      }
      final rows = await compute(_indexDuas, raws);
      _duaRows = [
        for (final r in rows)
          _DuaRow(
            r['id'] as int,
            r['i'] as int,
            r['a'] as String,
            r['k'] as String,
            r['o'] as String,
          ),
      ];
      for (final r in rows) {
        _duaOther['${r['id']}:${r['i']}'] = r['oo'] as String;
      }
    }();
  }

  static String snippet(String text, String needle, {int width = 140}) {
    final lower = text.toLowerCase();
    final i = needle.isEmpty ? -1 : lower.indexOf(needle.toLowerCase());
    if (i < 0 || text.length <= width) {
      return text.length <= width ? text : '${text.substring(0, width)}…';
    }
    final start = (i - width ~/ 3).clamp(0, text.length);
    final end = (start + width).clamp(0, text.length);
    return '${start > 0 ? '…' : ''}${text.substring(start, end)}${end < text.length ? '…' : ''}';
  }

  static bool _matchWords(String hay, List<String> words) =>
      words.every(hay.contains);

  Future<List<TextHit>> searchDuas(String q, {int limit = 80}) async {
    await _ensureDuas();
    final repo = Get.find<DuaRepository>();
    final names = {for (final d in await repo.loadIndex()) d.id: d.title};
    final isAr = ArabicUtils.containsArabic(q);
    final key = isAr ? ArabicUtils.searchKey(q) : '';
    final words = q.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    final hits = <TextHit>[];
    // Titles first (e.g. "Kumayl" finds Dua Kumayl itself).
    for (final d in await repo.loadIndex()) {
      final titleHit = isAr
          ? key.isNotEmpty &&
                ArabicUtils.searchKey('${d.nameArabic ?? ''} ${d.opening}')
                    .contains(key)
          : _matchWords('${d.name} ${d.nameUrdu ?? ''}'.toLowerCase(), words);
      if (!titleHit) continue;
      hits.add(
        TextHit(
          source: SearchSource.dua,
          title: d.title,
          snippet: d.opening.isNotEmpty ? snippet(d.opening, '') : d.name,
          isArabic: d.opening.isNotEmpty,
          duaId: d.id,
        ),
      );
    }
    for (final r in _duaRows!) {
      final inAr = isAr && key.isNotEmpty && r.arKey.contains(key);
      final inOther = !inAr && _matchWords(r.other, words);
      if (!inAr && !inOther) continue;
      final other = _duaOther['${r.id}:${r.line}'] ?? '';
      hits.add(
        TextHit(
          source: SearchSource.dua,
          title: names[r.id] ?? 'Dua'.tr,
          snippet: inAr ? snippet(r.ar, '') : snippet(other, words.first),
          isArabic: inAr,
          duaId: r.id,
          lineIndex: r.line,
        ),
      );
      if (hits.length >= limit) break;
    }
    return hits;
  }

  Future<List<TextHit>> searchLibrary(String q, {int limit = 60}) async {
    final lib = Get.find<LibraryService>();
    final isAr = ArabicUtils.containsArabic(q);
    final key = isAr ? ArabicUtils.searchKey(q) : '';
    final words = q.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    bool hit(String? s, {bool ar = false}) {
      if (s == null || s.isEmpty) return false;
      return ar
          ? key.isNotEmpty && ArabicUtils.searchKey(s).contains(key)
          : _matchWords(s.toLowerCase(), words);
    }

    final hits = <TextHit>[];
    final nahj = await lib.nahj();
    outer:
    for (final part in nahj.values) {
      for (final it in part) {
        for (final p in it.paras) {
          final ar = isAr && hit(p.arabic, ar: true);
          final other = !ar && (hit(p.english) || hit(p.urdu));
          if (!ar && !other) continue;
          final text = ar ? p.arabic : (hit(p.english) ? p.english! : p.urdu!);
          hits.add(
            TextHit(
              source: SearchSource.nahj,
              title:
                  '${'Nahj al-Balagha'.tr} • ${LibraryService.itemLabel(it.part, it.number)}',
              snippet: snippet(text, ar ? '' : words.first),
              isArabic: ar || ArabicUtils.containsArabic(text),
              nahj: it,
            ),
          );
          if (hits.length >= limit ~/ 2) break outer;
          break;
        }
      }
    }
    final kafi = await lib.kafi();
    var k = 0;
    outer2:
    for (final (_, chapters) in kafi) {
      for (final c in chapters) {
        for (final h in c.hadith) {
          final ar = isAr && hit(h.arabic, ar: true);
          final other = !ar && (hit(h.english) || hit(h.urdu));
          if (!ar && !other) continue;
          final text = ar ? h.arabic : (hit(h.english) ? h.english : h.urdu!);
          hits.add(
            TextHit(
              source: SearchSource.kafi,
              title: h.reference,
              snippet: snippet(text, ar ? '' : words.first),
              isArabic: ar || ArabicUtils.containsArabic(text),
              kafi: c,
            ),
          );
          if (++k >= limit ~/ 2) break outer2;
        }
      }
    }
    return hits;
  }
}
