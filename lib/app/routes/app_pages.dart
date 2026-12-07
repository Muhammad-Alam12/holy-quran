import 'package:get/get.dart';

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
import '../../features/alarms/alarm_pages.dart';
import '../../features/amal/amal_pages.dart';
import '../../features/calendar/calendar.dart';
import '../../features/library/library.dart';
import '../../features/masumeen/masumeen.dart';
import '../../features/masumeen/masum_content.dart';
import '../../features/onboarding/onboarding_page.dart';
import '../../features/prayer/prayer_pages.dart';
import '../../features/splash/splash_page.dart';
import '../../features/tasbeeh/tasbeeh_page.dart';
import '../../features/ai_chat/ai_chat_page.dart';
import '../../features/search/global_search_page.dart';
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
    // v1.3.0 additions.
    GetPage(name: AppRoutes.alarms, page: () => const CustomAlarmsPage()),
    GetPage(
      name: AppRoutes.alarmEdit,
      page: () => const CustomAlarmEditorPage(),
    ),
    GetPage(name: AppRoutes.amal, page: () => const AmalMonthsPage()),
    GetPage(name: AppRoutes.amalMonth, page: () => const AmalMonthPage()),
    GetPage(name: AppRoutes.amalEntry, page: () => const AmalEntryPage()),
    GetPage(name: AppRoutes.byMasum, page: () => const ByMasumPage()),
    // v1.3.1 additions.
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingPage(),
      transition: Transition.fadeIn,
    ),
    // v1.4 additions.
    GetPage(name: AppRoutes.aiChat, page: () => const AiChatPage()),
    GetPage(name: AppRoutes.search, page: () => const GlobalSearchPage()),
  ];
}
