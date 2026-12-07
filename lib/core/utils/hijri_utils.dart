import 'package:get/get.dart';
import 'package:hijri/hijri_calendar.dart';

/// Hijri date helpers.
///
/// Uses the `hijri` package (Umm al-Qura tables). Actual Islamic dates
/// depend on local moon sighting and the user's marja/authority, so the
/// user can shift the result by -2..+2 days.
class HijriUtils {
  HijriUtils._();

  static HijriCalendar fromGregorian(DateTime date, {int adjustment = 0}) {
    final shifted = DateTime(
      date.year,
      date.month,
      date.day,
    ).add(Duration(days: adjustment));
    HijriCalendar.setLocal('en');
    return HijriCalendar.fromDate(shifted);
  }

  /// Transliterated month names (translation keys for the Urdu UI).
  static const List<String> monthNames = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Ula',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qa'dah",
    'Dhu al-Hijjah',
  ];

  /// e.g. "12 Rajab 1448 AH" (month name in the UI language).
  static String formatEnglish(HijriCalendar h) =>
      '@day @month @year AH'.trParams({
        'day': '${h.hDay}',
        'month': monthNames[h.hMonth - 1].tr,
        'year': '${h.hYear}',
      });

  static const List<String> gregorianMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// e.g. "4 Dec 2026" / "4 دسمبر 2026".
  static String formatGregorian(DateTime d) =>
      '${d.day} ${gregorianMonths[d.month - 1].tr} ${d.year}';

  static const List<String> arabicMonths = [
    'مُحَرَّم',
    'صَفَر',
    'رَبِيع الأَوَّل',
    'رَبِيع الآخِر',
    'جُمَادَى الأُولَى',
    'جُمَادَى الآخِرَة',
    'رَجَب',
    'شَعْبَان',
    'رَمَضَان',
    'شَوَّال',
    'ذُو القَعْدَة',
    'ذُو الحِجَّة',
  ];

  static String formatArabic(HijriCalendar h) =>
      '${_arabicDigits(h.hDay)} ${arabicMonths[h.hMonth - 1]} ${_arabicDigits(h.hYear)}';

  static String _arabicDigits(int n) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => digits[int.parse(c)]).join();
  }
}
