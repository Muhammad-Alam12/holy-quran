abstract class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String surahList = '/quran';
  static const String surahReader = '/quran/reader';
  static const String quranSearch = '/quran/search';
  static const String quranBookmarks = '/quran/bookmarks';
  static const String duas = '/duas';
  static const String duaList = '/duas/list';
  static const String duaReader = '/duas/reader';
  static const String masumeen = '/masumeen';
  static const String masumDetail = '/masumeen/detail';
  static const String calendar = '/calendar';
  static const String prayerTimes = '/prayer';
  static const String tasbeeh = '/tasbeeh';
  static const String qibla = '/qibla';
  static const library = '/library';
  static const nahj = '/library/nahj';
  static const kafi = '/library/kafi';
  static const librarySaved = '/library/saved';

  // v1.3.0
  static const alarms = '/alarms';
  static const alarmEdit = '/alarms/edit';
  static const amal = '/amal';
  static const amalMonth = '/amal/month';
  static const amalEntry = '/amal/entry';
  static const byMasum = '/duas/by-masum';

  // v1.3.1
  static const splash = '/splash';
  static const onboarding = '/onboarding';

  // v1.4
  static const aiChat = '/ai';
  static const search = '/search';
}
