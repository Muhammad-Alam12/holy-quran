import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../services/tts_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// One thing the learner can listen to (Arabic, translation…).
class SpeakItem {
  const SpeakItem(this.label, this.text, {this.icon, this.language});
  final String label;
  final String text;
  final IconData? icon;
  final String? language;
}

/// Speaks [text] and shows a message if the device has no voice for it.
Future<void> speakText(String text, {String? language, double? rate}) async {
  final err = await TtsService.to.speak(text, language: language, rate: rate);
  if (err != null) {
    Get.snackbar(
      'Listen'.tr,
      err,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 6),
      margin: const EdgeInsets.all(12),
    );
  }
}

/// Text-selection toolbar with "Speak" added: long-press a word (or select
/// a phrase) and tap Speak to hear it. Use as `contextMenuBuilder`.
Widget speakSelectionMenu(
  BuildContext context,
  EditableTextState editableTextState,
) => _speakSelectionMenu(context, editableTextState, null);

/// v1.6.0: the selection menu for a field in a known language (Arabic text
/// → 'ar-SA', Urdu translation → 'ur-PK', English → 'en-US'), so the pure
/// voice of that field is used instead of guessing from the script.
EditableTextContextMenuBuilder speakSelectionMenuFor(String language) =>
    (context, state) => _speakSelectionMenu(context, state, language);

Widget _speakSelectionMenu(
  BuildContext context,
  EditableTextState editableTextState,
  String? language,
) {
  final value = editableTextState.textEditingValue;
  final selected = value.selection.isValid
      ? value.selection.textInside(value.text).trim()
      : '';
  final items = [
    if (selected.isNotEmpty) ...[
      ContextMenuButtonItem(
        label: 'Speak'.tr,
        onPressed: () {
          ContextMenuController.removeAny();
          speakText(selected, language: language);
        },
      ),
      ContextMenuButtonItem(
        label: 'Slow'.tr,
        onPressed: () {
          ContextMenuController.removeAny();
          speakText(selected, language: language, rate: 0.45);
        },
      ),
    ],
    ...editableTextState.contextMenuButtonItems,
  ];
  return AdaptiveTextSelectionToolbar.buttonItems(
    anchors: editableTextState.contextMenuAnchors,
    buttonItems: items,
  );
}

/// Bottom sheet opened by long-press: listen to the Arabic (normal or slow),
/// word by word, or the translation. Helps new learners.
Future<void> showSpeakSheet({
  required String title,
  required List<SpeakItem> items,
  String? arabicForWords,
  String? copyText,
}) {
  return Get.bottomSheet(
    _SpeakSheet(
      title: title,
      items: items.where((e) => e.text.trim().isNotEmpty).toList(),
      arabicForWords: arabicForWords,
      copyText: copyText,
    ),
    isScrollControlled: true,
  ).whenComplete(() => TtsService.to.stop());
}

class _SpeakSheet extends StatelessWidget {
  const _SpeakSheet({
    required this.title,
    required this.items,
    this.arabicForWords,
    this.copyText,
  });

  final String title;
  final List<SpeakItem> items;
  final String? arabicForWords;
  final String? copyText;

  static List<String> words(String arabic) => arabic
      .split(RegExp(r'\s+'))
      // Drop stand-alone waqf / ayah marks so each chip is a real word.
      .where(
        (w) => w
            .replaceAll(RegExp('[\u06D6-\u06ED\u0660-\u0669]'), '')
            .trim()
            .isNotEmpty,
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tts = TtsService.to;
    final w = arabicForWords == null
        ? const <String>[]
        : words(arabicForWords!);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // v1.5.0: gradient "now playing" header.
              Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                decoration: BoxDecoration(
                  gradient: theme.brightness == Brightness.dark
                      ? AppColors.headerGradientDark
                      : AppColors.headerGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppShadows.raised(context),
                ),
                child: Row(
                  children: [
                    Obx(
                      () => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                            alpha: tts.speaking.value ? 0.26 : 0.14,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Icon(
                          tts.speaking.value
                              ? Icons.graphic_eq_rounded
                              : Icons.record_voice_over_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Listen & learn'.tr,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.goldLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // v1.7.0: pause / resume and stop while reading.
                    Obx(() {
                      if (!tts.speaking.value && !tts.paused.value) {
                        return const SizedBox.shrink();
                      }
                      final style = IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.secondary,
                      );
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          tts.paused.value
                              ? IconButton.filled(
                                  key: const Key('tts-resume'),
                                  tooltip: 'Resume'.tr,
                                  style: style,
                                  onPressed: () async {
                                    final err = await tts.resume();
                                    if (err != null) {
                                      Get.snackbar(
                                        'Listen'.tr,
                                        err,
                                        snackPosition: SnackPosition.BOTTOM,
                                        margin: const EdgeInsets.all(12),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.play_arrow_rounded),
                                )
                              : IconButton.filled(
                                  key: const Key('tts-pause'),
                                  tooltip: 'Pause'.tr,
                                  style: style,
                                  onPressed: tts.pause,
                                  icon: const Icon(Icons.pause_rounded),
                                ),
                          const SizedBox(width: 4),
                          IconButton.filled(
                            key: const Key('tts-stop'),
                            tooltip: 'Stop'.tr,
                            style: style,
                            onPressed: tts.stop,
                            icon: const Icon(Icons.stop_rounded),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              SizedBox(height: 16),
              Text('Speed'.tr, style: theme.textTheme.labelLarge),
              SizedBox(height: 8),
              Obx(
                () => SegmentedButton<double>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: 1.0, label: Text('Normal'.tr)),
                    ButtonSegment(value: 0.7, label: Text('Slow'.tr)),
                    ButtonSegment(value: 0.45, label: Text('Very slow'.tr)),
                  ],
                  selected: {tts.speed.value},
                  onSelectionChanged: (v) => tts.speed.value = v.first,
                ),
              ),
              const SizedBox(height: 16),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Obx(() {
                    final active =
                        (tts.speaking.value || tts.paused.value) &&
                        tts.current.value ==
                            item.text.replaceAll(RegExp(r'\s+'), ' ').trim();
                    return FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        alignment: AlignmentDirectional.centerStart,
                        minimumSize: const Size.fromHeight(56),
                        backgroundColor: active
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(alpha: 0.08),
                        foregroundColor: active
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () => active
                          ? tts.stop()
                          : speakText(item.text, language: item.language),
                      icon: Icon(
                        active
                            ? Icons.stop_circle_rounded
                            : (item.icon ?? Icons.volume_up_rounded),
                      ),
                      label: Text(active ? 'Stop'.tr : item.label),
                    );
                  }),
                ),
              if (w.length > 1) ...[
                const SizedBox(height: 6),
                Text(
                  'Word by word — tap a word to hear it'.tr,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final word in w)
                        ActionChip(
                          onPressed: () =>
                              speakText(word, language: 'ar-SA', rate: 0.6),
                          label: Text(
                            word,
                            style: const TextStyle(
                              fontFamily: AppFonts.quran,
                              fontSize: 20,
                              height: 1.6,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (copyText != null) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: copyText!));
                    Get.back();
                    Get.snackbar(
                      'Copied'.tr,
                      'Text copied to clipboard'.tr,
                      snackPosition: SnackPosition.BOTTOM,
                      margin: const EdgeInsets.all(12),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: Text('Copy text'.tr),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Uses the voices installed on your phone. If nothing plays, install the Arabic/Urdu voice in your phone\'s Text-to-speech settings.'
                    .tr,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
