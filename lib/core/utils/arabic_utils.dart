/// Arabic helpers used ONLY for search matching and number display.
/// Displayed Quranic text is never altered.
class ArabicUtils {
  ArabicUtils._();

  static final RegExp _marks = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );
  static final RegExp _alefs = RegExp('[\u0622\u0623\u0625\u0671\u0627]');

  /// Builds a search key: strips harakat / Quranic marks / tatweel and drops
  /// every alef form, so Uthmani spelling (e.g. ٱلرَّحۡمَٰنِ) and plain
  /// spelling (الرحمن) produce the same key.
  static String searchKey(String input) {
    return input
        .replaceAll(_marks, '')
        .replaceAll(_alefs, '')
        .replaceAll('\u0649', '\u064A') // ى -> ي
        .replaceAll('\u0629', '\u0647') // ة -> ه
        .replaceAll('\u0624', '\u0648') // ؤ -> و
        .replaceAll('\u0626', '\u064A') // ئ -> ي
        .replaceAll('\u0621', '') // standalone hamza
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool containsArabic(String s) =>
      RegExp('[\u0600-\u06FF]').hasMatch(s);

  /// Western digits -> Arabic-Indic digits (for ayah markers).
  static String toArabicDigits(int n) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return n.toString().split('').map((c) => digits[int.parse(c)]).join();
  }
}
