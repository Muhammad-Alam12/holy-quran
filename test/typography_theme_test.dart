import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/core/theme/app_colors.dart';
import 'package:shia_companion/core/theme/app_theme.dart';
import 'package:shia_companion/core/theme/app_typography.dart';
import 'package:shia_companion/features/settings/settings_page.dart';
import 'package:shia_companion/features/settings/typography_page.dart';

import 'support/l10n_probe.dart';

/// Font choices: persisted, applied at once, and independent of each other
/// (the Urdu font never changes Quranic Arabic, the English font never
/// changes Urdu). Plus the light and dark themes of the design system.
void main() {
  group('design system themes', () {
    // v1.3.0 palette: richer emerald, deep green, burnished gold, parchment.
    test('light theme uses the brand palette', () {
      final t = AppTheme.light();
      expect(t.colorScheme.primary, AppColors.primary);
      expect(t.colorScheme.primary, const Color(0xFF0F6B50));
      expect(t.colorScheme.secondary, const Color(0xFF08392D));
      expect(t.colorScheme.tertiary, const Color(0xFFCDA866));
      expect(t.scaffoldBackgroundColor, const Color(0xFFF7F4EC));
      expect(t.colorScheme.surface, const Color(0xFFFFFFFF));
      expect(t.colorScheme.onSurface, const Color(0xFF12322A));
      expect(t.extension<AppTypography>(), isNotNull);
    });

    test('dark theme is dark with the same accent', () {
      final t = AppTheme.dark();
      expect(t.brightness, Brightness.dark);
      expect(t.colorScheme.tertiary, AppColors.accent);
      expect(t.scaffoldBackgroundColor.computeLuminance(), lessThan(0.05));
      expect(t.extension<AppTypography>(), isNotNull);
    });

    test('Urdu UI uses Naskh; English UI the chosen English font', () {
      const typo = AppTypography.defaults;
      expect(
        AppTheme.light(
          urdu: true,
          typography: typo,
        ).textTheme.bodyMedium?.fontFamily,
        'NotoNaskhArabic',
      );
      final en = AppTheme.light(
        typography: typo.copyWith(
          englishFont: AppFontChoices.englishBy('Poppins'),
        ),
      );
      expect(en.textTheme.bodyMedium?.fontFamily, 'Poppins');
    });
  });

  group('font settings', () {
    setUp(() {
      Get.reset();
      Get.testMode = true;
    });

    test('font choices and sizes persist', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsService().init();
      await s.setUrduFont('Gulzar');
      await s.setEnglishFont('Lato');
      await s.setQuranFont('ScheherazadeNew');
      await s.setUrduFontSize(22);
      await s.setTranslationFontSize(20);
      await s.setArabicFontSize(36);
      final again = await SettingsService().init();
      expect(again.urduFont.value, 'Gulzar');
      expect(again.englishFont.value, 'Lato');
      expect(again.quranFont.value, 'ScheherazadeNew');
      expect(again.urduFontSize.value, 22);
      expect(again.translationFontSize.value, 20);
      expect(again.arabicFontSize.value, 36);
      await again.resetTypography();
      final reset = await SettingsService().init();
      expect(reset.urduFont.value, SettingsService.defaultUrduFont);
      expect(reset.englishFont.value, SettingsService.defaultEnglishFont);
      expect(reset.quranFont.value, SettingsService.defaultQuranFont);
      expect(reset.urduFontSize.value, SettingsService.defaultUrduSize);
      expect(reset.arabicFontSize.value, SettingsService.defaultArabicSize);
    });

    test('the three families are independent', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await Get.putAsync(() => SettingsService().init());
      final before = AppTypography.fromSettings();
      await s.setUrduFont('NotoSansArabic');
      var now = AppTypography.fromSettings();
      expect(now.urdu().fontFamily, 'NotoSansArabic');
      expect(now.quran().fontFamily, before.quran().fontFamily);
      expect(now.quran().fontSize, before.quran().fontSize);
      expect(now.english().fontFamily, before.english().fontFamily);
      await s.setEnglishFont('Merriweather');
      now = AppTypography.fromSettings();
      expect(now.english().fontFamily, 'Merriweather');
      expect(now.urdu().fontFamily, 'NotoSansArabic');
      expect(now.quran().fontFamily, before.quran().fontFamily);
      await s.setQuranFont('Amiri');
      now = AppTypography.fromSettings();
      expect(now.quran().fontFamily, 'Amiri');
      expect(now.urdu().fontFamily, 'NotoSansArabic');
      expect(now.english().fontFamily, 'Merriweather');
      // Sizes are independent too.
      await s.setUrduFontSize(24);
      now = AppTypography.fromSettings();
      expect(now.quran().fontSize, before.quran().fontSize);
      expect(now.english().fontSize, before.english().fontSize);
    });

    test('Nastaliq faces get a tall line height', () {
      for (final f in AppFontChoices.urdu) {
        expect(f.height, isNotNull, reason: f.key);
        if (f.key == 'NotoNastaliqUrdu' || f.key == 'Gulzar') {
          expect(f.height!, greaterThanOrEqualTo(2.2), reason: f.key);
        } else {
          expect(f.height!, greaterThanOrEqualTo(1.7), reason: f.key);
        }
      }
    });
  });

  /// Font families of the text widgets showing [text] fragments.
  Set<String?> familiesOf(WidgetTester t, bool Function(String) match) {
    final out = <String?>{};
    for (final e in find.byType(RichText).evaluate()) {
      final r = e.widget as RichText;
      final plain = r.text.toPlainText();
      if (match(plain)) out.add(r.text.style?.fontFamily);
    }
    return out;
  }

  for (final lang in const ['en', 'ur']) {
    testWidgets('$lang: Urdu font change leaves the Quran Arabic as it was', (
      t,
    ) async {
      mockPlatform();
      await t.runAsync(() => bootAll(lang: lang));
      final s = Get.find<SettingsService>();
      await t.runAsync(() => s.setTranslationLang('ur'));
      await t.pumpWidget(
        Obx(() {
          s.urduFont.value;
          s.englishFont.value;
          s.quranFont.value;
          return probeApp();
        }),
      );
      await settleFor(t, frames: 10);
      Get.toNamed(AppRoutes.surahReader, arguments: {'surahId': 1});
      await settleFor(t, frames: 20);
      bool arabic(String x) => x.contains('\u06DD');
      bool urdu(String x) => x.contains('ے') || x.contains('ہ');
      final quranBefore = familiesOf(t, arabic);
      expect(quranBefore, contains('AmiriQuran'));
      expect(familiesOf(t, urdu), contains('NotoNastaliqUrdu'));
      await t.runAsync(() => s.setUrduFont('Gulzar'));
      await settleFor(t, frames: 10);
      expect(familiesOf(t, urdu), contains('Gulzar'));
      expect(familiesOf(t, arabic), quranBefore);
      await t.runAsync(() => s.setEnglishFont('Poppins'));
      await settleFor(t, frames: 10);
      expect(familiesOf(t, urdu), contains('Gulzar'));
      expect(familiesOf(t, arabic), quranBefore);
      await t.runAsync(() => s.setQuranFont('ScheherazadeNew'));
      await settleFor(t, frames: 10);
      expect(familiesOf(t, arabic), contains('ScheherazadeNew'));
      expect(familiesOf(t, urdu), contains('Gulzar'));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 4));
    });

    testWidgets('$lang: typography page previews, picks and resets', (t) async {
      t.view.physicalSize = const Size(1080, 2400 * 4);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      mockPlatform();
      await t.runAsync(() => bootAll(lang: lang));
      final s = Get.find<SettingsService>();
      await t.pumpWidget(probeApp());
      await settleFor(t, frames: 10);
      Get.to(() => const SettingsPage());
      await settleFor(t, frames: 10);
      await t.tap(find.byKey(const Key('open-typography')));
      await settleFor(t, frames: 10);
      expect(find.byType(TypographyPage), findsOneWidget);
      expect(find.text(TypographyPreview.urdu), findsOneWidget);
      expect(find.text(TypographyPreview.english), findsOneWidget);
      expect(find.text(TypographyPreview.arabic), findsOneWidget);
      TextStyle? style(String key) =>
          t.widget<Text>(find.byKey(Key(key))).style;
      final arabicFamily = style('preview-arabic')?.fontFamily;
      final englishFamily = style('preview-english')?.fontFamily;

      await t.tap(find.byKey(const Key('font-urdu-NotoNaskhArabic')));
      await settleFor(t, frames: 4);
      expect(s.urduFont.value, 'NotoNaskhArabic');
      expect(style('preview-urdu')?.fontFamily, 'NotoNaskhArabic');
      expect(style('preview-arabic')?.fontFamily, arabicFamily);
      expect(style('preview-english')?.fontFamily, englishFamily);

      final inter = find.byKey(const Key('font-english-Inter'));
      await t.ensureVisible(inter);
      await t.tap(inter);
      await settleFor(t, frames: 4);
      expect(s.englishFont.value, 'Inter');
      expect(style('preview-english')?.fontFamily, 'Inter');
      expect(style('preview-urdu')?.fontFamily, 'NotoNaskhArabic');

      final amiri = find.byKey(const Key('font-quran-Amiri'));
      await t.ensureVisible(amiri);
      await t.tap(amiri);
      await settleFor(t, frames: 4);
      expect(style('preview-arabic')?.fontFamily, 'Amiri');
      expect(style('preview-urdu')?.fontFamily, 'NotoNaskhArabic');

      // Size slider applies at once.
      await t.runAsync(() => s.setUrduFontSize(SettingsService.maxUrduSize));
      await settleFor(t, frames: 4);
      expect(style('preview-urdu')?.fontSize, SettingsService.maxUrduSize);

      final reset = find.byKey(const Key('typography-reset'));
      await t.ensureVisible(reset);
      await t.tap(reset);
      await settleFor(t, frames: 6);
      expect(s.urduFont.value, SettingsService.defaultUrduFont);
      expect(s.englishFont.value, SettingsService.defaultEnglishFont);
      expect(s.quranFont.value, SettingsService.defaultQuranFont);
      expect(s.urduFontSize.value, SettingsService.defaultUrduSize);
      expect(
        Directionality.of(t.element(find.byType(Scaffold).last)),
        lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
      );
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('theme switch in Settings applies light and dark', (t) async {
    mockPlatform();
    await t.runAsync(() => bootAll(lang: 'en'));
    final s = Get.find<SettingsService>();
    await t.pumpWidget(
      Obx(() {
        final mode = s.themeMode.value;
        return probeApp(dark: mode == ThemeMode.dark);
      }),
    );
    await settleFor(t, frames: 10);
    Get.to(() => const SettingsPage());
    await settleFor(t, frames: 10);
    await t.tap(find.text('Dark'));
    await settleFor(t, frames: 10);
    expect(s.themeMode.value, ThemeMode.dark);
    expect(
      Theme.of(t.element(find.byType(Scaffold).last)).brightness,
      Brightness.dark,
    );
    await t.tap(find.text('Light'));
    await settleFor(t, frames: 10);
    expect(s.themeMode.value, ThemeMode.light);
    expect(
      Theme.of(t.element(find.byType(Scaffold).last)).brightness,
      Brightness.light,
    );
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
