import 'package:get/get.dart';

import '../controllers/bookmarks_controller.dart';
import '../controllers/quran_search_controller.dart';
import '../controllers/surah_reader_controller.dart';

/// Expects Get.arguments = {'surahId': int, 'ayahId': int?, 'juz': int?}.
/// With 'juz' the reader opens in para mode (para banner with its range).
class SurahReaderBinding extends Bindings {
  @override
  void dependencies() {
    final args = (Get.arguments as Map?) ?? const {};
    Get.put(
      SurahReaderController(
        initialSurahId: (args['surahId'] as int?) ?? 1,
        initialAyahId: args['ayahId'] as int?,
        initialJuz: args['juz'] as int?,
      ),
    );
  }
}

class QuranSearchBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => QuranSearchController());
}

class BookmarksBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => BookmarksController());
}
