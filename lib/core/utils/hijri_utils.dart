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

  static String formatEnglish(HijriCalendar h) =>
      '${h.hDay} ${englishMonths[h.hMonth - 1]} ${h.hYear} AH';

  /// Hijri date in the app language (English or Urdu).
  static String formatLocal(HijriCalendar h, {required bool urdu}) => urdu
      ? '${h.hDay} ${urduMonths[h.hMonth - 1]} ${h.hYear} ھ'
      : formatEnglish(h);

  static String monthName(int m, {required bool urdu}) =>
      urdu ? urduMonths[m - 1] : englishMonths[m - 1];

  static const List<String> englishMonths = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhul Qa'dah",
    'Dhul Hijjah',
  ];

  /// Names as commonly written in Urdu.
  static const List<String> urduMonths = [
    'محرم الحرام',
    'صفر المظفر',
    'ربیع الاول',
    'ربیع الثانی',
    'جمادی الاول',
    'جمادی الثانی',
    'رجب المرجب',
    'شعبان المعظم',
    'رمضان المبارک',
    'شوال المکرم',
    'ذیقعدہ',
    'ذوالحجہ',
  ];

  static const List<String> gregorianMonthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const List<String> gregorianMonthsUr = [
    'جنوری',
    'فروری',
    'مارچ',
    'اپریل',
    'مئی',
    'جون',
    'جولائی',
    'اگست',
    'ستمبر',
    'اکتوبر',
    'نومبر',
    'دسمبر',
  ];
  static const List<String> weekdaysEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const List<String> weekdaysUr = [
    'پیر',
    'منگل',
    'بدھ',
    'جمعرات',
    'جمعہ',
    'ہفتہ',
    'اتوار',
  ];

  static String formatGregorian(DateTime d, {required bool urdu}) => urdu
      ? '${weekdaysUr[d.weekday - 1]}، ${d.day} ${gregorianMonthsUr[d.month - 1]} ${d.year}'
      : '${weekdaysEn[d.weekday - 1]}, ${d.day} ${gregorianMonthsEn[d.month - 1]} ${d.year}';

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
