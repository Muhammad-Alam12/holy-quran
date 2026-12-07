import 'package:get/get.dart';

import '../../features/prayer/cities.dart';
import '../constants/app_info.dart';
import 'urdu_content.dart';

/// Helpers for text whose language depends on the UI language but that is
/// not a fixed interface string: data titles, place names, times, Kafi
/// references. Everything goes through the one table in AppTranslations.
class L10n {
  L10n._();

  static bool get isUrdu => Get.locale?.languageCode == 'ur';

  /// The app's name in the UI language: «تولّا» with the Urdu UI,
  /// "Tawalla" with the English UI (AppInfo is the single source).
  static String get appName => isUrdu ? AppInfo.nameArabic : AppInfo.name;

  /// Data text (a dua title, an event, a biography line) in the UI
  /// language. Unknown text is returned unchanged.
  static String data(String text) => isUrdu ? text.tr : text;

  /// Nullable variant of [data].
  static String? maybe(String? text) => text == null ? null : data(text);

  /// Surah name for lists and titles: the Urdu name with the Urdu UI,
  /// the transliteration with the English UI.
  static String surahName(int id, String transliteration) =>
      isUrdu && id >= 1 && id <= urduSurahNames.length
      ? urduSurahNames[id - 1]
      : transliteration;

  /// A saved location label: a city from the built-in list is shown in
  /// Urdu with the Urdu UI; coordinates and names the user typed are kept.
  static String place(String label) {
    if (!isUrdu || label.isEmpty) return label;
    for (final c in Cities.all) {
      if (c.name == label) return c.urdu;
    }
    return label;
  }

  /// "4:35 PM" / "4:35 شام". Pakistani Urdu names the part of the day
  /// instead of AM/PM.
  static String time(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    if (!isUrdu) return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
    return '$h:$m ${urduDayPart(t.hour)}';
  }

  /// Part of the day for an hour 0..23 (صبح / دوپہر / سہ پہر / شام / رات).
  static String urduDayPart(int hour) {
    if (hour < 4) return 'daypart.night'.tr;
    if (hour < 12) return 'daypart.morning'.tr;
    if (hour < 15) return 'daypart.noon'.tr;
    if (hour < 17) return 'daypart.afternoon'.tr;
    if (hour < 20) return 'daypart.evening'.tr;
    return 'daypart.night'.tr;
  }

  /// Translator / grader names that appear in the library data.
  static const _people = {
    'Sayed Ali Reza': 'سید علی رضا',
    'Sayed Ali Raza (via ThaqalaynData)': 'سید علی رضا (ثقلین ڈیٹا کے ذریعے)',
    'Allama Syed Zeeshan Haider Jawadi': 'علامہ سید ذیشان حیدر جوادی',
    'Mufti Jafar Husain': 'مفتی جعفر حسین',
    'Shaykh Muhammad Sarwar': 'شیخ محمد سرور',
    'HubeAli.com': 'HubeAli.com',
  };

  static String person(String name) => isUrdu ? (_people[name] ?? name) : name;

  /// A Kafi grading line, e.g. "Allamah Baqir al-Majlisi: حسن - Mir‘at
  /// al ‘Uqul Fi Sharh Akhbar Al al Rasul (3/213)". The Arabic grading word
  /// is kept exactly; the scholar and book names are given in Urdu.
  static String kafiGrading(String g) {
    if (!isUrdu) return g;
    var s = g
        .replaceFirst('Allamah Baqir al-Majlisi:', 'علامہ باقر مجلسی:')
        .replaceFirst('Shaykh Baqir al-Behbudi:', 'شیخ باقر بہبودی:')
        .replaceFirst(
          'Mir‘at al ‘Uqul Fi Sharh Akhbar Al al Rasul',
          'مرآۃ العقول فی شرح اخبار آل الرسول',
        )
        .replaceFirst('Sahih al-Kafi', 'صحیح الکافی');
    s = s.replaceAll(' - ', ' — ');
    return s;
  }

  /// "Al-Kafi, vol. 1, book 2, ch. 3, no. 4".
  static String kafiReference(String vol, String book, String ch, int no) =>
      'Al-Kafi, vol. @v, book @b, ch. @c, no. @n'.trParams({
        'v': vol,
        'b': book,
        'c': ch,
        'n': '$no',
      });
}
