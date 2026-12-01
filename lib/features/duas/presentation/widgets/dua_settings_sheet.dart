import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';

/// Reading settings for duas: sizes, transliteration, translation language.
class DuaSettingsSheet extends StatelessWidget {
  const DuaSettingsSheet({super.key});

  static Future<void> show() =>
      Get.bottomSheet(const DuaSettingsSheet(), isScrollControlled: true);

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: SafeArea(
        top: false,
        child: Obx(
          () => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reading settings', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(children: [
                const SizedBox(width: 120, child: Text('Arabic size')),
                Expanded(
                  child: Slider(
                    value: s.arabicFontSize.value,
                    min: SettingsService.minArabicSize,
                    max: SettingsService.maxArabicSize,
                    onChanged: s.setArabicFontSize,
                  ),
                ),
              ]),
              Row(children: [
                const SizedBox(width: 120, child: Text('Translation size')),
                Expanded(
                  child: Slider(
                    value: s.translationFontSize.value,
                    min: SettingsService.minTranslationSize,
                    max: SettingsService.maxTranslationSize,
                    onChanged: s.setTranslationFontSize,
                  ),
                ),
              ]),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show transliteration'),
                value: s.showTransliteration.value,
                onChanged: s.setShowTransliteration,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show translation'),
                value: s.showTranslation.value,
                onChanged: s.setShowTranslation,
              ),
              const SizedBox(height: 4),
              Text('Translation', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'ur', label: Text('اردو')),
                  ButtonSegment(value: 'both', label: Text('Both')),
                ],
                selected: {s.duaTranslation.value},
                onSelectionChanged: (v) => s.setDuaTranslation(v.first),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
