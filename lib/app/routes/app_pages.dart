import 'package:get/get.dart';

import '../../core/widgets/coming_soon.dart';
import '../../features/home/presentation/bindings/home_binding.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/quran/presentation/bindings/quran_bindings.dart';
import '../../features/quran/presentation/pages/bookmarks_page.dart';
import '../../features/quran/presentation/pages/quran_search_page.dart';
import '../../features/quran/presentation/pages/surah_list_page.dart';
import '../../features/quran/presentation/pages/surah_reader_page.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: AppRoutes.home,
      page: () => const HomePage(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: AppRoutes.surahList,
      page: () => const SurahListPage(),
    ),
    GetPage(
      name: AppRoutes.surahReader,
      page: () => const SurahReaderPage(),
      binding: SurahReaderBinding(),
    ),
    GetPage(
      name: AppRoutes.quranSearch,
      page: () => const QuranSearchPage(),
      binding: QuranSearchBinding(),
    ),
    GetPage(
      name: AppRoutes.quranBookmarks,
      page: () => const BookmarksPage(),
      binding: BookmarksBinding(),
    ),
    GetPage(
      name: AppRoutes.comingSoon,
      page: () => const ComingSoonPage(),
    ),
  ];
}
