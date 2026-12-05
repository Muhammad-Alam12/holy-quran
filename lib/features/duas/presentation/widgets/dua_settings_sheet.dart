import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/widgets/ui_kit.dart';

/// Reading settings for duas and the library: sizes, Arabic,
/// transliteration, English and Urdu translations (each on its own).
class DuaSettingsSheet extends StatelessWidget {
  const DuaSettingsSheet({super.key});

  static Future<void> show() =>
      Get.bottomSheet(const DuaSettingsSheet(), isScrollControlled: true);

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return SheetSurface(
      child: Obx(
        () => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            Text('Reading settings'.tr, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(width: 110, child: Text('Arabic size'.tr)),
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
                SizedBox(width: 110, child: Text('English text size'.tr)),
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
                SizedBox(width: 110, child: Text('Urdu text size'.tr)),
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
              title: Text('Arabic text'.tr),
              value: s.showArabic.value,
              onChanged: s.setShowArabic,
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text('Show transliteration'.tr),
              value: s.showTransliteration.value,
              onChanged: s.setShowTransliteration,
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text('English translation'.tr),
              value: s.showEnglishTr,
              onChanged: (v) =>
                  s.setTranslations(english: v, urdu: s.showUrduTr),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text('Urdu translation'.tr),
              value: s.showUrduTr,
              onChanged: (v) =>
                  s.setTranslations(english: s.showEnglishTr, urdu: v),
            ),
          ],
        ),
      ),
    );
  }
}
