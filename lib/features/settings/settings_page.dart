import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/settings_service.dart';
import '../../core/widgets/ui_kit.dart';
import '../duas/presentation/widgets/dua_settings_sheet.dart';
import '../prayer/prayer_pages.dart';

/// App-wide settings: language, theme, Hijri date, prayer and reading.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Settings'.tr)),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            SectionTitle('Language'.tr, icon: Icons.translate_rounded),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'en', label: Text('English'.tr)),
                    ButtonSegment(value: 'ur', label: Text('اردو')),
                  ],
                  selected: {s.language.value},
                  onSelectionChanged: (v) => s.setLanguage(v.first),
                ),
              ),
            ),
            SectionTitle('Appearance'.tr, icon: Icons.palette_outlined),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'.tr),
                      icon: const Icon(Icons.brightness_auto_rounded),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'.tr),
                      icon: const Icon(Icons.light_mode_rounded),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'.tr),
                      icon: const Icon(Icons.dark_mode_rounded),
                    ),
                  ],
                  selected: {s.themeMode.value},
                  onSelectionChanged: (v) => s.setThemeMode(v.first),
                ),
              ),
            ),
            SectionTitle(
              'Hijri date adjustment (moon sighting)'.tr,
              icon: Icons.nightlight_round,
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shift the calculated Hijri date to match the moon sighting in your region.'
                          .tr,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: -2, label: Text('-2')),
                          ButtonSegment(value: -1, label: Text('-1')),
                          ButtonSegment(value: 0, label: Text('0')),
                          ButtonSegment(value: 1, label: Text('+1')),
                          ButtonSegment(value: 2, label: Text('+2')),
                        ],
                        selected: {s.hijriAdjustment.value},
                        onSelectionChanged: (v) =>
                            s.setHijriAdjustment(v.first),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle('More settings'.tr, icon: Icons.tune_rounded),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.access_time_rounded),
                    title: Text('Prayer & azan settings'.tr),
                    subtitle: Text(
                      'Location, method, adjustments, alerts, reminders'.tr,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Get.to(() => const PrayerSettingsPage()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.text_fields_rounded),
                    title: Text('Reading settings'.tr),
                    subtitle: Text(
                      'Font size, transliteration, English and Urdu translation'
                          .tr,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: DuaSettingsSheet.show,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Shia Islamic Companion works offline. Religious texts are shown exactly as in their cited sources; machine translations are labelled.'
                  .tr,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
