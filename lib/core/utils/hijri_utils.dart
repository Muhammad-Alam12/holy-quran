import 'package:hijri/hijri_calendar.dart';

/// Hijri date helpers.
///
/// Uses the `hijri` package (Umm al-Qura tables). Actual Islamic dates
/// depend on local moon sighting and the user's marja/authority, so the
/// user can shift the result by -2..+2 days.
class HijriUtils {
  HijriUtils._();

  static HijriCalendar fromGregorian(DateTime date, {int adjustment = 0}) {
    final shifted = DateTime(date.year, date.month, date.day)
        .add(Duration(days: adjustment));
    HijriCalendar.setLocal('en');
    return HijriCalendar.fromDate(shifted);
  }

  static String formatEnglish(HijriCalendar h) =>
      '${h.hDay} ${h.longMonthName} ${h.hYear} AH';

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
