import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/services/notification_service.dart';
import 'package:shia_companion/core/services/onboarding_service.dart';
import 'package:shia_companion/core/services/remote_config_service.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/core/services/sound_preview.dart';
import 'package:shia_companion/features/prayer/prayer_pages.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';
import 'package:shia_companion/features/library/library.dart';
import 'package:shia_companion/features/legal/legal_pages.dart';
import 'package:shia_companion/features/quran/presentation/controllers/surah_reader_controller.dart';
import 'package:shia_companion/features/settings/typography_page.dart';
import 'package:shia_companion/main.dart' as app;

/// Runs on an Android emulator in CI: launches the real app (SQLite Quran,
/// bundled assets, no network needed) and walks the main sections.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester t, [int ms = 1500]) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'app launches and every new section opens',
    timeout: const Timeout(Duration(minutes: 10)),
    (t) async {
      // Features only: ads are covered by the ads_*_test files. A splash
      // App Open ad would wait on screen for its close button here.
      RemoteConfigService.debugStartupOverrides = {'all': 0};
      app.main();
      await wait(t, 9000);

      // v1.3.1: a fresh install shows the introduction after the splash.
      // Walk all seven pages with Next, then Get Started.
      expect(find.byKey(const Key('onboarding')), findsOneWidget);
      expect(find.text('Welcome to Tawalla'), findsOneWidget);
      for (var i = 1; i < 7; i++) {
        await t.tap(find.byKey(const Key('onboarding-next')));
        await wait(t, 900);
        expect(
          find.byKey(Key('onboarding-dot-$i-active')),
          findsOneWidget,
          reason: 'page $i',
        );
      }
      await t.tap(find.byKey(const Key('onboarding-start')));
      await wait(t, 2500);
      expect(Get.find<OnboardingService>().completed.value, isTrue);
      expect(
        Get.find<SettingsService>().prefs.getBool('onboarding_completed_v1'),
        isTrue,
      );

      // Home dashboard.
      expect(find.text('Duas'), findsWidgets);
      expect(find.text('Tawalla'), findsWidgets);

      // Quran still opens (unchanged feature).
      Get.toNamed(AppRoutes.surahList);
      await wait(t, 3000);
      expect(find.text('Holy Quran'), findsOneWidget);
      Get.back();
      await wait(t);

      // Duas -> Dua Kumayl with Arabic + Urdu, favourite it.
      Get.toNamed(AppRoutes.duas);
      await wait(t);
      await t.tap(find.text('Famous Duas'));
      await wait(t);
      await t.tap(find.text('Dua Kumayl'));
      await wait(t, 2500);
      expect(
        find.byWidgetPredicate(
          (w) => w is SelectableText && w.textDirection == TextDirection.rtl,
        ),
        findsWidgets,
      );
      final c = Get.find<DuasController>();
      final kumayl = c.all.firstWhere((d) => d.name == 'Dua Kumayl').id;
      if (!c.isFavourite(kumayl)) {
        await t.tap(find.byTooltip('Favourite'));
        await wait(t, 500);
      }
      expect(c.isFavourite(kumayl), isTrue);
      Get.until((r) => r.settings.name == AppRoutes.home);
      await wait(t);

      // Other sections.
      for (final (route, text) in [
        (AppRoutes.masumeen, 'Prophet Muhammad'),
        (AppRoutes.calendar, 'Events this month'),
        (AppRoutes.tasbeeh, 'Tasbeeh'),
        (AppRoutes.prayerTimes, 'Prayer Times'),
        (AppRoutes.qibla, 'Qibla'),
        (AppRoutes.library, 'Islamic Library'),
        (AppRoutes.librarySaved, 'Dua Kumayl'),
        (AppRoutes.search, 'Search everything'),
        (AppRoutes.aiChat, 'Ask Noor'),
      ]) {
        Get.toNamed(route);
        await wait(t, 2500);
        expect(find.textContaining(text), findsWidgets, reason: route);
        Get.back();
        await wait(t, 800);
      }

      // Prayer & azan settings open; Urdu UI switches and switches back.
      Get.to(() => const PrayerSettingsPage());
      await wait(t, 1500);
      expect(find.text('Prayer & azan settings'), findsWidgets);
      // On small screens (CI emulator is 320x640) the switch is below the
      // fold: scroll until it is built.
      final alert = find.text('Alert at prayer times');
      for (var k = 0; k < 12 && alert.evaluate().isEmpty; k++) {
        await t.drag(find.byType(Scrollable).last, const Offset(0, -250));
        await wait(t, 400);
      }
      expect(alert, findsOneWidget);
      Get.back();
      await wait(t);
      final settings = Get.find<SettingsService>();
      // Get.updateLocale awaits the next frame; under the integration binding
      // frames only run when the test pumps, so pump while it completes.
      final toUrdu = settings.setLanguage('ur');
      await wait(t);
      await toUrdu;
      Get.toNamed(AppRoutes.tasbeeh);
      await wait(t, 1500);
      expect(find.text('تسبیح'), findsWidgets);
      Get.back();
      await wait(t, 800);
      // Urdu mode on device: duas and ziyarat open right-to-left with their
      // Urdu lines (Ziyarat Aal-Yasin's restored closing dua, Ashura,
      // Kumayl, Arafah tasbihat), and Qibla / prayer times / calendar render.
      for (final name in [
        'Ziarat Ale Yasin',
        'Ziarat Ashura',
        'Dua Kumayl',
        'Arafah Tasbeehat',
      ]) {
        final id = c.all.firstWhere((d) => d.name == name).id;
        Get.toNamed(AppRoutes.duaReader, arguments: {'id': id});
        await wait(t, 2500);
        expect(
          // Urdu lines use letters the Arabic text never does (ے ہ).
          find.byWidgetPredicate(
            (w) => w is Text && RegExp('[ےہ]').hasMatch(w.data ?? ''),
          ),
          findsWidgets,
          reason: name,
        );
        expect(
          Directionality.of(t.element(find.byType(Scaffold).last)),
          TextDirection.rtl,
          reason: name,
        );
        Get.back();
        await wait(t, 800);
      }
      for (final route in [
        AppRoutes.qibla,
        AppRoutes.prayerTimes,
        AppRoutes.calendar,
      ]) {
        Get.toNamed(route);
        await wait(t, 2500);
        expect(find.byType(Scaffold), findsWidgets, reason: route);
        expect(t.takeException(), isNull, reason: route);
        Get.back();
        await wait(t, 800);
      }
      final toEnglish = settings.setLanguage('en');
      await wait(t);
      await toEnglish;

      // Redesign: the Quran Para tab opens para 3 mid-surah (2:253).
      Get.toNamed(AppRoutes.surahList);
      await wait(t, 2500);
      await t.tap(find.byKey(const Key('tab-para')));
      await wait(t, 1500);
      await t.tap(find.byKey(const Key('juz-3')));
      await wait(t, 3000);
      final reader = Get.find<SurahReaderController>();
      expect(reader.surah.value?.info.id, 2);
      expect(reader.initialAyahId, 253);
      expect(reader.currentJuz.number, 3);
      expect(find.byKey(const Key('para-banner')), findsOneWidget);
      await t.tap(find.byKey(const Key('next-para')));
      await wait(t, 3000);
      expect(reader.surah.value?.info.id, 3);
      expect(reader.currentJuz.number, 4);
      Get.back();
      await wait(t, 800);
      Get.back();
      await wait(t, 800);

      // Theme switch: dark, then back to light.
      final toDark = settings.setThemeMode(ThemeMode.dark);
      await wait(t);
      await toDark;
      expect(
        Theme.of(t.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );
      final toLight = settings.setThemeMode(ThemeMode.light);
      await wait(t);
      await toLight;
      expect(
        Theme.of(t.element(find.byType(Scaffold).first)).brightness,
        Brightness.light,
      );

      // Font switch: Settings > Fonts & text size, Urdu font to Gulzar;
      // the Quran preview keeps its font. Then reset.
      Get.to(() => const TypographyPage());
      await wait(t, 1500);
      final scroller = find.byType(Scrollable).first;
      final quranFont = settings.quranFont.value;
      final englishFont = settings.englishFont.value;
      final gulzar = find.byKey(const Key('font-urdu-Gulzar'));
      await t.ensureVisible(gulzar);
      await wait(t, 300);
      await t.tap(gulzar);
      await wait(t, 800);
      expect(settings.urduFont.value, 'Gulzar');
      // Changing the Urdu font leaves the Quran and English fonts alone.
      expect(settings.quranFont.value, quranFont);
      expect(settings.englishFont.value, englishFont);
      await t.scrollUntilVisible(
        find.byKey(const Key('preview-urdu')),
        -300,
        scrollable: scroller,
      );
      await wait(t, 300);
      expect(
        t.widget<Text>(find.byKey(const Key('preview-urdu'))).style?.fontFamily,
        'Gulzar',
      );
      final reset = find.byKey(const Key('typography-reset'));
      // The list builds lazily, so scroll down until the button exists.
      await t.scrollUntilVisible(reset, 300, scrollable: scroller);
      await t.ensureVisible(reset);
      await wait(t, 300);
      await t.tap(reset);
      await wait(t, 800);
      expect(settings.urduFont.value, 'NotoNastaliqUrdu');
      Get.back();
      await wait(t, 800);

      // Legal and information pages.
      for (final (page, type) in <(Widget Function(), Type)>[
        (() => const AboutPage(), AboutPage),
        (() => const PrivacyPolicyPage(), PrivacyPolicyPage),
        (() => const TermsPage(), TermsPage),
        (() => const DisclaimerPage(), DisclaimerPage),
        (() => const ContactPage(), ContactPage),
      ]) {
        Get.to(page);
        await wait(t, 1200);
        expect(find.byType(type), findsOneWidget);
        expect(t.takeException(), isNull, reason: '$type');
        Get.back();
        await wait(t, 600);
      }

      // Nahj al-Balagha and Al-Kafi load on device.
      final lib = Get.find<LibraryService>();
      final nahj = await lib.nahj();
      expect(nahj['1']!.length, greaterThan(200));
      final kafi = await lib.kafi();
      expect(kafi, isNotEmpty);
      Get.toNamed(AppRoutes.nahj);
      await wait(t, 4000);
      expect(find.text('Sermons'), findsOneWidget);
      Get.back();
      await wait(t);

      // v1.3.1: the adhan preview plays from res/raw through MainActivity
      // (the assets/audio copy was removed). Still playing after 1.5 s
      // means the platform side found and started the file.
      final preview = SoundPreview.to;
      final play = preview.play('adhan_short');
      await wait(t, 1500);
      await play;
      expect(preview.playing.value, 'adhan_short');
      final stop = preview.stop();
      await wait(t, 500);
      await stop;
      expect(preview.playing.value, isNull);

      // A notification channel with the bundled sound can be created and a
      // notification scheduled and cancelled (flutter_local_notifications).
      final n = Get.find<NotificationService>();
      expect(n.ready.value, isTrue);
      final scheduled = n.replaceRange(29990, 30000, [
        PlannedNotification(
          id: 29991,
          when: DateTime.now().add(const Duration(hours: 3)),
          title: 'Test',
          body: 'Integration test',
          channel: NotificationService.chPrayerAdhanShort,
        ),
      ]);
      await wait(t, 1500);
      final count = await scheduled;
      // Without the notification permission (Android 13+ denies it until
      // the user allows it) nothing is scheduled; with it, exactly one.
      expect(count, n.notificationsAllowed.value ? 1 : 0);
      final cleared = n.replaceRange(29990, 30000, const []);
      await wait(t, 800);
      await cleared;
    },
  );
}
