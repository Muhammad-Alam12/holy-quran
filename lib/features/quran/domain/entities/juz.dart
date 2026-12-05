/// One of the 30 paras (ajza) of the Quran.
class JuzInfo {
  const JuzInfo({
    required this.number,
    required this.name,
    required this.transliteration,
    required this.startSurah,
    required this.startAyah,
    required this.endSurah,
    required this.endAyah,
  });

  final int number;

  /// Traditional name (its opening words) as written in Urdu mushafs.
  final String name;

  /// The same name in Latin letters, for the English UI.
  final String transliteration;
  final int startSurah;
  final int startAyah;
  final int endSurah;
  final int endAyah;

  String get startKey => '$startSurah:$startAyah';
  String get endKey => '$endSurah:$endAyah';

  /// True when surah:ayah lies inside this para.
  bool contains(int surah, int ayah) =>
      _ord(surah, ayah) >= _ord(startSurah, startAyah) &&
      _ord(surah, ayah) <= _ord(endSurah, endAyah);

  static int _ord(int s, int a) => s * 1000 + a;

  @override
  String toString() => 'Para $number ($startKey-$endKey)';
}

/// The 30 paras with the standard Tanzil (Hafs) boundaries
/// (tanzil.net/res/text/metadata/quran-data.js, QuranData.Juz). Each para
/// ends one ayah before the next one starts; para 30 ends at 114:6.
class QuranJuz {
  QuranJuz._();

  /// Start of each para, surah and ayah.
  static const List<(int, int)> starts = [
    (1, 1), (2, 142), (2, 253), (3, 93), (4, 24), //
    (4, 148), (5, 82), (6, 111), (7, 88), (8, 41), //
    (9, 93), (11, 6), (12, 53), (15, 1), (17, 1), //
    (18, 75), (21, 1), (23, 1), (25, 21), (27, 56), //
    (29, 46), (33, 31), (36, 28), (39, 32), (41, 47), //
    (46, 1), (51, 31), (58, 1), (67, 1), (78, 1),
  ];

  static const List<String> names = [
    'الم', 'سیقول', 'تلک الرسل', 'لن تنالوا', 'والمحصنات', //
    'لا یحب اللہ', 'وإذا سمعوا', 'ولو أننا', 'قال الملأ', 'واعلموا', //
    'یعتذرون', 'وما من دابة', 'وما أبرئ', 'ربما', 'سبحان الذی', //
    'قال ألم', 'اقترب للناس', 'قد أفلح', 'وقال الذین', 'أمن خلق', //
    'اتل ما أوحی', 'ومن یقنت', 'وما لی', 'فمن أظلم', 'إلیه یرد', //
    'حم', 'قال فما خطبکم', 'قد سمع اللہ', 'تبارک الذی', 'عم',
  ];

  static const List<String> transliterations = [
    'Alif Lam Mim', 'Sayaqul', 'Tilkar Rusul', 'Lan Tanalu', //
    'Wal Muhsanat', 'La Yuhibbullah', 'Wa Iza Sami\'u', 'Wa Lau Annana', //
    'Qalal Mala\'u', 'Wa\'lamu', 'Ya\'taziruna', 'Wa Ma Min Dabbah', //
    'Wa Ma Ubarri\'u', 'Rubama', 'Subhanallazi', 'Qal Alam', //
    'Iqtaraba Linnas', 'Qad Aflaha', 'Wa Qalallazina', 'Amman Khalaq', //
    'Utlu Ma Uhiya', 'Wa Man Yaqnut', 'Wa Mali', 'Fa Man Azlam', //
    'Ilaihi Yuraddu', 'Ha Mim', 'Qala Fa Ma Khatbukum', 'Qad Sami\'allah', //
    'Tabarakallazi', '\'Amma',
  ];

  /// Number of ayahs in each surah (Hafs), used for the para ends.
  static const List<int> surahLengths = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, //
    128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, //
    34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, //
    29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, //
    12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, //
    19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, //
    11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
  ];

  static final List<JuzInfo> all = List.unmodifiable([
    for (var i = 0; i < 30; i++) _build(i),
  ]);

  static JuzInfo _build(int i) {
    final (s, a) = starts[i];
    int es, ea;
    if (i == 29) {
      (es, ea) = (114, 6);
    } else {
      final (ns, na) = starts[i + 1];
      if (na > 1) {
        (es, ea) = (ns, na - 1);
      } else {
        (es, ea) = (ns - 1, surahLengths[ns - 2]);
      }
    }
    return JuzInfo(
      number: i + 1,
      name: names[i],
      transliteration: transliterations[i],
      startSurah: s,
      startAyah: a,
      endSurah: es,
      endAyah: ea,
    );
  }

  static JuzInfo byNumber(int n) => all[(n.clamp(1, 30)) - 1];

  /// The para that holds surah:ayah.
  static JuzInfo of(int surah, int ayah) =>
      all.lastWhere((j) => j.contains(surah, ayah), orElse: () => all.first);

  /// The para that begins exactly at surah:ayah, if any.
  static JuzInfo? startingAt(int surah, int ayah) {
    for (final j in all) {
      if (j.startSurah == surah && j.startAyah == ayah) return j;
    }
    return null;
  }
}
