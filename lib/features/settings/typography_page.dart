import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/ui_kit.dart';

/// Sample texts shown under each font choice.
class TypographyPreview {
  TypographyPreview._();

  static const urdu = 'بسم اللہ الرحمن الرحیم، الحمد للہ رب العالمین';
  static const english =
      'In the name of Allah, the Most Merciful, the Most Compassionate.';
  static const arabic = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';
}

/// Fonts & text size: one font and one size for each of the three text
/// families (Urdu, English, Quranic Arabic), each with a live preview.
/// Changes apply at once and are saved; the families never affect each
/// other.
class TypographyPage extends StatelessWidget {
  const TypographyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    return Scaffold(
      appBar: AppBar(title: Text('Fonts & text size'.tr)),
      body: Obx(() {
        final t = AppTypography.fromSettings();
        final theme = Theme.of(context);
        final onSurface = theme.colorScheme.onSurface;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            _FontSection(
              title: 'Urdu font'.tr,
              hint: 'Urdu translations, duas, ziyarat and reading text'.tr,
              icon: Icons.translate_rounded,
              familyKey: 'urdu',
              options: AppFontChoices.urdu,
              selected: s.urduFont.value,
              onSelect: s.setUrduFont,
              preview: Text(
                TypographyPreview.urdu,
                key: const Key('preview-urdu'),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: t.urdu(color: onSurface),
              ),
              sizeLabel: 'Urdu text size'.tr,
              size: s.urduFontSize.value,
              min: SettingsService.minUrduSize,
              max: SettingsService.maxUrduSize,
              onSize: s.setUrduFontSize,
            ),
            _FontSection(
              title: 'English font'.tr,
              hint: 'English interface and translations'.tr,
              icon: Icons.text_fields_rounded,
              familyKey: 'english',
              options: AppFontChoices.english,
              selected: s.englishFont.value,
              onSelect: s.setEnglishFont,
              preview: Text(
                TypographyPreview.english,
                key: const Key('preview-english'),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: t.english(color: onSurface),
              ),
              sizeLabel: 'English text size'.tr,
              size: s.translationFontSize.value,
              min: SettingsService.minTranslationSize,
              max: SettingsService.maxTranslationSize,
              onSize: s.setTranslationFontSize,
            ),
            _FontSection(
              title: 'Arabic Quran font'.tr,
              hint: 'Text of the Holy Quran'.tr,
              icon: Icons.menu_book_rounded,
              familyKey: 'quran',
              options: AppFontChoices.quran,
              selected: s.quranFont.value,
              onSelect: s.setQuranFont,
              preview: Text(
                TypographyPreview.arabic,
                key: const Key('preview-arabic'),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: t.quran(color: onSurface),
              ),
              sizeLabel: 'Arabic size'.tr,
              size: s.arabicFontSize.value,
              min: SettingsService.minArabicSize,
              max: SettingsService.maxArabicSize,
              onSize: s.setArabicFontSize,
            ),
            const SizedBox(height: 20),
            AppButton(
              key: const Key('typography-reset'),
              label: 'Reset to default'.tr,
              icon: Icons.restart_alt_rounded,
              secondary: true,
              onPressed: s.resetTypography,
            ),
          ],
        );
      }),
    );
  }
}

class _FontSection extends StatelessWidget {
  const _FontSection({
    required this.title,
    required this.hint,
    required this.icon,
    required this.familyKey,
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.preview,
    required this.sizeLabel,
    required this.size,
    required this.min,
    required this.max,
    required this.onSize,
  });

  final String title;
  final String hint;
  final IconData icon;
  final String familyKey;
  final List<FontOption> options;
  final String selected;
  final ValueChanged<String> onSelect;
  final Widget preview;
  final String sizeLabel;
  final double size;
  final double min;
  final double max;
  final ValueChanged<double> onSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: title,
      icon: icon,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      children: [
        Text(hint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.tertiary.withValues(alpha: 0.45),
            ),
          ),
          child: preview,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in options)
              ChoiceChip(
                key: Key('font-$familyKey-${f.key}'),
                label: Text(
                  f.displayLabel,
                  style: TextStyle(fontFamily: f.family, height: 1.4),
                ),
                selected: selected == f.key,
                onSelected: (_) => onSelect(f.key),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: Text(sizeLabel)),
            Text(
              '${size.round()}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          key: Key('size-$familyKey'),
          value: size.clamp(min, max),
          min: min,
          max: max,
          divisions: (max - min).round(),
          label: '${size.round()}',
          onChanged: onSize,
        ),
      ],
    );
  }
}
