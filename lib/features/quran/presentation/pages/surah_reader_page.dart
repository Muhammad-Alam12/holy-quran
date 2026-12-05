import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../../core/constants/quran_languages.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/surah_reader_controller.dart';
import '../widgets/ayah_card.dart';
import '../widgets/reader_settings_sheet.dart';
import '../widgets/surah_header.dart';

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
                ? 'Holy Quran'
                : '${surah.info.id}. ${surah.info.transliteration}',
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
      body: Obx(() {
        if (controller.isLoading.value && controller.surah.value == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.error.value != null) {
          return Center(child: Text(controller.error.value!));
        }
        final surah = controller.surah.value!;
        final lang = QuranLanguages.byCode(s.translationLang.value);
        // Read reactive values here so the list rebuilds when they change.
        final arabicSize = s.arabicFontSize.value;
        final trSize = lang.isRtl
            ? s.urduFontSize.value
            : s.translationFontSize.value;
        final showTr = s.showTranslation.value;
        final showTl = s.showTransliteration.value;
        final bookmarks = controller.quran.bookmarkKeys.toSet();
        final highlighted = controller.highlightedAyah.value;

        return ScrollablePositionedList.builder(
          itemScrollController: controller.itemScrollController,
          itemPositionsListener: controller.positionsListener,
          padding: const EdgeInsets.only(bottom: 24),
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
            return AyahCard(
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
          },
        );
      }),
    );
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
