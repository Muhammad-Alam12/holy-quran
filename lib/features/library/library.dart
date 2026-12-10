import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/routes/app_routes.dart';
import '../../core/i18n/l10n.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/widgets/reader_actions.dart';
import '../../core/widgets/speak_sheet.dart';
import '../duas/presentation/controllers/duas_controller.dart';
import '../../core/widgets/ui_kit.dart';
import '../duas/presentation/widgets/dua_settings_sheet.dart';
import '../../core/services/ads_service.dart';

// ---------------------------------------------------------------- models --

class NahjPara {
  NahjPara(
    this.arabic,
    this.english,
    this.englishIsAi,
    this.urdu,
    this.url, {
    this.urduIsAi = true,
    this.englishBy,
    this.urduBy,
  });

  /// Translator names when the data gives them ('et' / 'ut').
  final String? englishBy;
  final String? urduBy;
  final String arabic;
  final String? english;
  final bool englishIsAi;
  final String? urdu;
  final String? url;

  /// Urdu is machine translated unless the data marks it human ('us': 'h').
  final bool urduIsAi;
}

class NahjItem {
  NahjItem(this.part, this.number, this.title, this.paras);
  final String part; // 1 sermons, 2 letters, 3 sayings
  final int number;
  final String title;
  final List<NahjPara> paras;
  String get key => 'nahj:$part:$number';

  /// Start of the first Urdu paragraph, used as the list subtitle with the
  /// Urdu UI (the titles in the data are English only).
  String? get urduSnippet {
    for (final p in paras) {
      final u = p.urdu?.trim();
      if (u != null && u.isNotEmpty) return u;
    }
    return null;
  }
}

class Hadith {
  Hadith(
    this.chapterRef,
    this.number,
    this.arabic,
    this.english,
    this.translator,
    this.gradings,
    this.isnad,
    this.urdu, {
    this.urduIsAi = true,
  });
  final bool urduIsAi;
  final String chapterRef; // vol:book:chapter
  final int number;
  final String arabic;
  final String english;
  final String translator;
  final List<String> gradings;
  final String? isnad;
  final String? urdu;
  String get key => 'kafi:$chapterRef:$number';
  String get reference {
    final p = chapterRef.split(':');
    return L10n.kafiReference(p[0], p[1], p[2], number);
  }
}

class KafiChapter {
  KafiChapter(this.ref, this.title, this.titleAr, this.hadith);
  final String ref;
  final String title;
  final String? titleAr;
  final List<Hadith> hadith;

  /// English title with the English UI; the Arabic chapter title (from the
  /// source) with the Urdu UI, since the data has no Urdu titles and
  /// religious titles are not machine-translated. A chapter without an
  /// Arabic title is shown as «باب N».
  String get displayTitle {
    if (!L10n.isUrdu) return title;
    if (titleAr?.isNotEmpty ?? false) return titleAr!;
    return chapterLabel;
  }

  /// «باب N» / "Chapter N" (the chapter number within its book).
  String get chapterLabel => 'Chapter @n'.trParams({'n': ref.split(':').last});
}

Map<String, dynamic> _decode(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

// --------------------------------------------------------------- service --

/// Loads Nahj al-Balagha and Al-Kafi from bundled JSON, keeps bookmarks.
class LibraryService extends GetxService {
  static const _bmKey = 'library_bookmarks';
  static const parts = {'1': 'Sermons', '2': 'Letters', '3': 'Sayings'};
  static String partName(String k) => (parts[k] ?? '').tr;
  static const _singular = {'1': 'Sermon', '2': 'Letter', '3': 'Saying'};

  /// "Sermon 12" / "خطبہ 12".
  static String itemLabel(String part, int number) =>
      '@part @n'.trParams({'part': (_singular[part] ?? '').tr, 'n': '$number'});

  final RxList<String> bookmarks = <String>[].obs;
  Map<String, List<NahjItem>>? _nahj;
  List<(int, List<KafiChapter>)>? _kafi;

  LibraryService init() {
    bookmarks.assignAll(
      Get.find<SettingsService>().prefs.getStringList(_bmKey) ?? const [],
    );
    return this;
  }

  bool isBookmarked(String key) => bookmarks.contains(key);

  Future<void> toggleBookmark(String key) async {
    final added = !bookmarks.contains(key);
    added ? bookmarks.insert(0, key) : bookmarks.remove(key);
    await Get.find<SettingsService>().prefs.setStringList(
      _bmKey,
      bookmarks.toList(),
    );
    // v1.7.0: after it is saved (counted only on a reading page).
    if (added) adsService()?.onAction(AdActions.libraryBookmark);
  }

  Future<Map<String, List<NahjItem>>> nahj() async {
    if (_nahj != null) return _nahj!;
    final raw = await rootBundle.loadString('assets/library/nahj.json');
    final j = await compute(_decode, raw);
    final out = <String, List<NahjItem>>{};
    for (final p in (j['parts'] as List).cast<Map<String, dynamic>>()) {
      final key = p['key'] as String;
      out[key] = [
        for (final it in (p['items'] as List).cast<Map<String, dynamic>>())
          NahjItem(key, it['n'] as int, (it['t'] as String?) ?? '', [
            for (final para in (it['p'] as List).cast<Map<String, dynamic>>())
              NahjPara(
                (para['a'] as String?) ?? '',
                para['e'] as String?,
                para['es'] == 'ai',
                para['u'] as String?,
                para['url'] as String?,
                urduIsAi: para['us'] != 'h',
                englishBy: para['et'] is String ? para['et'] as String : null,
                urduBy: para['ut'] is String ? para['ut'] as String : null,
              ),
          ]),
      ];
    }
    return _nahj = out;
  }

  Future<List<(int, List<KafiChapter>)>> kafi() async {
    if (_kafi != null) return _kafi!;
    final raw = await rootBundle.loadString('assets/library/kafi.json');
    final j = await compute(_decode, raw);
    final out = <(int, List<KafiChapter>)>[];
    for (final v in (j['volumes'] as List).cast<Map<String, dynamic>>()) {
      out.add((
        v['v'] as int,
        [
          for (final c in (v['chapters'] as List).cast<Map<String, dynamic>>())
            KafiChapter(
              c['ref'] as String,
              (c['t'] as String?) ?? '',
              c['ta'] as String?,
              [
                for (final h in (c['h'] as List).cast<Map<String, dynamic>>())
                  Hadith(
                    c['ref'] as String,
                    h['n'] as int,
                    (h['a'] as String?) ?? '',
                    (h['e'] as String?) ?? '',
                    (h['tr'] as String?) ?? '',
                    ((h['g'] as List?) ?? const []).cast<String>(),
                    h['i'] as String?,
                    h['u'] as String?,
                    urduIsAi: h['us'] != 'h',
                  ),
              ],
            ),
        ],
      ));
    }
    return _kafi = out;
  }
}

// ------------------------------------------------------------ shared ui ---

class _ArabicBlock extends StatelessWidget {
  const _ArabicBlock(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    return Obx(
      () => !s.showArabic.value
          ? const SizedBox.shrink()
          : SelectableText(
              text,
              contextMenuBuilder: speakSelectionMenuFor('ar-SA'),
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: AppFonts.arabic,
                fontSize: s.arabicFontSize.value * 0.85,
                height: 1.9,
              ),
            ),
    );
  }
}

class _TranslationBlock extends StatelessWidget {
  const _TranslationBlock({
    this.english,
    this.englishNote,
    this.englishIsAi = false,
    this.urdu,
    this.urduIsAi = true,
    this.urduBy,
  });
  final String? urduBy;
  final String? english;
  final String? englishNote;
  final bool englishIsAi;
  final String? urdu;
  final bool urduIsAi;

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    return Obx(() {
      final size = s.translationFontSize.value;
      final wantUr = s.showUrduTr;
      final wantEn = s.showEnglishTr;
      final showUr = wantUr && urdu != null;
      final urduUi = L10n.isUrdu;
      // English UI falls back to English when Urdu is wanted but missing;
      // the Urdu UI says the Urdu is missing instead of showing English.
      final showEn =
          english != null && (wantEn || (wantUr && urdu == null && !urduUi));
      final urduMissing = wantUr && urdu == null && urduUi && !wantEn;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showEn) ...[
            const SizedBox(height: 10),
            SelectableText(
              english!,
              contextMenuBuilder: speakSelectionMenuFor('en-US'),
              style: AppFonts.englishReadingStyle(size: size),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: englishIsAi
                  ? InfoBadge(
                      'Machine translation · needs review'.tr,
                      icon: Icons.smart_toy_outlined,
                    )
                  : englishNote == null
                  ? const SizedBox.shrink()
                  : InfoBadge(
                      englishNote!,
                      color: AppColors.primary,
                      icon: Icons.verified_outlined,
                    ),
            ),
            if (wantUr && urdu == null && !wantEn) ...[
              const SizedBox(height: 4),
              Text(
                'No Urdu for this paragraph yet; English shown (needs review)'
                    .tr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AppColors.accent,
                ),
              ),
            ],
          ],
          if (urduMissing) ...[
            const SizedBox(height: 8),
            Text(
              'Urdu translation of this paragraph is not available yet'.tr,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.accent),
            ),
          ],
          if (showUr) ...[
            const SizedBox(height: 10),
            SelectableText(
              urdu!,
              contextMenuBuilder: speakSelectionMenuFor('ur-PK'),
              textAlign: TextAlign.start,
              textDirection: TextDirection.rtl,
              style: AppFonts.urduReadingStyle(null),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: urduIsAi
                  ? InfoBadge(
                      'Urdu: machine translation, needs review'.tr,
                      icon: Icons.smart_toy_outlined,
                    )
                  : InfoBadge(
                      urduBy == null
                          ? 'Urdu: human translation'.tr
                          : '${'Urdu: human translation'.tr} · ${L10n.person(urduBy!)}',
                      color: AppColors.primary,
                      icon: Icons.verified_outlined,
                    ),
            ),
          ],
        ],
      );
    });
  }
}

Widget _loading<T>(Future<T> f, Widget Function(T) builder) => FutureBuilder<T>(
  future: f,
  builder: (_, snap) {
    if (snap.hasError) {
      return EmptyState.error(message: 'Could not load this book.'.tr);
    }
    if (!snap.hasData) {
      return const LoadingView();
    }
    return builder(snap.data as T);
  },
);

// ----------------------------------------------------------- home page ---

class LibraryHomePage extends StatelessWidget {
  const LibraryHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var n = 0;
    Widget tile(
      IconData icon,
      String title,
      String sub,
      String ar,
      VoidCallback onTap,
    ) => FadeSlideIn(
      index: ++n,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        // v1.4: one minimum height so the cards form an even column.
        child: ListTile(
          minTileHeight: 84,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 8,
          ),
          // Redesign: rounded icon badge instead of a circle.
          leading: IconBadge(icon),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(sub),
          trailing: Text(
            ar,
            style: TextStyle(
              fontFamily: AppFonts.arabic,
              fontSize: 16,
              color: theme.colorScheme.primary,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text('Islamic Library'.tr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          tile(
            Icons.auto_stories_rounded,
            'Nahj al-Balagha'.tr,
            'Sermons, letters and sayings of Imam Ali (a)'.tr,
            'نهج البلاغة',
            () => Get.toNamed(AppRoutes.nahj),
          ),
          tile(
            Icons.format_quote_rounded,
            'Hadith — Al-Kafi'.tr,
            'Shaykh al-Kulayni, with scholars\' gradings'.tr,
            'الكافي',
            () => Get.toNamed(AppRoutes.kafi),
          ),
          tile(
            Icons.import_contacts_rounded,
            'Sahifa Sajjadiya'.tr,
            'Supplications of Imam Zayn al-Abidin (a)'.tr,
            'الصحيفة السجادية',
            () => Get.toNamed(
              AppRoutes.duaList,
              arguments: {'category': 'sahifa'},
            ),
          ),
          tile(
            Icons.star_rounded,
            'The 14 Masumeen'.tr,
            'Lives of the Prophet (s), Lady Fatima (a) and the Imams'.tr,
            'المعصومون',
            () => Get.toNamed(AppRoutes.masumeen),
          ),
          tile(
            Icons.calendar_month_rounded,
            'Islamic history by date'.tr,
            'Births, martyrdoms and occasions'.tr,
            'التقويم',
            () => Get.toNamed(AppRoutes.calendar),
          ),
          tile(
            Icons.bookmarks_rounded,
            'My saved items'.tr,
            'Bookmarked hadith, sermons and favourite duas'.tr,
            'المحفوظات',
            () => Get.toNamed(AppRoutes.librarySaved),
          ),
          const SizedBox(height: 8),
          Text(
            'Texts are bundled and work offline. Nahj al-Balagha and Al-Kafi come from ThaqalaynData (CC0, from thaqalayn.net); Nahj al-Balagha translations are matched from nahjulbalagha.app (Sayed Ali Reza; Mufti Jafar Husain / Zeeshan Haider Jawadi). Machine translations are labelled.'
                .tr,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------ Nahj al-Balagha ---

class NahjPage extends StatelessWidget {
  const NahjPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryService>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Nahj al-Balagha'.tr),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Sermons'.tr),
              Tab(text: 'Letters'.tr),
              Tab(text: 'Sayings'.tr),
            ],
          ),
        ),
        body: _loading<Map<String, List<NahjItem>>>(
          lib.nahj(),
          (data) => TabBarView(
            children: [
              for (final k in ['1', '2', '3']) _NahjList(items: data[k] ?? []),
            ],
          ),
        ),
      ),
    );
  }
}

class _NahjList extends StatefulWidget {
  const _NahjList({required this.items});
  final List<NahjItem> items;
  @override
  State<_NahjList> createState() => _NahjListState();
}

class _NahjListState extends State<_NahjList> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final items = q.isEmpty
        ? widget.items
        : widget.items
              .where(
                (i) =>
                    i.title.toLowerCase().contains(q) ||
                    '${i.number}' == q ||
                    i.paras.any(
                      (p) =>
                          (p.english ?? '').toLowerCase().contains(q) ||
                          (p.urdu ?? '').contains(q) ||
                          p.arabic.contains(q),
                    ),
              )
              .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search or number'.tr,
            ),
            onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) {
              final it = items[i];
              final urduUi = L10n.isUrdu;
              final snippet = urduUi ? it.urduSnippet : null;
              return ListTile(
                leading: StarNumber(it.number, size: 42),
                title: Text(
                  it.title.isEmpty || urduUi
                      ? LibraryService.itemLabel(it.part, it.number)
                      : it.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: snippet == null
                    ? null
                    : Text(
                        snippet,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                onTap: () => Get.to(() => NahjItemPage(item: it)),
              );
            },
          ),
        ),
      ],
    );
  }
}

class NahjItemPage extends StatelessWidget {
  const NahjItemPage({super.key, required this.item});
  final NahjItem item;

  String _plain() {
    final s = Get.find<SettingsService>();
    return [
      L10n.isUrdu
          ? '${'Nahj al-Balagha'.tr} — ${LibraryService.itemLabel(item.part, item.number)}'
          : '${'Nahj al-Balagha'.tr} — ${LibraryService.partName(item.part)} ${item.number}: ${item.title}',
      for (final p in item.paras)
        [
          if (s.showArabic.value) p.arabic,
          if (s.showEnglishTr ||
              (s.showUrduTr && p.urdu == null && !L10n.isUrdu))
            p.english,
          if (s.showUrduTr) p.urdu,
        ].whereType<String>().join('\n'),
      [
        'Source: @src'.trParams({
          'src': item.paras.first.url ?? 'thaqalayn.net',
        }),
        if (s.showUrduTr && item.paras.any((p) => p.urdu != null && p.urduIsAi))
          'Urdu: machine translation, needs review'.tr,
      ].join('\n'),
    ].join('\n\n');
  }

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(LibraryService.itemLabel(item.part, item.number)),
        actions: [
          Obx(() {
            final on = lib.isBookmarked(item.key);
            return IconButton(
              tooltip: 'Bookmark'.tr,
              icon: Icon(
                on ? Icons.bookmark_rounded : Icons.bookmark_border,
                color: on ? AppColors.accent : null,
              ),
              onPressed: () => lib.toggleBookmark(item.key),
            );
          }),
          // v1.6.0: listen to the whole sermon / letter / saying (pure
          // voice per language) and ask AI about it.
          ListenAction(
            title: LibraryService.itemLabel(item.part, item.number),
            text: () => WholeText.join(
              arabic: item.paras.map((p) => p.arabic),
              urdu: item.paras.map((p) => p.urdu),
              english: item.paras.map((p) => p.english),
            ),
          ),
          AskAiAction(
            prompt: () => 'Explain @item of Nahj al-Balagha in simple words: its meaning, context and lessons.'
                .trParams({
                  'item': L10n.isUrdu || item.title.isEmpty
                      ? LibraryService.itemLabel(item.part, item.number)
                      : '${LibraryService.itemLabel(item.part, item.number)} ("${item.title}")',
                }),
          ),
          IconButton(
            tooltip: 'Share'.tr,
            icon: const Icon(Icons.share_outlined),
            onPressed: () =>
                SharePlus.instance.share(ShareParams(text: _plain())),
          ),
          IconButton(
            tooltip: 'Reading settings'.tr,
            icon: Icon(Icons.tune_rounded),
            onPressed: DuaSettingsSheet.show,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (!L10n.isUrdu && item.title.isNotEmpty) ...[
            Text(item.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
          ],
          for (final p in item.paras)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ArabicBlock(p.arabic),
                    _TranslationBlock(
                      english: p.english,
                      englishIsAi: p.englishIsAi,
                      englishNote: 'Tr. @name'.trParams({
                        'name': L10n.person(p.englishBy ?? 'Sayed Ali Reza'),
                      }),
                      urdu: p.urdu,
                      urduIsAi: p.urduIsAi,
                      urduBy: p.urduBy,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Source: @src'.trParams({
              'src': item.paras.first.url ?? 'thaqalayn.net',
            }),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Kafi ---

class KafiPage extends StatelessWidget {
  const KafiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Al-Kafi'.tr)),
      body: _loading<List<(int, List<KafiChapter>)>>(
        lib.kafi(),
        (vols) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                'Hadith with a human English translation (HubeAli.com, Shaykh Muhammad Sarwar). Each shows the gradings given by Allamah al-Majlisi and Shaykh al-Behbudi where available; the app adds no grading of its own.'
                    .tr,
                style: theme.textTheme.bodySmall,
              ),
            ),
            for (final (v, chapters) in vols)
              Card(
                child: ExpansionTile(
                  title: Text('Volume @v'.trParams({'v': '$v'})),
                  subtitle: Text(
                    '@c chapters • @h hadith'.trParams({
                      'c': '${chapters.length}',
                      'h':
                          '${chapters.fold<int>(0, (a, c) => a + c.hadith.length)}',
                    }),
                  ),
                  children: [
                    for (final c in chapters)
                      ListTile(
                        dense: true,
                        title: Text(
                          c.displayTitle,
                          style: L10n.isUrdu && c.titleAr != null
                              ? const TextStyle(fontFamily: AppFonts.arabic)
                              : null,
                        ),
                        subtitle: L10n.isUrdu
                            ? Text(c.chapterLabel)
                            : c.titleAr == null
                            ? null
                            : Text(
                                c.titleAr!,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                  fontFamily: AppFonts.arabic,
                                ),
                              ),
                        trailing: Text('${c.hadith.length}'),
                        onTap: () => Get.to(() => KafiChapterPage(chapter: c)),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class KafiChapterPage extends StatelessWidget {
  const KafiChapterPage({super.key, required this.chapter});
  final KafiChapter chapter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          chapter.displayTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          // v1.6.0: listen to the whole chapter and ask AI about it.
          ListenAction(
            title: chapter.displayTitle,
            text: () => WholeText.join(
              arabic: chapter.hadith.map((h) => h.arabic),
              urdu: chapter.hadith.map((h) => h.urdu),
              english: chapter.hadith.map((h) => h.english),
            ),
          ),
          AskAiAction(
            prompt: () => 'Explain the hadith of the Al-Kafi chapter "@name" in simple words: their meaning and lessons.'
                .trParams({'name': chapter.displayTitle}),
          ),
          IconButton(
            tooltip: 'Reading settings'.tr,
            icon: Icon(Icons.tune_rounded),
            onPressed: DuaSettingsSheet.show,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
        children: [for (final h in chapter.hadith) HadithCard(hadith: h)],
      ),
    );
  }
}

class HadithCard extends StatelessWidget {
  const HadithCard({super.key, required this.hadith});
  final Hadith hadith;

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryService>();
    final theme = Theme.of(context);
    final h = hadith;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(h.reference, style: theme.textTheme.labelLarge),
                ),
                Obx(() {
                  final on = lib.isBookmarked(h.key);
                  return IconButton(
                    tooltip: 'Bookmark'.tr,
                    icon: Icon(
                      on ? Icons.bookmark_rounded : Icons.bookmark_border,
                      color: on ? AppColors.accent : null,
                    ),
                    onPressed: () => lib.toggleBookmark(h.key),
                  );
                }),
                // v1.6.0: listen to this hadith and ask AI about it.
                ListenAction(
                  title: h.reference,
                  text: () => WholeText(
                    arabic: h.arabic,
                    urdu: h.urdu,
                    english: h.english,
                  ),
                ),
                AskAiAction(
                  prompt: () => 'Explain this hadith (@ref) in simple words: its meaning and lessons.'
                      .trParams({'ref': h.reference}),
                ),
                IconButton(
                  tooltip: 'Share'.tr,
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(
                      text: L10n.isUrdu && h.urdu != null
                          ? '${h.arabic}\n\n${h.urdu}\n\n${h.reference}'
                          : '${h.arabic}\n\n${h.english}\n\n${h.reference}',
                    ),
                  ),
                ),
              ],
            ),
            _ArabicBlock(h.arabic),
            _TranslationBlock(
              english: h.english,
              englishNote: 'Tr. @name'.trParams({
                'name': L10n.person(h.translator),
              }),
              urdu: h.urdu,
              urduIsAi: h.urduIsAi,
            ),
            if (h.gradings.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Grading'.tr, style: theme.textTheme.labelLarge),
              for (final g in h.gradings)
                Text(
                  '• ${L10n.kafiGrading(g)}',
                  style: theme.textTheme.bodySmall,
                ),
            ] else ...[
              const SizedBox(height: 10),
              Text(
                'No grading recorded in the source.'.tr,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- saved ----

class LibrarySavedPage extends StatelessWidget {
  const LibrarySavedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryService>();
    final duas = Get.find<DuasController>();
    return Scaffold(
      appBar: AppBar(title: Text('My saved items'.tr)),
      body: Obx(() {
        final favs = duas.favourites.toList();
        final bms = lib.bookmarks.toList();
        if (favs.isEmpty && bms.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                'Nothing saved yet. Tap the star on a dua or the bookmark on a sermon or hadith.'
                    .tr,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (favs.isNotEmpty) _Header('Favourite duas & ziyarat'.tr),
            for (final id in favs)
              if (duas.byId(id) case final d?)
                ListTile(
                  leading: const Icon(
                    Icons.star_rounded,
                    color: AppColors.accent,
                  ),
                  title: Text(d.title),
                  onTap: () =>
                      Get.toNamed(AppRoutes.duaReader, arguments: {'id': id}),
                ),
            if (bms.isNotEmpty) _Header('Nahj al-Balagha & Hadith'.tr),
            for (final k in bms) _BookmarkTile(keyStr: k),
          ],
        );
      }),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class _BookmarkTile extends StatelessWidget {
  const _BookmarkTile({required this.keyStr});
  final String keyStr;

  @override
  Widget build(BuildContext context) {
    final lib = Get.find<LibraryService>();
    final p = keyStr.split(':');
    if (p.first == 'nahj' && p.length == 3) {
      return ListTile(
        leading: const Icon(Icons.auto_stories_rounded),
        title: Text(
          '${'Nahj al-Balagha'.tr} — ${LibraryService.itemLabel(p[1], int.tryParse(p[2]) ?? 0)}',
        ),
        onTap: () async {
          final data = await lib.nahj();
          final it = data[p[1]]?.firstWhereOrNull((i) => '${i.number}' == p[2]);
          if (it != null) Get.to(() => NahjItemPage(item: it));
        },
      );
    }
    if (p.first == 'kafi' && p.length == 5) {
      return ListTile(
        leading: const Icon(Icons.format_quote_rounded),
        title: Text('${'Al-Kafi'.tr} ${p[1]}:${p[2]}:${p[3]} #${p[4]}'),
        onTap: () async {
          final vols = await lib.kafi();
          for (final (_, chapters) in vols) {
            for (final c in chapters) {
              if (c.ref == '${p[1]}:${p[2]}:${p[3]}') {
                final h = c.hadith.firstWhereOrNull(
                  (x) => '${x.number}' == p[4],
                );
                if (h != null) {
                  Get.to(
                    () => Scaffold(
                      appBar: AppBar(title: Text(h.reference)),
                      body: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [HadithCard(hadith: h)],
                      ),
                    ),
                  );
                }
                return;
              }
            }
          }
        },
      );
    }
    return const SizedBox.shrink();
  }
}
