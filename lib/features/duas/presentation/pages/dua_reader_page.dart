import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/i18n/l10n.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/widgets/reader_actions.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../data/dua_models.dart';
import '../controllers/dua_reader_controller.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_line_view.dart';
import '../widgets/dua_settings_sheet.dart';

class DuaReaderPage extends GetView<DuaReaderController> {
  const DuaReaderPage({super.key});

  /// Text for copy/share: what is shown on screen plus its source.
  String _plain(DuaText t, DuaInfo? info) {
    final s = Get.find<SettingsService>();
    final m = info?.meta;
    return [
      info?.title ?? t.name,
      for (final l in t.lines)
        [
          if (s.showArabic.value) l.arabic,
          if (s.showTransliteration.value) l.transliteration,
          if (s.showEnglishTr ||
              (s.showUrduTr &&
                  !L10n.isUrdu &&
                  l.isRecited &&
                  (l.urdu?.isEmpty ?? true)))
            l.english,
          if (s.showUrduTr) l.urdu,
        ].whereType<String>().join('\n'),
      [
        '${'Source'.tr}: ${info?.sourceLabel ?? ''}',
        if (m?.sourceBook != null) m!.sourceBookText!,
        if (m?.sourceUrl != null) m!.sourceUrl!,
        if (s.showUrduTr && info?.urduBadge != null) info!.urduBadge!.tr,
        '— ${'Shared from @app'.trParams({'app': L10n.appName})}',
      ].join('\n'),
    ].where((e) => e.trim().isNotEmpty).join('\n\n');
  }

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final lib = Get.find<DuasController>();
    final info = lib.byId(controller.duaId);
    return Scaffold(
      appBar: AppBar(
        title: Text(info?.title ?? 'Dua'.tr),
        actions: [
          Obx(() {
            final fav = lib.isFavourite(controller.duaId);
            return IconButton(
              tooltip: 'Favourite'.tr,
              icon: Icon(
                fav ? Icons.star_rounded : Icons.star_border_rounded,
                color: fav ? AppColors.accent : null,
              ),
              onPressed: () => lib.toggleFavourite(controller.duaId),
            );
          }),
          // v1.6.0: visible Listen (whole text, pure voice per language)
          // and Ask AI buttons.
          ListenAction(
            title: info?.title ?? 'Dua'.tr,
            text: () {
              final t = controller.text.value;
              if (t == null) return null;
              return WholeText.join(
                arabic: t.lines.map((l) => l.arabic),
                urdu: t.lines.map((l) => l.urdu),
                english: t.lines.map((l) => l.english),
              );
            },
          ),
          AskAiAction(
            prompt: () {
              final name = info?.name ?? controller.text.value?.name;
              if (name == null) return null;
              return 'Tell me about "@name": its meaning, when it is recited and its virtues.'
                  .trParams({'name': name});
            },
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              final t = controller.text.value;
              if (t == null) return;
              if (v == 'copy') {
                await Clipboard.setData(ClipboardData(text: _plain(t, info)));
                Get.snackbar(
                  'Copied'.tr,
                  info?.title ?? t.name,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } else if (v == 'share') {
                await SharePlus.instance.share(
                  ShareParams(text: _plain(t, info)),
                );
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'copy', child: Text('Copy all'.tr)),
              PopupMenuItem(
                value: 'share',
                child: Text('Share with source'.tr),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Reading settings'.tr,
            icon: const Icon(Icons.tune_rounded),
            onPressed: DuaSettingsSheet.show,
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const LoadingView();
        }
        final t = controller.text.value;
        if (t == null) {
          return Center(
            child: Text((controller.error.value ?? 'Not found').tr),
          );
        }
        final mode = s.duaTranslation.value;
        final urduMissing = s.showUrduTr && !t.hasUrdu;
        // Urdu UI never falls back to English on its own (see DuaLineView).
        final urduUi = L10n.isUrdu;
        final w = MediaQuery.sizeOf(context).width;
        final side = w > 820 ? (w - 780) / 2 : 0.0;
        final focus = controller.focusLine;
        final list = focus == null
            ? null
            : (focus + 1).clamp(0, t.lines.length);
        if (list != null) {
          return ScrollablePositionedList.builder(
            padding: EdgeInsets.fromLTRB(side, 4, side, 32),
            initialScrollIndex: list,
            itemCount: t.lines.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (info != null) _TitleHero(info: info),
                    _AboutCard(
                      info: info,
                      urduMissing: urduMissing,
                      urduShown: s.showUrduTr && t.hasUrdu,
                    ),
                  ],
                );
              }
              final line = t.lines[i - 1];
              final view = DuaLineView(
                line: line,
                arabicSize: s.arabicFontSize.value,
                translationSize: s.translationFontSize.value,
                showTransliteration: s.showTransliteration.value,
                showTranslation: s.showTranslation.value,
                translationMode: urduMissing && !urduUi ? 'en' : mode,
                showArabic: s.showArabic.value,
                showMissingNote: !urduMissing,
              );
              if (i - 1 != focus) return view;
              // The line the search found.
              return DecoratedBox(
                decoration: BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(color: AppColors.accent, width: 4),
                  ),
                ),
                child: view,
              );
            },
          );
        }
        return ListView.builder(
          padding: EdgeInsets.fromLTRB(side, 4, side, 32),
          itemCount: t.lines.length + 1,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (info != null) _TitleHero(info: info),
                  _AboutCard(
                    info: info,
                    urduMissing: urduMissing,
                    urduShown: s.showUrduTr && t.hasUrdu,
                  ),
                ],
              );
            }
            final line = t.lines[i - 1];
            return DuaLineView(
              line: line,
              arabicSize: s.arabicFontSize.value,
              translationSize: s.translationFontSize.value,
              showTransliteration: s.showTransliteration.value,
              showTranslation: s.showTranslation.value,
              translationMode: urduMissing && !urduUi ? 'en' : mode,
              showArabic: s.showArabic.value,
              showMissingNote: !urduMissing,
            );
          },
        );
      }),
    );
  }
}

/// v1.3.0: the text's name (and its Arabic name when bundled) on the
/// emerald hero panel above the source card.
class _TitleHero extends StatelessWidget {
  const _TitleHero({required this.info});
  final DuaInfo info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final arabic = info.nameArabic;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: HeroPanel(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          children: [
            if (arabic != null && arabic.isNotEmpty)
              Text(
                arabic,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: AppFonts.arabic,
                  fontSize: 28,
                  height: 1.6,
                  color: AppColors.goldLight,
                ),
              ),
            Text(
              info.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            OrnamentRule(
              width: 140,
              color: AppColors.goldLight.withValues(alpha: 0.85),
              padding: const EdgeInsets.only(top: 10),
            ),
          ],
        ),
      ),
    );
  }
}

/// Source, attribution and occasion for the open text.
class _AboutCard extends StatelessWidget {
  const _AboutCard({
    required this.info,
    required this.urduMissing,
    this.urduShown = false,
  });
  final DuaInfo? info;
  final bool urduMissing;
  final bool urduShown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final i = info;
    if (i == null) return const SizedBox.shrink();
    final m = i.meta;
    Widget row(IconData icon, String label, String? value) => value == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 16, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$label: ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: value),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
    return PremiumCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        shape: const Border(),
        leading: const IconBadge(
          Icons.menu_book_outlined,
          size: 36,
          iconSize: 19,
        ),
        title: Text(i.title, style: theme.textTheme.titleSmall),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              !urduMissing
                  ? 'Source & details'.tr
                  : L10n.isUrdu
                  ? 'Urdu translation of this text is not available yet. English can be turned on in Reading settings.'
                        .tr
                  : 'Urdu not available for this text yet; showing English'.tr,
              style: theme.textTheme.bodySmall,
            ),
            if (urduShown && i.urduBadge != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: InfoBadge(
                  i.urduBadge!.tr,
                  icon: Icons.translate_rounded,
                ),
              ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row(Icons.person_outline, 'Related to'.tr, m.masumName),
          row(
            Icons.record_voice_over_outlined,
            'Attribution'.tr,
            m.attributedToText,
          ),
          row(Icons.event_outlined, 'When to recite'.tr, m.occasionText),
          row(Icons.library_books_outlined, 'Source book'.tr, m.sourceBookText),
          row(Icons.link_rounded, 'Reference'.tr, m.sourceUrl),
          if (m.note != null) row(Icons.info_outline, 'Note'.tr, m.noteText),
          row(Icons.dataset_outlined, 'Text'.tr, i.sourceLabel),
          if (i.urduNote != null)
            row(Icons.translate_rounded, 'Urdu'.tr, i.urduNote),
          if (m.isEmpty)
            row(
              Icons.help_outline,
              'Status'.tr,
              'Attribution and source book not yet verified for this text.'.tr,
            ),
        ],
      ),
    );
  }
}
