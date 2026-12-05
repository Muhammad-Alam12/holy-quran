import 'package:get/get.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/settings_service.dart';
import '../../domain/entities/reading_position.dart';
import '../../domain/entities/surah_info.dart';
import '../../domain/repositories/quran_repository.dart';

/// App-wide Quran state: surah list + search, bookmarks, last read.
class QuranController extends GetxController {
  final QuranRepository _repo = Get.find<QuranRepository>();
  final SettingsService settings = Get.find<SettingsService>();

  final RxList<SurahInfo> surahs = <SurahInfo>[].obs;
  final RxString surahQuery = ''.obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();

  final RxSet<String> bookmarkKeys = <String>{}.obs;

  final Rxn<ReadingPosition> lastRead = Rxn<ReadingPosition>();
  final RxDouble quranProgress = 0.0.obs; // 0..1
  final RxInt totalAyahs = 0.obs;

  List<SurahInfo> get filteredSurahs {
    final q = surahQuery.value.trim().toLowerCase();
    if (q.isEmpty) return surahs;
    return surahs.where((s) {
      return s.id.toString() == q ||
          s.transliteration.toLowerCase().contains(q) ||
          s.transliteration
              .toLowerCase()
              .replaceAll(RegExp(r"[-'\s]"), '')
              .contains(q.replaceAll(RegExp(r"[-'\s]"), '')) ||
          s.nameArabic.contains(surahQuery.value.trim()) ||
          (s.translatedName?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  SurahInfo? surahById(int id) =>
      (id >= 1 && id <= surahs.length) ? surahs[id - 1] : null;

  @override
  void onInit() {
    super.onInit();
    loadAll();
    ever(settings.translationLang, (_) => loadSurahs());
  }

  Future<void> loadAll() async {
    await loadSurahs();
    await Future.wait([loadBookmarks(), loadLastRead()]);
  }

  Future<void> loadSurahs() async {
    try {
      isLoading.value = true;
      error.value = null;
      surahs.assignAll(
        await _repo.getSurahList(lang: settings.translationLang.value),
      );
      totalAyahs.value = await _repo.totalAyahCount();
    } catch (e) {
      error.value = 'Could not load the Quran data: $e';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadBookmarks() async {
    final list = await _repo.getBookmarks();
    bookmarkKeys
      ..clear()
      ..addAll(list.map((b) => b.key));
  }

  bool isBookmarked(int surahId, int ayahId) =>
      bookmarkKeys.contains('$surahId:$ayahId');

  /// Returns the new state (true = bookmarked).
  Future<bool> toggleBookmark(int surahId, int ayahId) async {
    final key = '$surahId:$ayahId';
    if (bookmarkKeys.contains(key)) {
      await _repo.removeBookmark(surahId, ayahId);
      bookmarkKeys.remove(key);
      return false;
    }
    await _repo.addBookmark(surahId, ayahId);
    bookmarkKeys.add(key);
    return true;
  }

  Future<void> loadLastRead() async {
    lastRead.value = await _repo.getLastRead();
    await _updateProgress();
  }

  Future<void> saveLastRead(int surahId, int ayahId) async {
    final current = lastRead.value;
    if (current != null &&
        current.surahId == surahId &&
        current.ayahId == ayahId) {
      return;
    }
    await _repo.saveLastRead(surahId, ayahId);
    lastRead.value = ReadingPosition(
      surahId: surahId,
      ayahId: ayahId,
      updatedAt: DateTime.now(),
    );
    await _updateProgress();
  }

  /// Forgets the saved reading position (Settings → Quran).
  Future<void> clearLastRead() async {
    for (final k in [
      StorageKeys.lastReadSurah,
      StorageKeys.lastReadAyah,
      StorageKeys.lastReadAt,
    ]) {
      await settings.prefs.remove(k);
    }
    lastRead.value = null;
    quranProgress.value = 0;
  }

  Future<void> _updateProgress() async {
    final pos = lastRead.value;
    if (pos == null) {
      quranProgress.value = 0;
      return;
    }
    final total = await _repo.totalAyahCount();
    final ordinal = await _repo.ordinalOf(pos.surahId, pos.ayahId);
    quranProgress.value = total == 0 ? 0 : ordinal / total;
  }
}
