import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/quran_languages.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_fonts.dart';

/// Bottom sheet: font sizes, translation language/visibility, theme.
class ReaderSettingsSheet extends StatelessWidget {
  const ReaderSettingsSheet({super.key});

  static Future<void> show() =>
      Get.bottomSheet(const ReaderSettingsSheet(), isScrollControlled: true);

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: SafeArea(
        top: false,
        child: Obx(
          () => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Reading settings'.tr, style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              Text(
                'بِسْمِ اللّٰهِ',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: AppFonts.quran,
                  fontSize: s.arabicFontSize.value,
                ),
              ),
              _SliderRow(
                label: 'Arabic size'.tr,
                value: s.arabicFontSize.value,
                min: SettingsService.minArabicSize,
                max: SettingsService.maxArabicSize,
                onChanged: s.setArabicFontSize,
              ),
              _SliderRow(
                label: 'Translation size'.tr,
                value: s.translationFontSize.value,
                min: SettingsService.minTranslationSize,
                max: SettingsService.maxTranslationSize,
                onChanged: s.setTranslationFontSize,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Show translation'.tr),
                value: s.showTranslation.value,
                onChanged: s.setShowTranslation,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Show transliteration'.tr),
                value: s.showTransliteration.value,
                onChanged: s.setShowTransliteration,
              ),
              const SizedBox(height: 4),
              Text('Translation'.tr, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final lang in QuranLanguages.all)
                    ChoiceChip(
                      label: Text(lang.label),
                      selected: s.translationLang.value == lang.code,
                      onSelected: (_) => s.setTranslationLang(lang.code),
                    ),
                ],
              ),
              SizedBox(height: 16),
              Text('Theme'.tr, style: theme.textTheme.labelLarge),
              SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_rounded),
                    label: Text('Light'.tr),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_rounded),
                    label: Text('Dark'.tr),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.phone_android_rounded),
                    label: Text('System'.tr),
                  ),
                ],
                selected: {s.themeMode.value},
                onSelectionChanged: (v) => s.setThemeMode(v.first),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 120, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: (max - min).round(),
            label: value.round().toString(),
            onChanged: onChanged,
          ),
        ),
        SizedBox(width: 28, child: Text('${value.round()}')),
      ],
    );
  }
}
