import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';
import 'package:shia_companion/features/library/library.dart';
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

  testWidgets('app launches and every new section opens', (t) async {
    app.main();
    await wait(t, 6000);

    // Home dashboard.
    expect(find.text('Duas'), findsWidgets);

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
        find.byWidgetPredicate((w) =>
            w is SelectableText && w.textDirection == TextDirection.rtl),
        findsWidgets);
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
  });
}
