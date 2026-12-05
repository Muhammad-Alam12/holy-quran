import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../../domain/entities/ayah.dart';
import '../../domain/entities/ayah_bookmark.dart';
import '../../domain/entities/surah_info.dart';
import '../../domain/repositories/quran_repository.dart';
import 'quran_controller.dart';

class BookmarkItem {
  const BookmarkItem({
    required this.bookmark,
    required this.surah,
    required this.ayah,
  });
  final AyahBookmark bookmark;
  final SurahInfo surah;
  final Ayah ayah;
}

class BookmarksController extends GetxController {
  final QuranRepository _repo = Get.find<QuranRepository>();
  final QuranController _quran = Get.find<QuranController>();
  final SettingsService _settings = Get.find<SettingsService>();

  final RxList<BookmarkItem> items = <BookmarkItem>[].obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    final lang = _settings.translationLang.value;
    final surahs = await _repo.getSurahList(lang: lang);
    final out = <BookmarkItem>[];
    for (final b in await _repo.getBookmarks()) {
      final ayah = await _repo.getAyah(b.surahId, b.ayahId, lang: lang);
      if (ayah != null) {
        out.add(
          BookmarkItem(bookmark: b, surah: surahs[b.surahId - 1], ayah: ayah),
        );
      }
    }
    items.assignAll(out);
    isLoading.value = false;
  }

  Future<void> remove(BookmarkItem item) async {
    await _quran.toggleBookmark(item.ayah.surahId, item.ayah.number);
    items.remove(item);
  }
}
