import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/i18n/l10n.dart';

/// How the library's categories are grouped into clear sections. Category
/// keys come from the data; any unknown key goes to "More".
class DuaSections {
  DuaSections._();

  static const duaKeys = ['famous', 'daily', 'week'];
  static const ziyaratKeys = ['ziyarat'];
  static const sahifaKeys = ['sahifa'];
  static const salaatKeys = ['salaat'];
  static const monthKeys = [
    'muharram_eid',
    'rajab',
    'shaban',
    'ramadhan',
    'dhulhijjah',
  ];

  /// Shown on Home under "Duas & Ziyarat".
  static const homeKeys = [
    'famous',
    'ziyarat',
    'sahifa',
    'salaat',
    'daily',
    'week',
  ];

  /// (English title, category keys) in display order.
  static const groups = [
    ('Duas', duaKeys),
    ('Ziyarat', ziyaratKeys),
    ('Sahifa Sajjadiya', sahifaKeys),
    ('Salaat & Ta\'qibaat', salaatKeys),
    ('A\'maal by month', monthKeys),
  ];

  static const known = [
    ...duaKeys,
    ...ziyaratKeys,
    ...sahifaKeys,
    ...salaatKeys,
    ...monthKeys,
  ];

  static IconData icon(String key) => switch (key) {
    'famous' => Icons.auto_awesome_rounded,
    'ziyarat' => Icons.mosque_rounded,
    'sahifa' => Icons.import_contacts_rounded,
    'salaat' => Icons.self_improvement_rounded,
    'daily' => Icons.wb_sunny_outlined,
    'week' => Icons.view_week_rounded,
    'ramadhan' => Icons.nightlight_round,
    'rajab' || 'shaban' => Icons.brightness_3_rounded,
    'dhulhijjah' => Icons.landscape_rounded,
    'muharram_eid' => Icons.water_drop_rounded,
    _ => Icons.menu_book_rounded,
  };
}

/// Category of the bundled dua library (keys match assets/duas/index.json).
class DuaCategory {
  const DuaCategory(this.key, this.title, this.subtitle, this.arabic);
  final String key;
  final String title;
  final String subtitle;
  final String arabic;

  static const List<DuaCategory> all = [
    DuaCategory(
      'famous',
      'Famous Duas',
      'Kumayl, Tawassul, Nudba, Jawshan…',
      'الأدعية المشهورة',
    ),
    DuaCategory(
      'ziyarat',
      'Ziyarat',
      'Ashura, Waritha, Jamia Kabeera…',
      'الزيارات',
    ),
    DuaCategory(
      'sahifa',
      'Sahifa Sajjadiya',
      'Supplications of Imam Sajjad (a)',
      'الصحيفة السجادية',
    ),
    DuaCategory(
      'ramadhan',
      'Ramadhan',
      'Daily duas, Iftetah, Sahar, Qadr',
      'شهر رمضان',
    ),
    DuaCategory(
      'rajab',
      'Rajab',
      'Daily duas, Umm Dawood, Mab\'ath',
      'شهر رجب',
    ),
    DuaCategory(
      'shaban',
      'Sha\'ban',
      'Munajat Shabaniya, 15th Sha\'ban',
      'شهر شعبان',
    ),
    DuaCategory(
      'dhulhijjah',
      'Dhul Hijjah',
      'Arafah, Ghadeer, Mubahila',
      'ذو الحجة',
    ),
    DuaCategory(
      'muharram_eid',
      'Muharram & Eid',
      'Muharram, Safar, Eid nights',
      'محرم والعيد',
    ),
    DuaCategory(
      'week',
      'Days of the Week',
      'Duas for each day',
      'أيام الأسبوع',
    ),
    DuaCategory(
      'salaat',
      'Salaat & Ta\'qibaat',
      'Wudhu, Adhan, after prayers',
      'الصلاة والتعقيبات',
    ),
    DuaCategory(
      'daily',
      'Daily Life',
      'Waking, eating, leaving home, sleep',
      'أدعية يومية',
    ),
  ];

  /// Known category, or a generic one titled from the key for categories
  /// added to the data later.
  static DuaCategory byKey(String key) => all.firstWhere(
    (c) => c.key == key,
    orElse: () => DuaCategory(
      key,
      key
          .split('_')
          .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
          .join(' '),
      '',
      '',
    ),
  );
}

/// One entry of the library index.
class DuaInfo {
  const DuaInfo({
    required this.id,
    required this.name,
    required this.category,
    required this.lines,
    required this.opening,
    this.nameArabic,
    this.nameUrdu,
    this.src = 'abt',
    this.urStatus,
    this.urSources = const [],
    this.meta = const DuaMeta(),
  });

  /// Badge text for the Urdu translation, or null when every line has
  /// Urdu from a named published translation.
  String? get urduBadge => switch (urStatus) {
    'verified' => null,
    'complete' => 'Urdu: some lines newly translated for this app',
    'mixed' => 'Urdu: some lines unattributed, needs review',
    'partial' => 'Urdu: some lines not translated yet',
    'unverified' => 'Urdu: unattributed translation, needs review',
    'needs_review' => 'Urdu: not available yet',
    _ => hasUrdu ? 'Urdu: unattributed translation, needs review' : null,
  };

  final int id;
  final String name;
  final String category;
  final int lines;
  final String opening;
  final String? nameArabic;
  final String? nameUrdu;

  /// Text source: 'abt' (Ahlul Bayt Treasures), 'duas.pro' or 'duas.org'.
  final String src;

  /// `ur_status` in index.json: 'verified' (every line has Urdu from a
  /// published translation), 'complete' (every line has Urdu; lines no
  /// published source covered were translated for this app, `us: hark`),
  /// 'mixed' (every line has Urdu, some of it from
  /// duas.pro, unattributed), 'partial' (some lines lack Urdu),
  /// 'unverified' (all Urdu from duas.pro) or 'needs_review' (no Urdu).
  final String? urStatus;

  /// `src_ur` in index.json: 'mafatih-najafi', 'fzic', 'quran-maududi',
  /// 'duas.pro'.
  final List<String> urSources;
  final DuaMeta meta;

  bool get hasUrdu =>
      urStatus == null ? src == 'duas.pro' : urStatus != 'needs_review';

  /// Title in the UI language (curated Urdu titles; the data's own
  /// `name_ur` is kept but not shown because many are section headings).
  String get title => L10n.data(name);

  String get sourceLabel => switch (src) {
    'duas.pro' =>
      'Arabic, English, transliteration and Urdu: duas.pro Shia Duas API'.tr,
    'duas.org' => 'Arabic, transliteration and English: duas.org'.tr,
    _ => 'Arabic, transliteration and English: Ahlul Bayt Treasures (MIT)'.tr,
  };

  /// Where the Urdu comes from, for the details card.
  String? get urduNote {
    if (!hasUrdu) return null;
    final parts = <String>[
      if (urSources.contains('mafatih-najafi'))
        'Mafatih al-Jinan, tr. Riaz Hussain Najafi et al. (mafatih.duas.co)'.tr,
      if (urSources.contains('fzic'))
        'fzic.org library (Mafatih Urdu; Sahifa: tr. Mufti Jafar Husain)'.tr,
      if (urSources.contains('quran-maududi'))
        'Qur\'an verses: tr. Abul A\'la Maududi (Tanzil)'.tr,
      if (urSources.contains('hark'))
        'Lines with no published Urdu: translated for this app in the style of the Mafatih Urdu'
            .tr,
      if (urSources.contains('duas.pro'))
        'duas.pro (unattributed, reads as machine-assisted; not reviewed)'.tr,
    ];
    final s = parts.isEmpty
        ? 'duas.pro'
        : parts.join(L10n.isUrdu ? '؛ ' : '; ');
    return urStatus == 'partial'
        ? '@s. Some lines have no Urdu yet.'.trParams({'s': s})
        : s;
  }

  factory DuaInfo.fromJson(Map<String, dynamic> j) => DuaInfo(
    id: j['id'] as int,
    name: (j['name'] as String).replaceAll(RegExp(r'\s+'), ' ').trim(),
    category: j['category'] as String,
    lines: j['lines'] as int,
    opening: (j['opening'] as String?) ?? '',
    nameArabic: j['name_ar'] as String?,
    nameUrdu: j['name_ur'] as String?,
    src: (j['src'] as String?) ?? 'abt',
    urStatus: j['ur_status'] as String?,
    urSources: ((j['src_ur'] as List?) ?? const []).cast<String>(),
    meta: j['meta'] is Map<String, dynamic>
        ? DuaMeta.fromJson(j['meta'] as Map<String, dynamic>)
        : const DuaMeta(),
  );
}

/// Researched facts about a text, each with the page it came from.
class DuaMeta {
  const DuaMeta({
    this.masum,
    this.attributedTo,
    this.occasion,
    this.sourceBook,
    this.sourceUrl,
    this.verification,
    this.note,
  });

  final String? masum;
  final String? attributedTo;
  final String? occasion;
  final String? sourceBook;
  final String? sourceUrl;
  final String? verification;
  final String? note;

  bool get isEmpty =>
      attributedTo == null && occasion == null && sourceBook == null;

  static const masumNames = {
    'prophet': 'Prophet Muhammad (s)',
    'fatima': 'Lady Fatima al-Zahra (a)',
    'ali': 'Imam Ali (a)',
    'hasan': 'Imam Hasan (a)',
    'husayn': 'Imam Husayn (a)',
    'sajjad': 'Imam Zayn al-Abidin (a)',
    'baqir': 'Imam Muhammad al-Baqir (a)',
    'sadiq': 'Imam Ja\'far al-Sadiq (a)',
    'kazim': 'Imam Musa al-Kazim (a)',
    'rida': 'Imam Ali al-Rida (a)',
    'jawad': 'Imam Muhammad al-Jawad (a)',
    'hadi': 'Imam Ali al-Hadi (a)',
    'askari': 'Imam Hasan al-Askari (a)',
    'mahdi': 'Imam al-Mahdi (aj)',
  };

  String? get masumName => L10n.maybe(masumNames[masum]);

  String? get attributedToText => L10n.maybe(attributedTo);
  String? get occasionText => L10n.maybe(occasion);
  String? get sourceBookText => L10n.maybe(sourceBook);
  String? get noteText => L10n.maybe(note);

  factory DuaMeta.fromJson(Map<String, dynamic> j) => DuaMeta(
    masum: j['masum'] as String?,
    attributedTo: j['attributed_to'] as String?,
    occasion: j['occasion'] as String?,
    sourceBook: j['source_book'] as String?,
    sourceUrl: j['source_url'] as String?,
    verification: j['verification'] as String?,
    note: j['note'] as String?,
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
    this.urduSource,
    this.instruction,
    this.heading,
  });

  final String? number;
  final String? arabic;
  final String? transliteration;
  final String? english;
  final String? urdu;

  /// `us`: 'mdc' (Mafatih, Najafi), 'fzic' (fzic.org library), 'quran'
  /// (Maududi), 'hark' (translated for this app where no published Urdu
  /// covered the line) or 'duas.pro'.
  final String? urduSource;
  final String? instruction;
  final String? heading;

  bool get isRecited => arabic != null;

  /// Heading / rubric in the UI language (app-curated Urdu for the
  /// English rubrics of the source; never the recited text).
  String? get headingText => L10n.maybe(heading);
  String? get instructionText => L10n.maybe(instruction);

  factory DuaLine.fromJson(Map<String, dynamic> j) => DuaLine(
    number: j['n'] as String?,
    arabic: j['a'] as String?,
    transliteration: j['t'] as String?,
    english: j['e'] as String?,
    urdu: j['u'] as String?,
    urduSource: j['us'] as String?,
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

/// A curated, ordered collection of texts (redesign "collections" idea).
/// Ids reference the single stored record in assets/duas/index.json, so a
/// text that belongs to several collections is never duplicated, and every
/// text also stays in its original library section (category).
class DuaCollection {
  const DuaCollection({
    required this.key,
    required this.group,
    required this.titleEn,
    required this.titleUr,
    required this.subtitleEn,
    required this.subtitleUr,
    required this.icon,
    required this.ids,
  });

  final String key;
  final String group;
  final String titleEn;
  final String titleUr;
  final String subtitleEn;
  final String subtitleUr;
  final String icon;
  final List<int> ids;

  String title(bool urdu) => urdu && titleUr.isNotEmpty ? titleUr : titleEn;
  String subtitle(bool urdu) =>
      urdu && subtitleUr.isNotEmpty ? subtitleUr : subtitleEn;

  /// Groups in display order: (group key, English title).
  static const groups = [
    ('time', 'Daily & Weekly'),
    ('occasion', 'Occasions'),
    ('ziyarat', 'Ziyarat'),
    ('books', 'Supplications'),
    ('amal', 'A\'mal'),
  ];

  static IconData iconFor(String name) => switch (name) {
    'wb_sunny' => Icons.wb_sunny_rounded,
    'wb_twilight' => Icons.wb_twilight_rounded,
    'nights_stay' => Icons.nights_stay_rounded,
    'mosque' => Icons.mosque_rounded,
    'water_drop' => Icons.water_drop_rounded,
    'date_range' => Icons.date_range_rounded,
    'celebration' => Icons.celebration_rounded,
    'auto_stories' => Icons.auto_stories_rounded,
    'location_city' => Icons.location_city_rounded,
    'star' => Icons.star_rounded,
    'self_improvement' => Icons.self_improvement_rounded,
    _ => Icons.menu_book_rounded,
  };

  factory DuaCollection.fromJson(Map<String, dynamic> j) => DuaCollection(
    key: j['key'] as String,
    group: j['group'] as String,
    titleEn: j['title_en'] as String,
    titleUr: (j['title_ur'] as String?) ?? '',
    subtitleEn: (j['subtitle_en'] as String?) ?? '',
    subtitleUr: (j['subtitle_ur'] as String?) ?? '',
    icon: (j['icon'] as String?) ?? 'menu_book',
    ids: (j['ids'] as List).cast<int>(),
  );
}
