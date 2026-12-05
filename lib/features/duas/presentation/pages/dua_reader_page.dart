import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium.dart';
import '../../data/dua_models.dart';
import '../controllers/dua_reader_controller.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_line_view.dart';
import '../widgets/dua_settings_sheet.dart';

class DuaReaderPage extends GetView<DuaReaderController> {
  const DuaReaderPage({super.key});

  String _plain(DuaText t) => [
    t.name,
    for (final l in t.lines)
      [l.arabic, l.english, l.urdu].whereType<String>().join('\n'),
  ].join('\n\n');

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final lib = Get.find<DuasController>();
    final info = lib.byId(controller.duaId);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          info?.title(s.isUrdu) ?? 'Dua'.tr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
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
          PopupMenuButton<String>(
            onSelected: (v) async {
              final t = controller.text.value;
              if (t == null) return;
              if (v == 'copy') {
                await Clipboard.setData(ClipboardData(text: _plain(t)));
                Get.snackbar(
                  'Copied'.tr,
                  t.name,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } else if (v == 'share') {
                await SharePlus.instance.share(ShareParams(text: _plain(t)));
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'copy', child: Text('Copy all'.tr)),
              PopupMenuItem(value: 'share', child: Text('Share'.tr)),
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
          return const Center(child: CircularProgressIndicator());
        }
        final t = controller.text.value;
        if (t == null) {
          return Center(child: Text(controller.error.value ?? 'Not found'));
        }
        final mode = s.duaTranslation.value;
        final urduMissing = mode != 'en' && !t.hasUrdu;
        return ListView.builder(
          padding: const EdgeInsets.only(top: 4, bottom: 32),
          itemCount: t.lines.length + 2,
          itemBuilder: (_, i) {
            if (i == 0) return _ReaderHero(info: info, urdu: s.isUrdu);
            if (i == 1) {
              return _AboutCard(info: info, urduMissing: urduMissing);
            }
            final line = t.lines[i - 2];
            return DuaLineView(
              line: line,
              arabicSize: s.arabicFontSize.value,
              translationSize: s.translationFontSize.value,
              urduSize: s.urduFontSize.value,
              showTransliteration: s.showTransliteration.value,
              showTranslation: s.showTranslation.value,
              translationMode: urduMissing ? 'en' : mode,
            );
          },
        );
      }),
    );
  }
}

/// Title card at the top of a dua / ziyarat.
class _ReaderHero extends StatelessWidget {
  const _ReaderHero({required this.info, required this.urdu});
  final DuaInfo? info;
  final bool urdu;

  @override
  Widget build(BuildContext context) {
    final i = info;
    if (i == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isZiyarat = i.category == 'ziyarat';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: HeroPanel(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          children: [
            Icon(
              isZiyarat
                  ? Icons.mosque_rounded
                  : Icons.volunteer_activism_rounded,
              color: AppColors.gold,
              size: 26,
            ),
            const SizedBox(height: 10),
            if ((i.nameArabic ?? '').trim().isNotEmpty)
              ArabicText(
                i.nameArabic!.trim(),
                size: 26,
                color: Colors.white,
                align: TextAlign.center,
              ),
            Text(
              i.title(urdu),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
            if (i.meta.masumName != null) ...[
              const SizedBox(height: 6),
              Text(
                i.meta.masumName!,
                style: const TextStyle(color: AppColors.gold, fontSize: 13),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _HeroChip(DuaCategory.byKey(i.category).localTitle(urdu)),
                _HeroChip('lines_count'.trParams({'n': '${i.lines}'})),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
    ),
    child: Text(
      text,
      style: const TextStyle(color: Colors.white, fontSize: 12),
    ),
  );
}

/// Source, attribution and occasion for the open text.
class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.info, required this.urduMissing});
  final DuaInfo? info;
  final bool urduMissing;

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
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: ExpansionTile(
        shape: const Border(),
        leading: const Icon(Icons.menu_book_outlined),
        title: Text(
          i.nameUrdu != null ? '${i.name} • ${i.nameUrdu}' : i.name,
          style: theme.textTheme.titleSmall,
        ),
        subtitle: Text(
          urduMissing
              ? 'Urdu not available for this text yet; showing English'.tr
              : 'Source & details'.tr,
          style: theme.textTheme.bodySmall,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row(Icons.person_outline, 'Related to', m.masumName),
          row(Icons.record_voice_over_outlined, 'Attribution', m.attributedTo),
          row(Icons.event_outlined, 'When to recite', m.occasion),
          row(Icons.library_books_outlined, 'Source book', m.sourceBook),
          row(Icons.link_rounded, 'Reference', m.sourceUrl),
          if (m.note != null) row(Icons.info_outline, 'Note', m.note),
          row(Icons.dataset_outlined, 'Text', i.sourceLabel),
          if (i.hasUrdu)
            row(
              Icons.translate_rounded,
              'Urdu',
              'Taken from duas.pro as published; it reads as a '
                  'machine-assisted translation and has not been reviewed by '
                  'a scholar.',
            ),
          if (m.isEmpty)
            row(
              Icons.help_outline,
              'Status',
              'Attribution and source book not yet verified for this text.',
            ),
        ],
      ),
    );
  }
}
