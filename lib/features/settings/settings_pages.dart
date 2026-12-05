import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/quran_languages.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/widgets/premium.dart';
import '../home/presentation/widgets/date_header.dart';
import '../prayer/location_service.dart';
import '../prayer/prayer_pages.dart';
import '../quran/presentation/controllers/quran_controller.dart';
import 'legal_texts.dart';

const String kAppVersion = '1.1.0 (2)';
const String kContactEmail = 'muhammadalamrush044@gmail.com';

/// Settings hub. Every control here changes something real.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final quran = Get.isRegistered<QuranController>()
        ? Get.find<QuranController>()
        : null;
    final loc = Get.find<LocationService>();
    return Scaffold(
      appBar: AppBar(title: Text('Settings'.tr)),
      body: Obx(() {
        final urdu = s.isUrdu;
        final lang = QuranLanguages.byCode(s.translationLang.value);
        final pos = quran?.lastRead.value;
        final surah = pos == null ? null : quran!.surahById(pos.surahId);
        return ListView(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 4, kPagePadding, 32),
          children: [
            SettingsGroup(
              title: 'General',
              children: [
                SettingsTile(
                  icon: Icons.translate_rounded,
                  title: 'Language',
                  subtitle: urdu ? 'اردو' : 'English',
                  onTap: () => _choose<String>(
                    context,
                    'Language',
                    {'en': 'English', 'ur': 'اردو (Urdu)'},
                    s.appLanguage.value,
                    s.setAppLanguage,
                  ),
                ),
                SettingsTile(
                  icon: Icons.brightness_6_rounded,
                  title: 'Theme',
                  subtitle: _themeLabel(s.themeMode.value).tr,
                  onTap: () => _choose<ThemeMode>(
                    context,
                    'Theme',
                    {
                      ThemeMode.system: 'System'.tr,
                      ThemeMode.light: 'Light'.tr,
                      ThemeMode.dark: 'Dark'.tr,
                    },
                    s.themeMode.value,
                    s.setThemeMode,
                  ),
                ),
                SettingsTile(
                  icon: Icons.font_download_rounded,
                  title: 'Font settings',
                  subtitle:
                      '${_fontLabel(AppFonts.quranFonts, s.quranFont.value)} • '
                      '${_fontLabel(AppFonts.urduFonts, s.urduFont.value)} • '
                      '${_fontLabel(AppFonts.englishFonts, s.englishFont.value)}',
                  onTap: () => Get.toNamed(AppRoutes.fontSettings),
                ),
                SettingsTile(
                  icon: Icons.nightlight_round,
                  title: 'Hijri date adjustment',
                  subtitle:
                      '${s.hijriAdjustment.value > 0 ? '+' : ''}${s.hijriAdjustment.value} • '
                      '${HijriUtils.formatLocal(HijriUtils.fromGregorian(DateTime.now(), adjustment: s.hijriAdjustment.value), urdu: urdu)}',
                  onTap: () => showHijriAdjustSheet(context),
                ),
              ],
            ),
            SettingsGroup(
              title: 'Quran',
              children: [
                SettingsTile(
                  icon: Icons.g_translate_rounded,
                  title: 'Translation',
                  subtitle: lang.label,
                  onTap: () => _choose<String>(
                    context,
                    'Translation',
                    {for (final l in QuranLanguages.all) l.code: l.label},
                    s.translationLang.value,
                    s.setTranslationLang,
                  ),
                ),
                _SwitchTile(
                  icon: Icons.subtitles_rounded,
                  title: 'Show translation',
                  value: s.showTranslation.value,
                  onChanged: s.setShowTranslation,
                ),
                _SwitchTile(
                  icon: Icons.abc_rounded,
                  title: 'Show transliteration',
                  value: s.showTransliteration.value,
                  onChanged: s.setShowTransliteration,
                ),
                SettingsTile(
                  icon: Icons.format_size_rounded,
                  title: 'Arabic font size',
                  subtitle: s.arabicFontSize.value.round().toString(),
                  onTap: () => Get.toNamed(AppRoutes.fontSettings),
                ),
                SettingsTile(
                  icon: Icons.bookmark_added_rounded,
                  title: 'Last reading position',
                  subtitle: surah == null
                      ? 'Not started yet'.tr
                      : '${surah.transliteration} • ${'Ayah'.tr} ${pos!.ayahId}',
                  onTap: pos == null
                      ? null
                      : () => Get.toNamed(
                          AppRoutes.surahReader,
                          arguments: {
                            'surahId': pos.surahId,
                            'ayahId': pos.ayahId,
                          },
                        ),
                  trailing: pos == null
                      ? null
                      : IconButton(
                          tooltip: 'Clear'.tr,
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: quran!.clearLastRead,
                        ),
                ),
              ],
            ),
            SettingsGroup(
              title: 'Prayer',
              children: [
                SettingsTile(
                  icon: Icons.location_on_rounded,
                  title: 'Location',
                  subtitle: loc.hasLocation ? loc.label.value : 'Not set'.tr,
                  onTap: showLocationDialog,
                ),
                SettingsTile(
                  icon: Icons.calculate_rounded,
                  title: 'Calculation method',
                  subtitle: PrayerMethod.byKey(s.prayerMethod.value).label,
                  onTap: () => Get.toNamed(AppRoutes.prayerSettings),
                ),
                SettingsTile(
                  icon: Icons.more_time_rounded,
                  title: 'Time adjustments',
                  subtitle: _offsetsLabel(s),
                  onTap: () => Get.toNamed(AppRoutes.prayerSettings),
                ),
              ],
            ),
            SettingsGroup(
              title: 'About & Support',
              children: [
                SettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: 'About application',
                  onTap: () => Get.toNamed(AppRoutes.legal, arguments: 'about'),
                ),
                SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () =>
                      Get.toNamed(AppRoutes.legal, arguments: 'privacy'),
                ),
                SettingsTile(
                  icon: Icons.gavel_rounded,
                  title: 'Terms and Conditions',
                  onTap: () => Get.toNamed(AppRoutes.legal, arguments: 'terms'),
                ),
                SettingsTile(
                  icon: Icons.report_gmailerrorred_rounded,
                  title: 'Disclaimer',
                  onTap: () =>
                      Get.toNamed(AppRoutes.legal, arguments: 'disclaimer'),
                ),
                SettingsTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Contact Us',
                  subtitle: kContactEmail,
                  trailing: const Icon(Icons.copy_rounded, size: 18),
                  onTap: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: kContactEmail),
                    );
                    Get.snackbar(
                      'Contact Us'.tr,
                      'Email address copied'.tr,
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  },
                ),
                SettingsTile(
                  icon: Icons.share_rounded,
                  title: 'Share application',
                  onTap: () => SharePlus.instance.share(
                    ShareParams(text: 'share_app_text'.tr),
                  ),
                ),
                SettingsTile(
                  icon: Icons.verified_outlined,
                  title: 'App version',
                  subtitle: kAppVersion,
                ),
              ],
            ),
          ],
        );
      }),
    );
  }

  static String _themeLabel(ThemeMode m) => switch (m) {
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
    _ => 'System',
  };

  static String _fontLabel(List<FontOption> opts, String family) => opts
      .firstWhere((o) => o.family == family, orElse: () => opts.first)
      .label;

  static String _offsetsLabel(SettingsService s) {
    final changed = s.prayerOffsets.entries.where((e) => e.value != 0).toList();
    if (changed.isEmpty) return 'None'.tr;
    return changed
        .map((e) => '${e.key.tr} ${e.value > 0 ? '+' : ''}${e.value}')
        .join(', ');
  }

  static Future<void> _choose<T>(
    BuildContext context,
    String title,
    Map<T, String> options,
    T current,
    Future<void> Function(T) onPick,
  ) {
    return Get.bottomSheet(
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(
                  title.tr,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final e in options.entries)
                ListTile(
                  title: Text(e.value),
                  trailing: e.key == current
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () async {
                    Get.back();
                    await onPick(e.key);
                  },
                ),
            ],
          ),
        ),
      ),
      backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
      isScrollControlled: true,
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SettingsTile(
    icon: icon,
    title: title,
    onTap: () => onChanged(!value),
    trailing: Switch.adaptive(value: value, onChanged: onChanged),
  );
}

/// Independent Quran-Arabic, Urdu and English fonts and sizes, with a live
/// preview. Changes apply across the app immediately and are saved.
class FontSettingsPage extends StatelessWidget {
  const FontSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Font settings'.tr),
        actions: [
          TextButton(
            onPressed: () async {
              await s.resetFonts();
              Get.snackbar(
                'Font settings'.tr,
                'Fonts reset to default'.tr,
                snackPosition: SnackPosition.BOTTOM,
              );
            },
            child: Text('Reset'.tr),
          ),
        ],
      ),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 4, kPagePadding, 32),
          children: [
            const SectionHeader('Live preview'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: s.quranFont.value,
                        fontSize: s.arabicFontSize.value,
                        height: 2,
                      ),
                    ),
                    const Divider(height: 24),
                    Text(
                      'شروع اللہ کے نام سے جو بڑا مہربان نہایت رحم والا ہے۔',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: s.urduFont.value,
                        fontSize: s.urduFontSize.value,
                        height: AppFonts.urduHeight,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'In the name of Allah, the Most Gracious, the Most Merciful.',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFamily: s.englishFont.value,
                        fontSize: s.translationFontSize.value,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _FontGroup(
              title: 'Arabic Quran font',
              sample: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
              rtl: true,
              options: AppFonts.quranFonts,
              selected: s.quranFont.value,
              onSelect: s.setQuranFont,
              size: s.arabicFontSize.value,
              min: SettingsService.minArabicSize,
              max: SettingsService.maxArabicSize,
              onSize: s.setArabicFontSize,
            ),
            _FontGroup(
              title: 'Urdu font',
              sample: 'اللہ سب سے بڑا ہے',
              rtl: true,
              options: AppFonts.urduFonts,
              selected: s.urduFont.value,
              onSelect: s.setUrduFont,
              size: s.urduFontSize.value,
              min: SettingsService.minUrduSize,
              max: SettingsService.maxUrduSize,
              onSize: s.setUrduFontSize,
            ),
            _FontGroup(
              title: 'English font',
              sample: 'Peace be upon you',
              rtl: false,
              options: AppFonts.englishFonts,
              selected: s.englishFont.value,
              onSelect: s.setEnglishFont,
              size: s.translationFontSize.value,
              min: SettingsService.minTranslationSize,
              max: SettingsService.maxTranslationSize,
              onSize: s.setTranslationFontSize,
            ),
            Text('fonts_license_note'.tr, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _FontGroup extends StatelessWidget {
  const _FontGroup({
    required this.title,
    required this.sample,
    required this.rtl,
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.size,
    required this.min,
    required this.max,
    required this.onSize,
  });
  final String title;
  final String sample;
  final bool rtl;
  final List<FontOption> options;
  final String selected;
  final Future<void> Function(String) onSelect;
  final double size;
  final double min;
  final double max;
  final Future<void> Function(double) onSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title),
          Card(
            child: RadioGroup<String>(
              groupValue: selected,
              onChanged: (v) {
                if (v != null) onSelect(v);
              },
              child: Column(
                children: [
                  for (final o in options)
                    RadioListTile<String>(
                      value: o.family,
                      activeColor: theme.colorScheme.primary,
                      title: Text(o.label),
                      subtitle: Text(
                        sample,
                        textDirection: rtl
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: o.family,
                          fontSize: 18,
                          height: rtl ? 1.9 : 1.3,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    child: Row(
                      children: [
                        Text('Size'.tr),
                        Expanded(
                          child: Slider(
                            value: size.clamp(min, max),
                            min: min,
                            max: max,
                            divisions: (max - min).round(),
                            label: size.round().toString(),
                            onChanged: onSize,
                          ),
                        ),
                        SizedBox(
                          width: 28,
                          child: Text(
                            size.round().toString(),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calculation method and per-prayer minute adjustments.
class PrayerSettingsPage extends StatelessWidget {
  const PrayerSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final loc = Get.find<LocationService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Prayer settings'.tr)),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 4, kPagePadding, 32),
          children: [
            SettingsGroup(
              title: 'Location',
              children: [
                SettingsTile(
                  icon: Icons.location_on_rounded,
                  title: 'Location',
                  subtitle: loc.hasLocation ? loc.label.value : 'Not set'.tr,
                  onTap: showLocationDialog,
                ),
              ],
            ),
            const SectionHeader('Calculation method'),
            Card(
              child: RadioGroup<String>(
                groupValue: s.prayerMethod.value,
                onChanged: (v) {
                  if (v != null) s.setPrayerMethod(v);
                },
                child: Column(
                  children: [
                    for (final m in PrayerMethod.all)
                      RadioListTile<String>(
                        value: m.key,
                        title: Text(m.label),
                        subtitle: Text(
                          'Fajr ${m.fajr}° • Maghrib ${m.maghrib}° • Isha ${m.isha}°',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeader(
              'Time adjustments',
              subtitle: 'Minutes added to the calculated time',
            ),
            Card(
              child: Column(
                children: [
                  for (final p in SettingsService.prayerNames)
                    ListTile(
                      title: Text(p.tr),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => s.setPrayerOffset(
                              p,
                              (s.prayerOffsets[p] ?? 0) - 1,
                            ),
                          ),
                          SizedBox(
                            width: 40,
                            child: Text(
                              '${(s.prayerOffsets[p] ?? 0) > 0 ? '+' : ''}${s.prayerOffsets[p] ?? 0}',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => s.setPrayerOffset(
                              p,
                              (s.prayerOffsets[p] ?? 0) + 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('prayer_note'.tr, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// About, Privacy Policy, Terms and Disclaimer.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final kind = (Get.arguments as String?) ?? 'about';
    final doc = LegalTexts.of(kind, urdu: Get.find<SettingsService>().isUrdu);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 4, kPagePadding, 32),
        children: [
          HeroPanel(
            child: Row(
              children: [
                const Icon(
                  Icons.mosque_rounded,
                  color: AppColors.gold,
                  size: 34,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shia Islamic Companion'.tr,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${'Version'.tr} $kAppVersion',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final sec in doc.sections) ...[
            if (sec.$1.isNotEmpty) SectionHeader(sec.$1),
            Text(
              sec.$2,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}
