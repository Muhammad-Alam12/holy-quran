import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/quran_languages.dart';
import '../../core/i18n/l10n.dart';
import '../../core/services/ads_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/ui_kit.dart';
import '../legal/legal_pages.dart';
import '../prayer/prayer_pages.dart';
import 'typography_page.dart';

/// App-wide settings in one place, grouped: language, appearance,
/// typography, Quran & dua reading, notifications, prayer times, location,
/// and about & legal. Each setting appears once; everything is saved with
/// SettingsService / the prayer services as before.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Settings'.tr)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          _sidePadding(context),
          0,
          _sidePadding(context),
          32,
        ),
        children: [
          const _LanguageSection(),
          const _AppearanceSection(),
          const _TypographySection(),
          const _ReadingSection(),
          SettingsGroupHeader('Notifications'.tr, Icons.notifications_rounded),
          const AzanAlertSettings(),
          const CustomAlarmsLink(),
          const ReminderSettings(),
          const NotificationPermissionSettings(),
          SettingsGroupHeader('Prayer times'.tr, Icons.access_time_rounded),
          const PrayerMethodSettings(),
          const PrayerAdjustmentSettings(),
          const _HijriSection(),
          const PrayerLocationSettings(),
          const _IntroSection(),
          const AboutLinks(),
          const SizedBox(height: 16),
          Text(
            '@app works offline. Religious texts are shown exactly as in their cited sources; machine translations are labelled.'
                .trParams({'app': L10n.appName}),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Keeps the settings column at a readable width on tablets.
double _sidePadding(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  return w > 720 ? (w - 680) / 2 : 16;
}

/// Heading of a group of several setting cards (Notifications, Prayer
/// times, Location).
class SettingsGroupHeader extends StatelessWidget {
  const SettingsGroupHeader(this.text, this.icon, {super.key});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 30, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.tertiary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 1,
            color: theme.colorScheme.tertiary.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    return SectionCard(
      title: 'Language'.tr,
      icon: Icons.translate_rounded,
      padding: const EdgeInsets.all(12),
      children: [
        Obx(
          () => LanguageSelector(
            selected: s.language.value,
            onChanged: s.setLanguage,
          ),
        ),
      ],
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    return SectionCard(
      title: 'Appearance'.tr,
      icon: Icons.palette_outlined,
      padding: const EdgeInsets.all(12),
      children: [
        LayoutBuilder(
          builder: (context, box) {
            // On narrow phones the icons are dropped so each label keeps
            // to one line.
            final icons = box.maxWidth >= 330;
            Widget label(String t) => Text(t, maxLines: 1, softWrap: false);
            return Obx(
              () => SegmentedButton<ThemeMode>(
                key: const Key('theme-mode'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: label('Light'.tr),
                    icon: icons ? const Icon(Icons.light_mode_rounded) : null,
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: label('Dark'.tr),
                    icon: icons ? const Icon(Icons.dark_mode_rounded) : null,
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: label('System'.tr),
                    icon: icons
                        ? const Icon(Icons.brightness_auto_rounded)
                        : null,
                  ),
                ],
                selected: {s.themeMode.value},
                onSelectionChanged: (v) => s.setThemeMode(v.first),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TypographySection extends StatelessWidget {
  const _TypographySection();

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    return SectionCard(
      title: 'Typography'.tr,
      icon: Icons.font_download_outlined,
      children: [
        Obx(() {
          final urdu = AppFontChoices.urduBy(s.urduFont.value).displayLabel;
          final english = AppFontChoices.englishBy(s.englishFont.value)
              .displayLabel;
          final quran = AppFontChoices.quranBy(s.quranFont.value).displayLabel;
          return ListTile(
            key: const Key('open-typography'),
            leading: const Icon(Icons.text_fields_rounded),
            title: Text('Fonts & text size'.tr),
            subtitle: Text(
              'Urdu: @urdu · English: @english · Quran: @quran'.trParams({
                'urdu': urdu,
                'english': english,
                'quran': quran,
              }),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Get.to(() => const TypographyPage()),
          );
        }),
      ],
    );
  }
}

class _ReadingSection extends StatelessWidget {
  const _ReadingSection();

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Quran & dua reading'.tr,
      icon: Icons.menu_book_outlined,
      children: [
        Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  'Quran translation'.tr,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final lang in QuranLanguages.all)
                      ChoiceChip(
                        label: Text('language.${lang.code}'.tr),
                        selected: s.translationLang.value == lang.code,
                        onSelected: (_) => s.setTranslationLang(lang.code),
                      ),
                  ],
                ),
              ),
              SwitchListTile.adaptive(
                title: Text('Show translation'.tr),
                value: s.showTranslation.value,
                onChanged: s.setShowTranslation,
              ),
              SwitchListTile.adaptive(
                title: Text('Show transliteration'.tr),
                value: s.showTransliteration.value,
                onChanged: s.setShowTransliteration,
              ),
              const Divider(indent: 16, endIndent: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  'Duas, ziyarat and library'.tr,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              SwitchListTile.adaptive(
                title: Text('Arabic text'.tr),
                value: s.showArabic.value,
                onChanged: s.setShowArabic,
              ),
              SwitchListTile.adaptive(
                title: Text('English translation'.tr),
                value: s.showEnglishTr,
                onChanged: (v) =>
                    s.setTranslations(english: v, urdu: s.showUrduTr),
              ),
              SwitchListTile.adaptive(
                title: Text('Urdu translation'.tr),
                value: s.showUrduTr,
                onChanged: (v) =>
                    s.setTranslations(english: s.showEnglishTr, urdu: v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HijriSection extends StatelessWidget {
  const _HijriSection();

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Hijri date adjustment (moon sighting)'.tr,
      icon: Icons.nightlight_round,
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'Shift the calculated Hijri date to match the moon sighting in your region.'
              .tr,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Center(
          child: Obx(
            () => SegmentedButton<int>(
              // Five narrow segments: no tick, so the numbers fit on a
              // 320 dp phone.
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: -2, label: Text('-2')),
                ButtonSegment(value: -1, label: Text('-1')),
                ButtonSegment(value: 0, label: Text('0')),
                ButtonSegment(value: 1, label: Text('+1')),
                ButtonSegment(value: 2, label: Text('+2')),
              ],
              selected: {s.hijriAdjustment.value},
              onSelectionChanged: (v) => s.setHijriAdjustment(v.first),
            ),
          ),
        ),
      ],
    );
  }
}

/// v1.3.1: opens the introduction again (it never asks for permissions;
/// those stay in the Notifications and Location settings above).
class _IntroSection extends StatelessWidget {
  const _IntroSection();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Introduction'.tr,
      icon: Icons.auto_awesome_outlined,
      children: [
        ListTile(
          key: const Key('open-introduction'),
          leading: const Icon(Icons.slideshow_rounded),
          title: Text('View introduction again'.tr),
          subtitle: Text('A short tour of what the app offers.'.tr),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () =>
              Get.toNamed(AppRoutes.onboarding, arguments: {'replay': true}),
        ),
        // v1.6: Google's consent choices, shown when the consent form says
        // the user must be able to reopen it (EEA, UK, Switzerland).
        if (AdsService.maybe != null)
          Obx(
            () => AdsService.maybe!.privacyOptionsRequired.value
                ? ListTile(
                    key: const Key('ad-privacy-options'),
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text('Privacy & ad choices'.tr),
                    subtitle: Text(
                      'Review or change how ads use your data.'.tr,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => AdsService.maybe!.showPrivacyOptions(),
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
