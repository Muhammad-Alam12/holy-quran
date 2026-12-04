import '../../../../core/utils/arabic_utils.dart';
import '../../domain/entities/ayah.dart';
import '../../domain/entities/ayah_bookmark.dart';
import '../../domain/entities/ayah_search_result.dart';
import '../../domain/entities/reading_position.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/surah_info.dart';
import '../../domain/repositories/quran_repository.dart';
import '../datasources/quran_local_datasource.dart';
import '../datasources/quran_user_datasource.dart';

class QuranRepositoryImpl implements QuranRepository {
  QuranRepositoryImpl({required this.local, required this.user});

  final QuranLocalDataSource local;
  final QuranUserDataSource user;

  List<int>? _cumulative; // ayahs before surah i (index i-1)

  @override
  Future<List<SurahInfo>> getSurahList({required String lang}) async {
    final index = await local.loadIndex();
    final names = await local.loadTranslatedNames(lang);
    final fallback = names.isEmpty
        ? await local.loadTranslatedNames('en')
        : names;
    return index
        .map((m) => m.toEntity(translatedName: fallback[m.id]))
        .toList(growable: false);
  }

  Future<SurahInfo> _info(int surahId, String lang) async {
    final list = await getSurahList(lang: lang);
    return list[surahId - 1];
  }

  @override
  Future<Surah> getSurah(int surahId, {required String lang}) async {
    final chapter = await local.loadChapter(surahId);
    final tr = await local.loadTranslation(lang, surahId);
    final info = await _info(surahId, lang);
    final ayahs = chapter.verses
        .map(
          (v) => Ayah(
            surahId: surahId,
            number: v.id,
            arabic: v.text,
            transliteration: v.transliteration,
            translation: tr[v.id],
          ),
        )
        .toList(growable: false);
    return Surah(info: info, ayahs: ayahs, translationLang: lang);
  }

  @override
  Future<Ayah?> getAyah(int surahId, int ayahId, {required String lang}) async {
    if (surahId < 1 || surahId > 114) return null;
    final chapter = await local.loadChapter(surahId);
    if (ayahId < 1 || ayahId > chapter.verses.length) return null;
    final v = chapter.verses[ayahId - 1];
    final tr = await local.loadTranslation(lang, surahId);
    return Ayah(
      surahId: surahId,
      number: v.id,
      arabic: v.text,
      transliteration: v.transliteration,
      translation: tr[v.id],
    );
  }

  @override
  Future<String> getBismillah() async {
    final fatiha = await local.loadChapter(1);
    return fatiha.verses.first.text;
  }

  @override
  Future<List<AyahSearchResult>> searchAyahs(
    String query, {
    required String lang,
    int limit = 200,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final surahs = await getSurahList(lang: lang);

    // "2:255" or "2 255" -> direct reference
    final ref = RegExp(r'^(\d{1,3})\s*[:\s]\s*(\d{1,3})$').firstMatch(q);
    if (ref != null) {
      final s = int.parse(ref.group(1)!);
      final a = int.parse(ref.group(2)!);
      final ayah = await getAyah(s, a, lang: lang);
      if (ayah == null) return const [];
      return [
        AyahSearchResult(
          surah: surahs[s - 1],
          ayah: ayah,
          field: AyahMatchField.reference,
        ),
      ];
    }

    final entries = await local.loadSearchIndex(lang);
    final isArabic = ArabicUtils.containsArabic(q);
    final arabicKey = isArabic ? ArabicUtils.searchKey(q) : '';
    final lower = q.toLowerCase();

    final hits = <(SearchEntry, AyahMatchField)>[];
    for (final e in entries) {
      AyahMatchField? field;
      if (isArabic) {
        if (arabicKey.isNotEmpty && e.arabicKey.contains(arabicKey)) {
          field = AyahMatchField.arabic;
        } else if (e.translation.contains(lower)) {
          field = AyahMatchField.translation; // e.g. Urdu translation
        }
      } else if (e.translation.contains(lower)) {
        field = AyahMatchField.translation;
      } else if (e.transliteration.contains(lower)) {
        field = AyahMatchField.transliteration;
      }
      if (field != null) {
        hits.add((e, field));
        if (hits.length >= limit) break;
      }
    }

    final results = <AyahSearchResult>[];
    for (final (e, field) in hits) {
      final ayah = await getAyah(e.surahId, e.ayahId, lang: lang);
      if (ayah != null) {
        results.add(
          AyahSearchResult(
            surah: surahs[e.surahId - 1],
            ayah: ayah,
            field: field,
          ),
        );
      }
    }
    return results;
  }

  Future<List<int>> _cumulativeCounts() async {
    if (_cumulative != null) return _cumulative!;
    final index = await local.loadIndex();
    final out = <int>[];
    var sum = 0;
    for (final s in index) {
      out.add(sum);
      sum += s.totalVerses;
    }
    out.add(sum);
    _cumulative = out;
    return out;
  }

  @override
  Future<int> totalAyahCount() async => (await _cumulativeCounts()).last;

  @override
  Future<int> ordinalOf(int surahId, int ayahId) async {
    final c = await _cumulativeCounts();
    return c[surahId - 1] + ayahId;
  }

  @override
  Future<List<AyahBookmark>> getBookmarks() => user.getBookmarks();

  @override
  Future<void> addBookmark(int surahId, int ayahId) =>
      user.addBookmark(surahId, ayahId);

  @override
  Future<void> removeBookmark(int surahId, int ayahId) =>
      user.removeBookmark(surahId, ayahId);

  @override
  Future<ReadingPosition?> getLastRead() async => user.getLastRead();

  @override
  Future<void> saveLastRead(int surahId, int ayahId) =>
      user.saveLastRead(surahId, ayahId);
}
