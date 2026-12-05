import 'package:get/get.dart';

import '../../core/widgets/coming_soon.dart';
import '../../features/home/presentation/bindings/home_binding.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/quran/presentation/bindings/quran_bindings.dart';
import '../../features/quran/presentation/pages/bookmarks_page.dart';
import '../../features/quran/presentation/pages/quran_search_page.dart';
import '../../features/quran/presentation/pages/surah_list_page.dart';
import '../../features/quran/presentation/pages/surah_reader_page.dart';
import '../../features/duas/presentation/bindings.dart';
import '../../features/duas/presentation/pages/dua_list_page.dart';
import '../../features/duas/presentation/pages/dua_reader_page.dart';
import '../../features/duas/presentation/pages/duas_home_page.dart';
import '../../features/calendar/calendar.dart';
import '../../features/calendar/monthly_amal_page.dart';
import '../../features/settings/settings_pages.dart';
import '../../features/library/library.dart';
import '../../features/masumeen/masumeen.dart';
import '../../features/prayer/prayer_pages.dart';
import '../../features/tasbeeh/tasbeeh_page.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: AppRoutes.home,
      page: () => const HomePage(),
      binding: HomeBinding(),
    ),
    GetPage(name: AppRoutes.surahList, page: () => const SurahListPage()),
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
    GetPage(name: AppRoutes.duas, page: () => const DuasHomePage()),
    GetPage(name: AppRoutes.duaList, page: () => const DuaListPage()),
    GetPage(
      name: AppRoutes.duaReader,
      page: () => const DuaReaderPage(),
      binding: DuaReaderBinding(),
    ),
    GetPage(name: AppRoutes.masumeen, page: () => const MasumeenPage()),
    GetPage(name: AppRoutes.masumDetail, page: () => const MasumDetailPage()),
    GetPage(name: AppRoutes.calendar, page: () => const CalendarPage()),
    GetPage(name: AppRoutes.prayerTimes, page: () => const PrayerTimesPage()),
    GetPage(name: AppRoutes.qibla, page: () => const QiblaPage()),
    GetPage(name: AppRoutes.tasbeeh, page: () => const TasbeehPage()),
    GetPage(name: AppRoutes.library, page: () => const LibraryHomePage()),
    GetPage(name: AppRoutes.nahj, page: () => const NahjPage()),
    GetPage(name: AppRoutes.kafi, page: () => const KafiPage()),
    GetPage(name: AppRoutes.librarySaved, page: () => const LibrarySavedPage()),
    GetPage(name: AppRoutes.duaCollection, page: () => const DuaListPage()),
    GetPage(name: AppRoutes.monthlyAmal, page: () => const MonthlyAmalPage()),
    GetPage(name: AppRoutes.settings, page: () => const SettingsPage()),
    GetPage(name: AppRoutes.fontSettings, page: () => const FontSettingsPage()),
    GetPage(
      name: AppRoutes.prayerSettings,
      page: () => const PrayerSettingsPage(),
    ),
    GetPage(name: AppRoutes.legal, page: () => const LegalPage()),
    GetPage(name: AppRoutes.comingSoon, page: () => const ComingSoonPage()),
  ];
}
