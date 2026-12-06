import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../../core/constants/quran_languages.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/settings_service.dart';
import '../../domain/entities/juz.dart';
import '../controllers/surah_reader_controller.dart';
import '../widgets/ayah_card.dart';
import '../widgets/reader_settings_sheet.dart';
import '../widgets/surah_header.dart';
import '../../../../core/widgets/ui_kit.dart';

class SurahReaderPage extends GetView<SurahReaderController> {
  const SurahReaderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = controller.settings;
    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final surah = controller.surah.value;
          return Text(
            surah == null
                ? 'Holy Quran'.tr
                : '${surah.info.id}. ${surah.info.displayName}',
          );
        }),
        actions: [
          IconButton(
            tooltip: 'Go to ayah'.tr,
            icon: const Icon(Icons.format_list_numbered_rounded),
            onPressed: () => _showGoToAyah(context),
          ),
          IconButton(
            tooltip: 'Reading settings'.tr,
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: ReaderSettingsSheet.show,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Obx(() {
            controller.currentAyah.value; // reactive dependency
            return LinearProgressIndicator(
              value: controller.surahProgress,
              minHeight: 3,
              backgroundColor: Colors.transparent,
              color: AppColors.accent,
            );
          }),
        ),
      ),
      body: Column(
        children: [
          Obx(
            () => controller.paraMode.value && controller.surah.value != null
                ? _ParaBanner(controller: controller)
                : const SizedBox.shrink(),
          ),
          Expanded(child: _body(context, s)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, SettingsService s) {
    return Obx(() {
      if (controller.isLoading.value && controller.surah.value == null) {
        return const LoadingView();
      }
      if (controller.error.value != null) {
        return EmptyState.error(message: controller.error.value!);
      }
      final surah = controller.surah.value!;
      final lang = QuranLanguages.byCode(s.translationLang.value);
      // Read reactive values here so the list rebuilds when they change.
      final arabicSize = s.arabicFontSize.value;
      final trSize = s.translationFontSize.value;
      final showTr = s.showTranslation.value;
      final showTl = s.showTransliteration.value;
      final bookmarks = controller.quran.bookmarkKeys.toSet();
      final highlighted = controller.highlightedAyah.value;

      final w = MediaQuery.sizeOf(context).width;
      final side = w > 820 ? (w - 780) / 2 : 0.0;
      return ScrollablePositionedList.builder(
        itemScrollController: controller.itemScrollController,
        itemPositionsListener: controller.positionsListener,
        padding: EdgeInsets.fromLTRB(side, 0, side, 24),
        itemCount: surah.ayahs.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return SurahHeader(
              info: surah.info,
              bismillah: controller.bismillah.value,
              arabicFontSize: arabicSize,
            );
          }
          if (index == surah.ayahs.length + 1) {
            return _SurahNavigation(controller: controller);
          }
          final ayah = surah.ayahs[index - 1];
          final card = AyahCard(
            ayah: ayah,
            arabicFontSize: arabicSize,
            translationFontSize: trSize,
            showTranslation: showTr,
            showTransliteration: showTl,
            translationIsRtl: lang.isRtl,
            isBookmarked: bookmarks.contains(ayah.key),
            isHighlighted: highlighted == ayah.number,
            onBookmark: () => controller.toggleBookmark(ayah),
            onCopy: () => controller.copyAyah(ayah),
            onShare: () => controller.shareAyah(ayah),
          );
          // Where a para begins inside this surah, say so above the ayah.
          final starts = QuranJuz.startingAt(surah.info.id, ayah.number);
          if (starts == null) return card;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ParaMarker(juz: starts),
              card,
            ],
          );
        },
      );
    });
  }

  Future<void> _showGoToAyah(BuildContext context) async {
    final surah = controller.surah.value;
    if (surah == null) return;
    final textCtrl = TextEditingController();
    final result = await Get.dialog<int>(
      AlertDialog(
        title: Text('Go to ayah'.tr),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: '1 – ${surah.info.totalVerses}',
          ),
          onSubmitted: (v) => Get.back(result: int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text('Cancel'.tr)),
          FilledButton(
            onPressed: () => Get.back(result: int.tryParse(textCtrl.text)),
            child: Text('Go'.tr),
          ),
        ],
      ),
    );
    if (result != null && result >= 1 && result <= surah.ayahs.length) {
      controller.scrollToAyah(result);
    }
  }
}

class _SurahNavigation extends StatelessWidget {
  const _SurahNavigation({required this.controller});

  final SurahReaderController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          if (controller.hasPrevious)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: controller.previousSurah,
                icon: const Icon(Icons.chevron_left_rounded),
                label: Text('Previous surah'.tr),
              ),
            ),
          if (controller.hasPrevious && controller.hasNext)
            const SizedBox(width: 12),
          if (controller.hasNext)
            Expanded(
              child: FilledButton.icon(
                onPressed: controller.nextSurah,
                icon: const Icon(Icons.chevron_right_rounded),
                label: Text('Next surah'.tr),
              ),
            ),
        ],
      ),
    );
  }
}

/// Para mode: the para being read, its start and end, previous / next.
class _ParaBanner extends StatelessWidget {
  const _ParaBanner({required this.controller});
  final SurahReaderController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      controller.currentAyah.value;
      final j = controller.currentJuz;
      return Material(
        key: const Key('para-banner'),
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 4, 4),
          child: Row(
            children: [
              Icon(
                Icons.auto_stories_rounded,
                size: 18,
                color: theme.colorScheme.tertiary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Para @number · @from – @to'.trParams({
                    'number': '${j.number}',
                    'from': j.startKey,
                    'to': j.endKey,
                  }),
                  key: const Key('para-banner-text'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Previous para'.tr,
                visualDensity: VisualDensity.compact,
                onPressed: j.number > 1
                    ? () => controller.openJuz(j.number - 1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                key: const Key('next-para'),
                tooltip: 'Next para'.tr,
                visualDensity: VisualDensity.compact,
                onPressed: j.number < 30
                    ? () => controller.openJuz(j.number + 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// "Para 3 begins" divider above the first ayah of a para.
class _ParaMarker extends StatelessWidget {
  const _ParaMarker({required this.juz});
  final JuzInfo juz;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gold = theme.colorScheme.tertiary;
    return Padding(
      key: Key('para-marker-${juz.number}'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Row(
        children: [
          Expanded(child: Divider(color: gold.withValues(alpha: 0.6))),
          Flexible(
            flex: 3,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: gold.withValues(alpha: 0.7)),
                color: gold.withValues(alpha: 0.12),
              ),
              child: Text(
                'Para @number begins · @title'.trParams({
                  'number': '${juz.number}',
                  'title': juz.name,
                }),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(child: Divider(color: gold.withValues(alpha: 0.6))),
        ],
      ),
    );
  }
}
