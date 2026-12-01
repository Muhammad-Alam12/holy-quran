/// Category of the bundled dua library (keys match assets/duas/index.json).
class DuaCategory {
  const DuaCategory(this.key, this.title, this.subtitle, this.arabic);
  final String key;
  final String title;
  final String subtitle;
  final String arabic;

  static const List<DuaCategory> all = [
    DuaCategory('famous', 'Famous Duas', 'Kumayl, Tawassul, Nudba, Jawshan…',
        'الأدعية المشهورة'),
    DuaCategory('ziyarat', 'Ziyarat', 'Ashura, Waritha, Jamia Kabeera…',
        'الزيارات'),
    DuaCategory('sahifa', 'Sahifa Sajjadiya', 'Supplications of Imam Sajjad (a)',
        'الصحيفة السجادية'),
    DuaCategory('ramadhan', 'Ramadhan', 'Daily duas, Iftetah, Sahar, Qadr',
        'شهر رمضان'),
    DuaCategory('rajab', 'Rajab', 'Daily duas, Umm Dawood, Mab\'ath', 'شهر رجب'),
    DuaCategory('shaban', 'Sha\'ban', 'Munajat Shabaniya, 15th Sha\'ban',
        'شهر شعبان'),
    DuaCategory('dhulhijjah', 'Dhul Hijjah', 'Arafah, Ghadeer, Mubahila',
        'ذو الحجة'),
    DuaCategory('muharram_eid', 'Muharram & Eid', 'Muharram, Safar, Eid nights',
        'محرم والعيد'),
    DuaCategory('week', 'Days of the Week', 'Duas for each day', 'أيام الأسبوع'),
    DuaCategory('salaat', 'Salaat & Ta\'qibaat', 'Wudhu, Adhan, after prayers',
        'الصلاة والتعقيبات'),
    DuaCategory('daily', 'Daily Life', 'Waking, eating, leaving home, sleep',
        'أدعية يومية'),
  ];

  static DuaCategory byKey(String key) =>
      all.firstWhere((c) => c.key == key, orElse: () => all.first);
}

/// One entry of the library index.
class DuaInfo {
  const DuaInfo({
    required this.id,
    required this.name,
    required this.category,
    required this.lines,
    required this.opening,
  });

  final int id;
  final String name;
  final String category;
  final int lines;
  final String opening;

  factory DuaInfo.fromJson(Map<String, dynamic> j) => DuaInfo(
        id: j['id'] as int,
        name: (j['name'] as String).replaceAll(RegExp(r'\s+'), ' ').trim(),
        category: j['category'] as String,
        lines: j['lines'] as int,
        opening: (j['opening'] as String?) ?? '',
      );
}

/// One row of a dua, exactly as in the source data.
class DuaLine {
  const DuaLine({
    this.number,
    this.arabic,
    this.transliteration,
    this.english,
    this.urdu,
    this.instruction,
    this.heading,
  });

  final String? number;
  final String? arabic;
  final String? transliteration;
  final String? english;
  final String? urdu;
  final String? instruction;
  final String? heading;

  bool get isRecited => arabic != null;

  factory DuaLine.fromJson(Map<String, dynamic> j) => DuaLine(
        number: j['n'] as String?,
        arabic: j['a'] as String?,
        transliteration: j['t'] as String?,
        english: j['e'] as String?,
        urdu: j['u'] as String?,
        instruction: j['i'] as String?,
        heading: j['h'] as String?,
      );
}

class DuaText {
  const DuaText({required this.id, required this.name, required this.lines});
  final int id;
  final String name;
  final List<DuaLine> lines;

  bool get hasUrdu => lines.any((l) => l.urdu != null);

  factory DuaText.fromJson(Map<String, dynamic> j) => DuaText(
        id: j['id'] as int,
        name: j['name'] as String,
        lines: (j['rows'] as List)
            .map((e) => DuaLine.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
