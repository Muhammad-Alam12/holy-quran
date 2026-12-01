import '../entities/ayah.dart';
import '../entities/ayah_bookmark.dart';
import '../entities/ayah_search_result.dart';
import '../entities/reading_position.dart';
import '../entities/surah.dart';
import '../entities/surah_info.dart';

abstract class QuranRepository {
  /// All 114 surahs, names translated into [lang] when available.
  Future<List<SurahInfo>> getSurahList({required String lang});

  Future<Surah> getSurah(int surahId, {required String lang});

  Future<Ayah?> getAyah(int surahId, int ayahId, {required String lang});

  /// The Bismillah text taken from Surah Al-Fatihah, ayah 1, of the JSON.
  Future<String> getBismillah();

  Future<List<AyahSearchResult>> searchAyahs(
    String query, {
    required String lang,
    int limit = 200,
  });

  /// Total ayahs in the Quran according to the JSON (6236).
  Future<int> totalAyahCount();

  /// Number of ayahs before (surahId, ayahId) + ayahId; used for progress.
  Future<int> ordinalOf(int surahId, int ayahId);

  // Bookmarks
  Future<List<AyahBookmark>> getBookmarks();
  Future<void> addBookmark(int surahId, int ayahId);
  Future<void> removeBookmark(int surahId, int ayahId);

  // Reading position
  Future<ReadingPosition?> getLastRead();
  Future<void> saveLastRead(int surahId, int ayahId);
}
