import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/features/alarms/alarm_pages.dart';
import 'package:shia_companion/features/alarms/custom_alarm.dart';
import 'package:shia_companion/core/services/notification_service.dart';
import 'package:shia_companion/features/duas/data/dua_repository.dart';
import 'package:shia_companion/features/duas/presentation/controllers/duas_controller.dart';
import 'package:shia_companion/features/prayer/location_service.dart';
import 'package:shia_companion/features/quran/presentation/controllers/quran_controller.dart';
import 'package:shia_companion/features/quran/presentation/controllers/surah_reader_controller.dart';
import 'package:shia_companion/features/duas/presentation/widgets/dua_settings_sheet.dart';
import 'package:shia_companion/features/library/library.dart';
import 'package:shia_companion/features/masumeen/masumeen.dart';
import 'package:shia_companion/features/prayer/prayer_pages.dart';
import 'package:shia_companion/features/quran/presentation/widgets/reader_settings_sheet.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/features/legal/legal_pages.dart';
import 'package:shia_companion/features/quran/domain/entities/juz.dart';
import 'package:shia_companion/features/settings/settings_page.dart';
import 'package:shia_companion/features/settings/typography_page.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_controller.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_page.dart';

import 'l10n_probe.dart';

/// Every screen, sheet, dialog, menu and snackbar of the app as a named
/// step that opens it on top of [probeApp]. Used by the Urdu probe and by
/// the small-screen / large-text layout tests.
typedef Step = Future<void> Function(WidgetTester t);

Future<void> expandAll(WidgetTester t) async {
  final n = find.byType(ExpansionTile).evaluate().length;
  for (var i = 0; i < n; i++) {
    // Lazy lists drop tiles that scrolled away.
    if (i >= find.byType(ExpansionTile).evaluate().length) break;
    final tile = find
        .descendant(
          of: find.byType(ExpansionTile).at(i),
          matching: find.byType(ListTile),
        )
        .first;
    await t.ensureVisible(tile);
    await t.tap(tile, warnIfMissed: false);
    await settleFor(t, frames: 3);
  }
}

Future<void> openRoute(WidgetTester t, String route, [Object? args]) async {
  Get.toNamed(route, arguments: args);
  await settleFor(t, frames: 16);
}

Future<void> back(WidgetTester t) async {
  Get.back();
  await settleFor(t, frames: 6);
}

void clearLocation() {
  final loc = Get.find<LocationService>();
  loc.lat.value = null;
  loc.lng.value = null;
  loc.label.value = '';
}

/// A notification service whose permission state the test sets.
void fakeNotifications({required bool allowed, required bool exact}) {
  final n = Get.isRegistered<NotificationService>()
      ? Get.find<NotificationService>()
      : Get.put(NotificationService());
  n.ready.value = true;
  n.notificationsAllowed.value = allowed;
  n.exactAllowed.value = exact;
  prayerService().alarmsEnabled.value = true;
}

List<(String, Step)> screens() => [
  ('home', (t) async {}),
  (
    'settings',
    (t) async {
      Get.to(() => const SettingsPage());
      await settleFor(t);
    },
  ),
  (
    'settings/dua-reading-sheet',
    (t) async {
      DuaSettingsSheet.show();
      await settleFor(t);
    },
  ),
  ('surah-list', (t) => openRoute(t, AppRoutes.surahList)),
  (
    'surah-reader/1',
    (t) => openRoute(t, AppRoutes.surahReader, {'surahId': 1}),
  ),
  (
    'surah-reader/reader-settings',
    (t) async {
      await openRoute(t, AppRoutes.surahReader, {'surahId': 2, 'ayahId': 255});
      Get.bottomSheet(const ReaderSettingsSheet());
      await settleFor(t);
    },
  ),
  (
    'surah-reader/go-to-ayah',
    (t) async {
      await openRoute(t, AppRoutes.surahReader, {'surahId': 18});
      await t.tap(find.byTooltip('Go to ayah'.tr).first);
      await settleFor(t);
    },
  ),
  (
    'quran-search',
    (t) async {
      await openRoute(t, AppRoutes.quranSearch);
      await t.enterText(find.byType(TextField).first, 'رحمة');
      await settleFor(t, frames: 30);
    },
  ),
  ('quran-bookmarks', (t) => openRoute(t, AppRoutes.quranBookmarks)),
  ('duas-home', (t) => openRoute(t, AppRoutes.duas)),
  for (final c in const [
    'famous',
    'ziyarat',
    'sahifa',
    'salaat',
    'daily',
    'week',
    'ramadhan',
    'rajab',
    'shaban',
    'dhulhijjah',
    'muharram_eid',
  ])
    ('dua-list/$c', (t) => openRoute(t, AppRoutes.duaList, {'category': c})),
  (
    'dua-list/favourites',
    (t) => openRoute(t, AppRoutes.duaList, {'favourites': true}),
  ),
  for (final id in const [8, 9, 23, 15, 16, 125, 246, 42, 370, 137, 161, 303])
    (
      'dua-reader/$id',
      (t) async {
        await openRoute(t, AppRoutes.duaReader, {'id': id});
        await expandAll(t);
      },
    ),
  ('masumeen', (t) => openRoute(t, AppRoutes.masumeen)),
  for (var i = 0; i < 14; i++)
    (
      'masum/$i',
      (t) async {
        final raw = await t.runAsync(
          () => File('assets/data/masumeen.json').readAsString(),
        );
        final items =
            (jsonDecode(raw!) as List)
                .map((e) => Masum(e as Map<String, dynamic>))
                .toList()
              ..sort((a, b) => a.order.compareTo(b.order));
        expect(items, hasLength(14));
        await openRoute(t, AppRoutes.masumDetail, items[i]);
      },
    ),
  (
    'calendar',
    (t) async {
      await openRoute(t, AppRoutes.calendar);
      await expandAll(t);
    },
  ),
  for (var m = 1; m <= 12; m++)
    (
      'calendar/month-$m',
      (t) async {
        await openRoute(t, AppRoutes.calendar);
        for (var k = 0; k < m; k++) {
          await t.tap(find.byIcon(Icons.chevron_right_rounded).first);
          await settleFor(t, frames: 3);
        }
        await expandAll(t);
      },
    ),
  ('prayer-times', (t) => openRoute(t, AppRoutes.prayerTimes)),
  (
    'prayer-settings',
    (t) async {
      Get.to(() => const PrayerSettingsPage());
      await settleFor(t);
    },
  ),
  (
    'location-picker',
    (t) async {
      Get.to(() => const LocationPickerPage());
      await settleFor(t);
    },
  ),
  ('qibla', (t) => openRoute(t, AppRoutes.qibla)),
  for (final p in TasbeehPresets.builtIn)
    (
      'tasbeeh/${p.id}',
      (t) async {
        await openRoute(t, AppRoutes.tasbeeh);
        Get.find<TasbeehController>().select(p.id);
        await settleFor(t);
      },
    ),
  (
    'tasbeeh/history',
    (t) async {
      await openRoute(t, AppRoutes.tasbeeh);
      await t.tap(find.byTooltip('History'.tr));
      await settleFor(t);
    },
  ),
  (
    'tasbeeh/focus',
    (t) async {
      Get.to(() => const TasbeehFocusPage(), fullscreenDialog: true);
      await settleFor(t);
    },
  ),
  ('library', (t) => openRoute(t, AppRoutes.library)),
  ('nahj', (t) => openRoute(t, AppRoutes.nahj)),
  (
    'nahj/item',
    (t) async {
      final lib = Get.find<LibraryService>();
      final n = await t.runAsync(lib.nahj);
      Get.to(() => NahjItemPage(item: n!['1']!.first));
      await settleFor(t);
    },
  ),
  ('kafi', (t) => openRoute(t, AppRoutes.kafi)),
  (
    'kafi/chapter',
    (t) async {
      final lib = Get.find<LibraryService>();
      final k = await t.runAsync(lib.kafi);
      Get.to(() => KafiChapterPage(chapter: k!.first.$2.first));
      await settleFor(t);
    },
  ),
  ('library-saved', (t) => openRoute(t, AppRoutes.librarySaved)),

  // ---------------------------------------- hidden / transient surfaces --
  (
    'home/hijri-adjust-sheet',
    (t) async {
      await t.tap(find.byTooltip('Adjust Hijri date'.tr).first);
      await settleFor(t);
    },
  ),
  (
    'home/setup-card-no-location',
    (t) async {
      clearLocation();
      await settleFor(t);
    },
  ),
  (
    'prayer-times/no-location',
    (t) async {
      clearLocation();
      await openRoute(t, AppRoutes.prayerTimes);
    },
  ),
  (
    'qibla/no-location',
    (t) async {
      clearLocation();
      await openRoute(t, AppRoutes.qibla);
    },
  ),
  (
    'prayer-times/permission-banner',
    (t) async {
      fakeNotifications(allowed: false, exact: false);
      await openRoute(t, AppRoutes.prayerTimes);
    },
  ),
  (
    'prayer-times/exact-alarm-banner',
    (t) async {
      fakeNotifications(allowed: true, exact: false);
      await openRoute(t, AppRoutes.prayerTimes);
    },
  ),
  (
    'home/permission-setup-card',
    (t) async {
      fakeNotifications(allowed: false, exact: false);
      await settleFor(t);
    },
  ),
  (
    'prayer-settings/alerts-on',
    (t) async {
      fakeNotifications(allowed: true, exact: true);
      Get.to(() => const PrayerSettingsPage());
      await settleFor(t);
    },
  ),
  (
    'location-picker/search',
    (t) async {
      Get.to(() => const LocationPickerPage());
      await settleFor(t);
      await t.enterText(find.byType(TextField).first, 'لا');
      await settleFor(t);
    },
  ),
  (
    'location-picker/coordinates-dialog',
    (t) async {
      Get.to(() => const LocationPickerPage());
      await settleFor(t);
      await t.tap(find.text('Enter coordinates'.tr).first);
      await settleFor(t);
    },
  ),
  (
    'location-picker/invalid-coordinates-snackbar',
    (t) async {
      Get.to(() => const LocationPickerPage());
      await settleFor(t);
      await t.tap(find.text('Enter coordinates'.tr).first);
      await settleFor(t);
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await t.enterText(fields.at(1), '200');
      await t.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await settleFor(t);
    },
  ),
  for (final r in LocateResult.values)
    (
      'snackbar/location-${r.name}',
      (t) async {
        Get.snackbar(
          'Location'.tr,
          LocationService.messageFor(r),
          duration: const Duration(seconds: 30),
        );
        await settleFor(t);
      },
    ),
  (
    'surah-reader/bookmark-snackbar',
    (t) async {
      await openRoute(t, AppRoutes.surahReader, {'surahId': 1});
      final c = Get.find<SurahReaderController>();
      await t.runAsync(() => c.toggleBookmark(c.surah.value!.ayahs.first));
      await settleFor(t);
    },
  ),
  (
    'quran-bookmarks/with-items',
    (t) async {
      final q = Get.find<QuranController>();
      await t.runAsync(() => q.toggleBookmark(2, 255));
      await openRoute(t, AppRoutes.quranBookmarks);
    },
  ),
  (
    'quran-search/no-results',
    (t) async {
      await openRoute(t, AppRoutes.quranSearch);
      await t.enterText(find.byType(TextField).first, 'ژژژژژ');
      await settleFor(t, frames: 30);
    },
  ),
  (
    'dua-reader/menu',
    (t) async {
      await openRoute(t, AppRoutes.duaReader, {'id': 8});
      await t.tap(find.byType(PopupMenuButton<String>).first);
      await settleFor(t);
    },
  ),
  (
    'dua-reader/not-found',
    (t) => openRoute(t, AppRoutes.duaReader, {'id': 999999}),
  ),
  (
    'dua-list/history',
    (t) async {
      final d = Get.find<DuaRepository>();
      await t.runAsync(() => d.pushRecent(8));
      await openRoute(t, AppRoutes.duaList, {'history': true});
    },
  ),
  (
    'dua-list/history-empty',
    (t) => openRoute(t, AppRoutes.duaList, {'history': true}),
  ),
  (
    'dua-list/favourites-filled',
    (t) async {
      Get.find<DuasController>().toggleFavourite(8);
      await openRoute(t, AppRoutes.duaList, {'favourites': true});
    },
  ),
  (
    'calendar/day-dialog',
    (t) async {
      await openRoute(t, AppRoutes.calendar);
      final cell = find.byWidgetPredicate(
        (w) => w is InkWell && w.onTap != null && w.borderRadius != null,
      );
      await t.tap(cell.first, warnIfMissed: false);
      await settleFor(t);
    },
  ),
  (
    'tasbeeh/menu',
    (t) async {
      await openRoute(t, AppRoutes.tasbeeh);
      await t.tap(find.byType(PopupMenuButton<String>).first);
      await settleFor(t);
    },
  ),
  (
    'tasbeeh/custom-dialog',
    (t) async {
      await openRoute(t, AppRoutes.tasbeeh);
      await t.tap(find.byType(PopupMenuButton<String>).first);
      await settleFor(t);
      await t.tap(find.text('Create custom tasbeeh'.tr).last);
      await settleFor(t);
    },
  ),
  (
    'tasbeeh/reset-confirm',
    (t) async {
      await openRoute(t, AppRoutes.tasbeeh);
      final c = Get.find<TasbeehController>();
      c.increment();
      await settleFor(t);
      await t.tap(find.text('Reset'.tr).first);
      await settleFor(t);
    },
  ),
  (
    'tasbeeh/custom-and-delete-confirm',
    (t) async {
      await openRoute(t, AppRoutes.tasbeeh);
      final c = Get.find<TasbeehController>();
      await t.runAsync(() => c.addCustom('', 'سُبْحَانَ اللهِ', 33));
      await settleFor(t);
      final chips = find
          .ancestor(
            of: find.byType(ChoiceChip).first,
            matching: find.byType(Scrollable),
          )
          .first;
      await t.scrollUntilVisible(
        find.text('My tasbeeh'.tr),
        300,
        scrollable: chips,
      );
      await t.longPress(find.text('My tasbeeh'.tr).first);
      await settleFor(t);
    },
  ),
  (
    'nahj/letters',
    (t) async {
      await openRoute(t, AppRoutes.nahj);
      await t.tap(find.text('Letters'.tr));
      await settleFor(t, frames: 20);
    },
  ),
  (
    'nahj/sayings',
    (t) async {
      await openRoute(t, AppRoutes.nahj);
      await t.tap(find.text('Sayings'.tr));
      await settleFor(t, frames: 20);
    },
  ),
  (
    'nahj/search',
    (t) async {
      await openRoute(t, AppRoutes.nahj);
      await t.enterText(find.byType(TextField).first, '12');
      await settleFor(t);
    },
  ),
  for (final part in const ['2', '3'])
    (
      'nahj/item-$part',
      (t) async {
        final lib = Get.find<LibraryService>();
        final n = await t.runAsync(lib.nahj);
        Get.to(() => NahjItemPage(item: n![part]!.first));
        await settleFor(t);
      },
    ),
  (
    'kafi/volumes-expanded',
    (t) async {
      await openRoute(t, AppRoutes.kafi);
      await settleFor(t, frames: 20);
      await expandAll(t);
    },
  ),
  (
    'library-saved/with-items',
    (t) async {
      final lib = Get.find<LibraryService>();
      await t.runAsync(() async {
        await lib.toggleBookmark('nahj:1:1');
        final k = await lib.kafi();
        await lib.toggleBookmark(k.first.$2.first.hadith.first.key);
      });
      Get.find<DuasController>().toggleFavourite(8);
      await openRoute(t, AppRoutes.librarySaved);
    },
  ),
  (
    'library-saved/open-hadith',
    (t) async {
      final lib = Get.find<LibraryService>();
      await t.runAsync(() async {
        final k = await lib.kafi();
        await lib.toggleBookmark(k.first.$2.first.hadith.first.key);
      });
      await openRoute(t, AppRoutes.librarySaved);
      await t.tap(find.byType(ListTile).first);
      await settleFor(t, frames: 20);
    },
  ),
  // ------------------------------------- redesign: paras, fonts, legal --
  (
    'surah-list/para',
    (t) async {
      await openRoute(t, AppRoutes.surahList);
      await t.tap(find.byKey(const Key('tab-para')));
      await settleFor(t);
    },
  ),
  for (final n in const [1, 3, 15, 30])
    (
      'surah-reader/para-$n',
      (t) async {
        final j = QuranJuz.byNumber(n);
        await openRoute(t, AppRoutes.surahReader, {
          'surahId': j.startSurah,
          'ayahId': j.startAyah,
          'juz': n,
        });
      },
    ),
  (
    'typography',
    (t) async {
      Get.to(() => const TypographyPage());
      await settleFor(t);
    },
  ),
  (
    'typography/max-sizes',
    (t) async {
      final s = Get.find<SettingsService>();
      await t.runAsync(() async {
        await s.setUrduFont('Gulzar');
        await s.setEnglishFont('Merriweather');
        await s.setQuranFont('ScheherazadeNew');
        await s.setUrduFontSize(SettingsService.maxUrduSize);
        await s.setTranslationFontSize(SettingsService.maxTranslationSize);
        await s.setArabicFontSize(SettingsService.maxArabicSize);
      });
      Get.to(() => const TypographyPage());
      await settleFor(t);
    },
  ),
  (
    'about',
    (t) async {
      Get.to(() => const AboutPage());
      await settleFor(t);
    },
  ),
  (
    'privacy',
    (t) async {
      Get.to(() => const PrivacyPolicyPage());
      await settleFor(t);
    },
  ),
  (
    'terms',
    (t) async {
      Get.to(() => const TermsPage());
      await settleFor(t);
    },
  ),
  (
    'disclaimer',
    (t) async {
      Get.to(() => const DisclaimerPage());
      await settleFor(t);
    },
  ),
  (
    'contact',
    (t) async {
      Get.to(() => const ContactPage());
      await settleFor(t);
    },
  ),
  // ---- v1.3.0 screens
  ('amal-months', (t) => openRoute(t, AppRoutes.amal)),
  ('amal-month/1', (t) => openRoute(t, AppRoutes.amalMonth, 1)),
  ('amal-month/7', (t) => openRoute(t, AppRoutes.amalMonth, 7)),
  ('amal-month/9', (t) => openRoute(t, AppRoutes.amalMonth, 9)),
  for (final id in const [
    'amal.01.ashoor-amaal',
    'amal.07.raghaib',
    'amal.08.shaban-night15',
    'amal.09.ramadan-night23',
    'amal.12.zilhajj-day18',
  ])
    ('amal-entry/$id', (t) => openRoute(t, AppRoutes.amalEntry, id)),
  ('alarms/empty', (t) => openRoute(t, AppRoutes.alarms)),
  (
    'alarms/list',
    (t) async {
      await seedAlarms(t);
      await openRoute(t, AppRoutes.alarms);
    },
  ),
  ('alarm-editor/new', (t) => openRoute(t, AppRoutes.alarmEdit)),
  (
    'alarm-editor/edit',
    (t) async {
      await seedAlarms(t);
      await openRoute(t, AppRoutes.alarmEdit, customAlarms().alarms.last);
    },
  ),
  (
    'alarm-editor/delete-dialog',
    (t) async {
      await seedAlarms(t);
      await openRoute(t, AppRoutes.alarmEdit, customAlarms().alarms.first);
      await t.tap(find.byTooltip('Delete'.tr).first);
      await settleFor(t);
    },
  ),
  ('by-masum', (t) => openRoute(t, AppRoutes.byMasum)),
  ('by-masum/husayn', (t) => openRoute(t, AppRoutes.byMasum, 'husayn')),
  ('by-masum/sajjad', (t) => openRoute(t, AppRoutes.byMasum, 'sajjad')),
];

/// Two alarms (a weekday one and a once one) for the alarm screens.
Future<void> seedAlarms(WidgetTester t) async {
  final svc = customAlarms();
  if (svc.alarms.isNotEmpty) return;
  await t.runAsync(() async {
    await svc.save(
      const CustomAlarm(
        id: 1,
        title: 'تہجد',
        hour: 3,
        minute: 30,
        repeat: AlarmRepeat.weekdays,
        weekdays: {4, 5},
        sound: 'adhan_short',
      ),
    );
    await svc.save(
      const CustomAlarm(
        id: 2,
        title: '',
        hour: 21,
        minute: 15,
        repeat: AlarmRepeat.once,
        enabled: false,
        sound: 'alarm',
      ),
    );
  });
}
