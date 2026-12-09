import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/quran_languages.dart';
import '../../core/services/settings_service.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/widgets/speak_sheet.dart';
import '../library/library.dart';
import '../quran/domain/entities/ayah_search_result.dart';
import '../quran/domain/repositories/quran_repository.dart';
import 'text_search_service.dart';

enum SearchFilter { all, quran, duas, library }

class GlobalSearchController extends GetxController {
  final RxString query = ''.obs;
  final Rx<SearchFilter> filter = SearchFilter.all.obs;
  final RxList<AyahSearchResult> quran = <AyahSearchResult>[].obs;
  final RxList<TextHit> duas = <TextHit>[].obs;
  final RxList<TextHit> library = <TextHit>[].obs;
  final RxBool searching = false.obs;
  final RxBool searched = false.obs;
  final text = TextEditingController();
  Timer? _debounce;
  int _token = 0;

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Map && a['q'] is String) {
      text.text = a['q'] as String;
      onChanged(text.text);
    }
  }

  void onChanged(String v) {
    query.value = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), run);
  }

  Future<void> run() async {
    final q = query.value.trim();
    final token = ++_token;
    if (q.length < 2) {
      quran.clear();
      duas.clear();
      library.clear();
      searched.value = false;
      return;
    }
    searching.value = true;
    try {
      final lang = Get.find<SettingsService>().translationLang.value;
      final svc = TextSearchService.to;
      final results = await Future.wait([
        Get.isRegistered<QuranRepository>()
            ? Get.find<QuranRepository>().searchAyahs(q, lang: lang, limit: 60)
            : Future.value(<AyahSearchResult>[]),
        svc.searchDuas(q).catchError((_) => <TextHit>[]),
        svc.searchLibrary(q).catchError((_) => <TextHit>[]),
      ]);
      if (token != _token) return;
      quran.assignAll(results[0] as List<AyahSearchResult>);
      duas.assignAll(results[1] as List<TextHit>);
      library.assignAll(results[2] as List<TextHit>);
      searched.value = true;
    } finally {
      if (token == _token) searching.value = false;
    }
  }

  @override
  void onClose() {
    _debounce?.cancel();
    text.dispose();
    super.onClose();
  }
}

/// Search every text in the app: Quran, duas & ziyarat, Nahj al-Balagha,
/// Al-Kafi. Works offline. Long-press a result to hear it.
class GlobalSearchPage extends StatelessWidget {
  const GlobalSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(GlobalSearchController());
    final theme = Theme.of(context);
    final lang = QuranLanguages.byCode(
      Get.find<SettingsService>().translationLang.value,
    );
    return Scaffold(
      appBar: AppBar(title: Text('Search everything'.tr)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: c.text,
              autofocus: true,
              onChanged: c.onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Word in Arabic, English, Urdu or 2:255'.tr,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: Obx(
                  () => c.query.value.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            c.text.clear();
                            c.onChanged('');
                          },
                        ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: Obx(() {
              final counts = {
                SearchFilter.all:
                    c.quran.length + c.duas.length + c.library.length,
                SearchFilter.quran: c.quran.length,
                SearchFilter.duas: c.duas.length,
                SearchFilter.library: c.library.length,
              };
              final labels = {
                SearchFilter.all: 'All'.tr,
                SearchFilter.quran: 'Quran'.tr,
                SearchFilter.duas: 'Duas & Ziyarat'.tr,
                SearchFilter.library: 'Library'.tr,
              };
              return ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final f in SearchFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          c.searched.value
                              ? '${labels[f]} (${counts[f]})'
                              : labels[f]!,
                        ),
                        selected: c.filter.value == f,
                        onSelected: (_) => c.filter.value = f,
                      ),
                    ),
                ],
              );
            }),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Obx(() {
              if (c.searching.value) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Searching the Quran, duas and library…'.tr),
                    ],
                  ),
                );
              }
              if (!c.searched.value) return const _SearchHint();
              final f = c.filter.value;
              final showQ = f == SearchFilter.all || f == SearchFilter.quran;
              final showD = f == SearchFilter.all || f == SearchFilter.duas;
              final showL = f == SearchFilter.all || f == SearchFilter.library;
              final items = <Widget>[];
              void section(String title, int n) => items.add(
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Text(
                    '$title  •  $n',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              );
              if (showQ && c.quran.isNotEmpty) {
                section('Holy Quran'.tr, c.quran.length);
                for (final r
                    in (f == SearchFilter.all ? c.quran.take(15) : c.quran)) {
                  items.add(
                    _ResultCard(
                      icon: Icons.menu_book_rounded,
                      title:
                          '${L10n.surahName(r.surah.id, r.surah.transliteration)} ${r.ayah.key}',
                      arabic: r.ayah.arabic,
                      quranFont: true,
                      subtitle: r.ayah.translation,
                      subtitleRtl: lang.isRtl,
                      query: c.query.value,
                      onTap: () => Get.toNamed(
                        AppRoutes.surahReader,
                        arguments: {
                          'surahId': r.surah.id,
                          'ayahId': r.ayah.number,
                        },
                      ),
                    ),
                  );
                }
              }
              if (showD && c.duas.isNotEmpty) {
                section('Duas, Ziyarat & Sahifa'.tr, c.duas.length);
                for (final h
                    in (f == SearchFilter.all ? c.duas.take(15) : c.duas)) {
                  items.add(_hitCard(h, c.query.value));
                }
              }
              if (showL && c.library.isNotEmpty) {
                section('Nahj al-Balagha & Al-Kafi'.tr, c.library.length);
                for (final h
                    in (f == SearchFilter.all
                        ? c.library.take(15)
                        : c.library)) {
                  items.add(_hitCard(h, c.query.value));
                }
              }
              if (items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 48,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No matches. Try another word or spelling.'.tr,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (f == SearchFilter.all) {
                items.add(
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Showing the top results of each type. Pick a filter to see all.'
                          .tr,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: items,
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _hitCard(TextHit h, String q) => _ResultCard(
    icon: switch (h.source) {
      SearchSource.dua => Icons.volunteer_activism_rounded,
      SearchSource.nahj => Icons.auto_stories_rounded,
      _ => Icons.format_quote_rounded,
    },
    title: h.title,
    arabic: h.isArabic ? h.snippet : null,
    subtitle: h.isArabic ? null : h.snippet,
    query: q,
    onTap: () {
      switch (h.source) {
        case SearchSource.dua:
          Get.toNamed(
            AppRoutes.duaReader,
            arguments: {'id': h.duaId, 'line': h.lineIndex},
          );
        case SearchSource.nahj:
          Get.to(() => NahjItemPage(item: h.nahj!));
        case SearchSource.kafi:
          Get.to(() => KafiChapterPage(chapter: h.kafi!));
        case SearchSource.quran:
          break;
      }
    },
  );
}

class _SearchHint extends StatelessWidget {
  const _SearchHint();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = Get.find<GlobalSearchController>();
    const examples = ['رحمة', 'mercy', 'Kumayl', '2:255', 'patience', 'صبر'];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          Icons.manage_search_rounded,
          size: 56,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          'Search the whole app'.tr,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Find any word in the Quran (Arabic, translation, transliteration), every dua, ziyarat and Sahifa supplication, Nahj al-Balagha and Al-Kafi. Long-press a result to listen.'
              .tr,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in examples)
              ActionChip(
                label: Text(
                  e,
                  style: TextStyle(
                    fontFamily: RegExp('[\u0600-\u06FF]').hasMatch(e)
                        ? AppFonts.arabic
                        : null,
                  ),
                ),
                onPressed: () {
                  c.text.text = e;
                  c.onChanged(e);
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.icon,
    required this.title,
    required this.query,
    required this.onTap,
    this.arabic,
    this.subtitle,
    this.quranFont = false,
    this.subtitleRtl = false,
  });

  final IconData icon;
  final String title;
  final String? arabic;
  final String? subtitle;
  final String query;
  final bool quranFont;
  final bool subtitleRtl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subRtl =
        subtitleRtl ||
        (subtitle != null && RegExp('[\u0600-\u06FF]').hasMatch(subtitle!));
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: InkWell(
        onTap: onTap,
        onLongPress: () => showSpeakSheet(
          title: title,
          arabicForWords: arabic,
          copyText: [arabic, subtitle].whereType<String>().join('\n\n'),
          items: [
            if (arabic != null)
              SpeakItem('Listen to the Arabic'.tr, arabic!, language: 'ar-SA'),
            if (subtitle != null)
              SpeakItem(
                'Listen to the text'.tr,
                subtitle!,
                language: subRtl ? 'ur-PK' : 'en-US',
              ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              if (arabic != null) ...[
                const SizedBox(height: 6),
                Text(
                  arabic!,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: quranFont ? AppFonts.quran : AppFonts.arabic,
                    fontSize: 20,
                    height: 1.9,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                _Highlighted(text: subtitle!, query: query, rtl: subRtl),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows [text] with every occurrence of the query words highlighted.
class _Highlighted extends StatelessWidget {
  const _Highlighted({
    required this.text,
    required this.query,
    required this.rtl,
  });
  final String text;
  final String query;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = TextStyle(
      fontFamily: rtl ? AppFonts.urdu : null,
      height: rtl ? 1.9 : 1.45,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
    );
    final words = query
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 1)
        .map(RegExp.escape)
        .toList();
    final spans = <TextSpan>[];
    if (words.isEmpty) {
      spans.add(TextSpan(text: text));
    } else {
      final re = RegExp(words.join('|'), caseSensitive: false);
      var i = 0;
      for (final m in re.allMatches(text)) {
        if (m.start > i) spans.add(TextSpan(text: text.substring(i, m.start)));
        spans.add(
          TextSpan(
            text: m.group(0),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
              backgroundColor: theme.colorScheme.tertiary.withValues(
                alpha: 0.28,
              ),
            ),
          ),
        );
        i = m.end;
      }
      if (i < text.length) spans.add(TextSpan(text: text.substring(i)));
    }
    return Text.rich(
      TextSpan(style: base, children: spans),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    );
  }
}
