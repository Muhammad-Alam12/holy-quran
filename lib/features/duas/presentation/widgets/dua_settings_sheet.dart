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
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: SafeArea(
        top: false,
        child: Obx(
          () => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reading settings'.tr, style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(width: 120, child: Text('Arabic size'.tr)),
                  Expanded(
                    child: Slider(
                      value: s.arabicFontSize.value,
                      min: SettingsService.minArabicSize,
                      max: SettingsService.maxArabicSize,
                      onChanged: s.setArabicFontSize,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  SizedBox(width: 120, child: Text('English size'.tr)),
                  Expanded(
                    child: Slider(
                      value: s.translationFontSize.value,
                      min: SettingsService.minTranslationSize,
                      max: SettingsService.maxTranslationSize,
                      onChanged: s.setTranslationFontSize,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  SizedBox(width: 120, child: Text('Urdu size'.tr)),
                  Expanded(
                    child: Slider(
                      value: s.urduFontSize.value,
                      min: SettingsService.minUrduSize,
                      max: SettingsService.maxUrduSize,
                      onChanged: s.setUrduFontSize,
                    ),
                  ),
                ],
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Show transliteration'.tr),
                value: s.showTransliteration.value,
                onChanged: s.setShowTransliteration,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text('Show translation'.tr),
                value: s.showTranslation.value,
                onChanged: s.setShowTranslation,
              ),
              const SizedBox(height: 4),
              Text('Translation'.tr, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  const ButtonSegment(value: 'en', label: Text('English')),
                  const ButtonSegment(value: 'ur', label: Text('اردو')),
                  ButtonSegment(value: 'both', label: Text('Both'.tr)),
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
