import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/i18n/app_translations.dart';
import 'package:shia_companion/core/services/notification_service.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/core/utils/prayer_calc.dart';
import 'package:shia_companion/features/alarms/alarm_pages.dart';
import 'package:shia_companion/features/alarms/custom_alarm.dart';
import 'package:shia_companion/features/alarms/custom_alarm_service.dart';
import 'package:shia_companion/features/masumeen/masum_content.dart';
import 'package:shia_companion/features/prayer/prayer_service.dart';

import 'support/l10n_probe.dart';
import 'support/l10n_screens.dart';

Map<String, dynamic> _json(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final index = {
    for (final e in (_json('assets/duas/index.json')['items'] as List))
      (e as Map<String, dynamic>)['id'] as int: e,
  };
  final arabic = RegExp(r'[\u0600-\u06FF]');
  final latin = RegExp(r'[A-Za-z]');

  group('Monthly a\'mal (Mafatih al-Jinan)', () {
    final data = _json('assets/data/monthly_amal.json');
    final months = (data['months'] as List).cast<Map<String, dynamic>>();
    final entries = [
      for (final m in months)
        ...(m['entries'] as List).cast<Map<String, dynamic>>(),
    ];

    test('all 12 Hijri months, each with entries', () {
      expect(months.map((m) => m['month']), List.generate(12, (i) => i + 1));
      for (final m in months) {
        expect((m['entries'] as List), isNotEmpty, reason: '${m['name_en']}');
        expect(arabic.hasMatch(m['name_ar'] as String), isTrue);
        for (final e in (m['entries'] as List).cast<Map<String, dynamic>>()) {
          expect(e['month'], m['month'], reason: e['id'] as String);
        }
      }
      expect(entries.length, greaterThanOrEqualTo(160));
    });

    test('no duplicate ids; every entry has titles and its Mafatih source', () {
      final ids = entries.map((e) => e['id']).toList();
      expect(ids.toSet().length, ids.length);
      final urls = entries.map((e) => e['source']['url']).toList();
      expect(urls.toSet().length, urls.length, reason: 'a section twice');
      for (final e in entries) {
        final id = e['id'] as String;
        expect((e['title_en'] as String).trim(), isNotEmpty, reason: id);
        expect(arabic.hasMatch(e['title_ur'] as String), isTrue, reason: id);
        final src = e['source'] as Map<String, dynamic>;
        expect(src['book'], contains('Mafatih al-Jinan'), reason: id);
        expect(src['url'], startsWith('https://mafatih.duas.co/'), reason: id);
        expect(src['urdu'], contains('Najafi'), reason: id);
        expect(['present', 'completed', 'added'], contains(e['status']));
        final d = e['day'];
        expect(
          d == null || d == 'last' || (d is int && d >= 1 && d <= 30),
          isTrue,
          reason: id,
        );
        expect([null, 'day', 'night'], contains(e['time']), reason: id);
        expect((e['steps'] as List), isNotEmpty, reason: id);
        if (e['status'] != 'present') {
          expect((e['summary_en'] as String?)?.trim(), isNotEmpty, reason: id);
        }
      }
    });

    test('every new recited line has Arabic + published Urdu + source', () {
      var n = 0;
      for (final e in entries) {
        for (final s in (e['steps'] as List).cast<Map<String, dynamic>>()) {
          if (s['a'] == null) continue;
          n++;
          final a = (s['a'] as String).trim();
          final u = ((s['u'] as String?) ?? '').trim();
          expect(arabic.hasMatch(a), isTrue, reason: e['id'] as String);
          expect(u, isNotEmpty, reason: '${e['id']}: no Urdu for $a');
          expect(latin.hasMatch(u), isFalse, reason: u);
          expect(u == a, isFalse, reason: 'Urdu is the Arabic: $u');
          expect(s['us'], 'mdc', reason: e['id'] as String);
        }
      }
      expect(n, greaterThan(1000));
    });

    test('links point to existing texts and entries, never twice', () {
      final entryIds = entries.map((e) => e['id']).toSet();
      for (final e in entries) {
        final links = <int>[];
        for (final s in (e['steps'] as List).cast<Map<String, dynamic>>()) {
          if (s['link'] != null) {
            expect(
              index.containsKey(s['link']),
              isTrue,
              reason: '${s['link']}',
            );
            links.add(s['link'] as int);
          }
          if (s['entry'] != null) {
            expect(
              entryIds.contains(s['entry']),
              isTrue,
              reason: '${s['entry']}',
            );
            expect(s['entry'] == e['id'], isFalse);
          }
          if (s['surah'] != null) {
            expect(s['surah'], inInclusiveRange(1, 114));
          }
          // A step is exactly one kind.
          final kinds = [
            'a',
            'link',
            'surah',
            'entry',
          ].where((k) => s[k] != null).length;
          expect(kinds <= 1, isTrue, reason: '$s');
          if (kinds == 0) expect((s['i'] as String).trim(), isNotEmpty);
        }
        expect(links.toSet().length, links.length, reason: e['id'] as String);
        expect(e['ids'], links, reason: e['id'] as String);
      }
    });

    test('key a\'mal are in the right month', () {
      String? find(String slug) {
        for (final e in entries) {
          if ((e['source']['url'] as String).endsWith('/$slug')) {
            return '${e['month']}';
          }
        }
        return null;
      }

      expect(find('ashoor-amaal'), '1');
      expect(find('safar-day20'), '2');
      expect(find('rabi-awal-17'), '3');
      expect(find('rabi-sani'), '4');
      expect(find('jamadi-awal'), '5');
      expect(find('jamadi-sani-day20'), '6');
      expect(find('raghaib'), '7');
      expect(find('shaban-night15'), '8');
      expect(find('shabe-qadr'), '9');
      expect(find('shawal-day1'), '10');
      expect(find('zeeqad-day25'), '11');
      expect(find('zilhajj-day18'), '12');
    });

    test('existing dua texts stay unchanged (only additions)', () {
      expect(index.length, 418);
      final cols = _json('assets/duas/collections.json')['collections'] as List;
      expect(cols.length, 13);
    });
  });

  group('By Masoom', () {
    final data = _json('assets/data/masum_content.json');
    final items = (data['items'] as Map).cast<String, dynamic>();
    final ur = AppTranslations.urdu;

    test('14 Masumeen in order: Prophet, Lady Fatima, 12 Imams', () {
      expect(data['order'], MasumContent.order);
      expect(MasumContent.order.first, 'prophet');
      expect(MasumContent.order[1], 'fatima');
      expect(MasumContent.order.last, 'mahdi');
      expect(items.keys.toSet(), MasumContent.order.toSet());
      expect(MasumContent.masumeenOrder.values.toSet().length, 14);
    });

    test('every listing is an existing text with a basis (in Urdu too)', () {
      for (final k in MasumContent.order) {
        final list = (items[k] as List).cast<Map<String, dynamic>>();
        expect(list, isNotEmpty, reason: k);
        final seen = <String>{};
        for (final e in list) {
          expect(index.containsKey(e['id']), isTrue, reason: '$k ${e['id']}');
          expect(['ziyarat', 'narrated', 'about'], contains(e['relation']));
          final b = (e['basis'] as String).trim();
          expect(b, isNotEmpty);
          expect(ur[b], isNotNull, reason: 'no Urdu for basis: $b');
          if (e['basis_book'] != null) {
            expect(ur[e['basis_book']], isNotNull, reason: e['basis_book']);
          }
          expect(seen.add('${e['id']}/${e['relation']}'), isTrue);
        }
      }
    });

    test('Sahifa Sajjadiyya is listed under Imam al-Sajjad; known ziyarat', () {
      final sajjad = {
        for (final e in (items['sajjad'] as List)) (e as Map)['id'],
      };
      for (final e in index.values) {
        if (e['category'] == 'sahifa') expect(sajjad.contains(e['id']), isTrue);
      }
      bool has(String k, int id, String rel) => (items[k] as List).any(
        (e) => (e as Map)['id'] == id && e['relation'] == rel,
      );
      expect(has('husayn', 23, 'ziyarat'), isTrue); // Ziyarat Ashura
      expect(has('baqir', 23, 'narrated'), isTrue); // taught by al-Baqir
      expect(has('ali', 8, 'narrated'), isTrue); // Dua Kumayl
      expect(has('mahdi', 22, 'ziyarat'), isTrue); // Ziyarat Aal Yasin
      expect(has('fatima', 454, 'ziyarat'), isTrue);
      expect(has('rida', 432, 'ziyarat'), isTrue);
    });

    test('existing categories untouched', () {
      final cats = <String, int>{};
      for (final e in index.values) {
        cats[e['category'] as String] = (cats[e['category']] ?? 0) + 1;
      }
      expect(cats['sahifa'], 76);
      expect(cats['ziyarat'], 72);
    });
  });

  group('Adhan sounds and channels', () {
    test('bundled adhan files exist for notifications and preview', () {
      // v1.3.1: one copy in res/raw serves the notification channels and
      // the in-app preview (MainActivity "shia_companion/sound"); the
      // duplicate under assets/audio was removed to save space.
      for (final s in AlarmSounds.all.where((s) => s.bundled)) {
        final raw = File('android/app/src/main/res/raw/${s.rawName}.ogg');
        expect(raw.existsSync(), isTrue, reason: raw.path);
        expect(raw.readAsBytesSync().sublist(0, 4), utf8.encode('OggS'));
        expect(File('assets/audio/${s.rawName}.ogg').existsSync(), isFalse);
      }
      final activity = File(
        'android/app/src/main/kotlin/com/shiacompanion/shia_companion/MainActivity.kt',
      ).readAsStringSync();
      expect(activity, contains('"shia_companion/sound"'));
      expect(activity, contains('getIdentifier(name, "raw", packageName)'));
      final keep = File('android/app/src/main/res/raw/keep.xml')
          .readAsStringSync();
      expect(keep, contains('@raw/adhan_sobhdel'));
      expect(keep, contains('@raw/adhan_sobhdel_short'));
      final sources = File('assets/data/SOURCES.md').readAsStringSync();
      expect(sources, contains('CC BY-SA 4.0'));
      expect(sources, contains('Sobhdel'));
    });

    test('sound choice selects its channel; channel ids are unique', () {
      expect(
        NotificationService.channelForSound('adhan'),
        NotificationService.chPrayerAdhan,
      );
      expect(
        NotificationService.channelForSound('adhan_short'),
        NotificationService.chPrayerAdhanShort,
      );
      expect(
        NotificationService.channelForSound('unknown'),
        NotificationService.chPrayerDefault,
      );
      final ids = NotificationService.channelSpecs().map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final k in AlarmSounds.keys) {
        expect(ids, contains(NotificationService.customChannel(k)));
        expect(ids, contains(NotificationService.channelForSound(k)));
      }
      final adhan = NotificationService.specFor(
        NotificationService.chPrayerAdhan,
      );
      expect(adhan.sound.rawName, 'adhan_sobhdel');
      expect(
        NotificationService.specFor(NotificationService.chPrayerSilent)
            .sound
            .playSound,
        isFalse,
      );
    });

    test('adhan alarms plan on the adhan channel (master + per prayer)', () {
      final now = DateTime(2026, 3, 21, 13);
      final day = PrayerCalc.compute(DateTime(2026, 3, 21), 33.56, 73.01, 5);
      final items = AlarmPlanner.prayers(
        now: now,
        days: [day],
        enabled: {'Maghrib', 'Isha'},
        minutesBefore: 0,
        sound: 'adhan',
        title: (p) => p,
        body: (p) => p,
        beforeTitle: (p, m) => p,
      );
      expect(items.map((i) => i.title), ['Maghrib', 'Isha']);
      expect(
        items.every((i) => i.channel == NotificationService.chPrayerAdhan),
        isTrue,
      );
      expect(
        items.every((i) => i.id < NotificationService.customIdBase),
        isTrue,
      );
    });

    test('sound setting migration keeps saved and earlier choices', () {
      expect(PrayerService.soundFromPrefs('alarm', {'alarm_sound'}), 'alarm');
      expect(PrayerService.soundFromPrefs('silent', {}), 'silent');
      expect(PrayerService.soundFromPrefs('bogus', {}), 'default');
      // A user of an earlier version who never picked a sound keeps the
      // phone's notification sound.
      expect(PrayerService.soundFromPrefs(null, {'alarm_enabled'}), 'default');
      expect(
        PrayerService.soundFromPrefs(null, {'prayer_setup_done'}),
        'default',
      );
      // A new install starts with the adhan.
      expect(PrayerService.soundFromPrefs(null, {'app_language'}), 'adhan');
    });
  });

  group('Custom alarms (planner)', () {
    final now = DateTime(2026, 12, 7, 10, 0); // a Monday

    test('ids: own range, one per weekday, stable', () {
      expect(CustomAlarmPlanner.notificationId(1), 20010);
      expect(CustomAlarmPlanner.notificationId(1, 7), 20017);
      expect(CustomAlarmPlanner.notificationId(999, 7), 29997);
      final all = {
        for (var a = 1; a <= CustomAlarmPlanner.maxAlarms; a++)
          ...CustomAlarmPlanner.idsOf(a),
      };
      expect(all.length, CustomAlarmPlanner.maxAlarms * 8);
      expect(all.every((i) => i >= NotificationService.customIdBase), isTrue);
      expect(all.every((i) => i < NotificationService.customIdEnd), isTrue);
    });

    test('daily, chosen weekdays and once', () {
      final plan = CustomAlarmPlanner.plan(
        const [
          CustomAlarm(id: 1, title: 'a', hour: 9, minute: 0),
          CustomAlarm(
            id: 2,
            title: 'b',
            hour: 3,
            minute: 30,
            repeat: AlarmRepeat.weekdays,
            weekdays: {DateTime.thursday, DateTime.friday},
          ),
          CustomAlarm(
            id: 3,
            title: 'c',
            hour: 22,
            minute: 0,
            repeat: AlarmRepeat.once,
          ),
          CustomAlarm(id: 4, title: 'off', hour: 8, minute: 0, enabled: false),
        ],
        now: now,
        title: (a) => a.title,
        body: (a) => '',
      );
      final byId = {for (final p in plan) p.id: p};
      expect(byId.keys.toSet(), {20010, 20024, 20025, 20030});
      // 9:00 already passed today -> tomorrow, repeating daily.
      expect(byId[20010]!.when, DateTime(2026, 12, 8, 9, 0));
      expect(byId[20010]!.repeat, NotificationRepeat.daily);
      expect(byId[20024]!.when, DateTime(2026, 12, 10, 3, 30)); // Thursday
      expect(byId[20025]!.when, DateTime(2026, 12, 11, 3, 30)); // Friday
      expect(byId[20024]!.repeat, NotificationRepeat.weekly);
      expect(byId[20030]!.when, DateTime(2026, 12, 7, 22, 0));
      expect(byId[20030]!.repeat, NotificationRepeat.none);
      expect(
        byId[20010]!.channel,
        NotificationService.customChannel('adhan_short'),
      );
    });

    test('a once-alarm on a past date is not planned', () {
      final plan = CustomAlarmPlanner.plan(
        [
          CustomAlarm(
            id: 5,
            title: 'x',
            hour: 7,
            minute: 0,
            repeat: AlarmRepeat.once,
            date: DateTime(2026, 12, 7),
          ),
        ],
        now: now,
        title: (a) => a.title,
        body: (a) => '',
      );
      expect(plan, isEmpty);
    });

    test('next weekday occurrence, same day later and next week', () {
      expect(
        CustomAlarmPlanner.nextOn(now, 11, 0, DateTime.monday),
        DateTime(2026, 12, 7, 11, 0),
      );
      expect(
        CustomAlarmPlanner.nextOn(now, 9, 0, DateTime.monday),
        DateTime(2026, 12, 14, 9, 0),
      );
      expect(
        CustomAlarmPlanner.nextOn(now, 9, 0, DateTime.sunday),
        DateTime(2026, 12, 13, 9, 0),
      );
    });

    test('json round trip and next free id', () {
      final a = CustomAlarm(
        id: 7,
        title: 'تہجد',
        hour: 3,
        minute: 5,
        repeat: AlarmRepeat.weekdays,
        weekdays: const {1, 5},
        enabled: false,
        sound: 'alarm',
        date: DateTime(2026, 12, 9),
      );
      final b = CustomAlarm.fromJson(
        jsonDecode(jsonEncode(a.toJson())) as Map<String, dynamic>,
      );
      expect(b, a);
      expect(
        CustomAlarm.fromJson({'id': 1, 'sound': 'nope', 'hour': 30}).sound,
        'default',
      );
      expect(CustomAlarm.fromJson({'id': 1, 'hour': 30}).hour, 23);
      expect(
        CustomAlarmPlanner.nextId([
          a,
          const CustomAlarm(id: 1, title: '', hour: 0, minute: 0),
        ]),
        2,
      );
    });
  });

  group('Custom alarms (service, storage)', () {
    setUp(() async {
      Get.reset();
      Get.testMode = true;
      SharedPreferences.setMockInitialValues({
        // A v1.2.2 prayer setting must survive untouched.
        'alarm_prayers': ['Fajr', 'Maghrib'],
      });
      await Get.putAsync<SettingsService>(() => SettingsService().init());
    });

    test(
      'create, edit, enable/disable, delete persist under own key',
      () async {
        final svc = CustomAlarmService().init();
        final a = svc.draft();
        expect(a.id, 1);
        await svc.save(a.copyWith(title: 'Tahajjud', hour: 3, minute: 15));
        await svc.save(
          svc.draft().copyWith(
            title: 'Dua',
            hour: 21,
            minute: 0,
            repeat: AlarmRepeat.weekdays,
            weekdays: {5},
          ),
        );
        expect(svc.alarms.map((x) => x.title), ['Tahajjud', 'Dua']);
        expect(svc.alarms[1].id, 2);
        // Edit keeps the id.
        await svc.save(svc.alarms.first.copyWith(title: 'Night prayer'));
        expect(svc.alarms.first.id, 1);
        expect(svc.alarms.first.title, 'Night prayer');
        await svc.setEnabled(2, false);
        expect(svc.alarms[1].enabled, isFalse);
        expect(svc.plan().map((p) => p.id), [20010]);

        // A fresh service reads the same alarms back.
        final again = CustomAlarmService().init();
        expect(again.alarms.length, 2);
        expect(again.alarms[1].weekdays, {5});
        expect(again.alarms[1].enabled, isFalse);

        await again.delete(1);
        expect(again.alarms.map((x) => x.id), [2]);
        final prefs = Get.find<SettingsService>().prefs;
        final raw =
            jsonDecode(prefs.getString(CustomAlarmService.storageKey)!) as List;
        expect(raw.length, 1);
        expect(prefs.getStringList('alarm_prayers'), ['Fajr', 'Maghrib']);
      },
    );

    test('weekday repeat without days falls back to every day', () async {
      final svc = CustomAlarmService().init();
      await svc.save(
        svc.draft().copyWith(repeat: AlarmRepeat.weekdays, weekdays: {}),
      );
      expect(svc.alarms.single.repeat, AlarmRepeat.daily);
    });

    test('a once-alarm is pinned to its next date', () async {
      final svc = CustomAlarmService().init();
      await svc.save(svc.draft().copyWith(repeat: AlarmRepeat.once));
      expect(svc.alarms.single.date, isNotNull);
      expect(svc.plan().length, 1);
    });
  });

  group('Custom alarm screens', () {
    testWidgets('add, toggle and delete an alarm from the UI', (t) async {
      mockPlatform();
      await t.runAsync(() => bootAll(lang: 'en'));
      await t.pumpWidget(probeApp());
      await settleFor(t);
      await openRoute(t, AppRoutes.alarms);
      expect(find.text('Add alarm'.tr), findsWidgets);
      await t.tap(find.byType(FloatingActionButton));
      await settleFor(t);
      expect(find.text('New alarm'.tr), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Tahajjud');
      await t.tap(find.text('Days'.tr));
      await settleFor(t, frames: 4);
      expect(find.byType(FilterChip), findsNWidgets(7));
      await t.tap(find.text('Save'.tr));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await settleFor(t);
      final svc = customAlarms();
      expect(svc.alarms.single.title, 'Tahajjud');
      expect(svc.alarms.single.repeat, AlarmRepeat.weekdays);
      expect(find.text('Tahajjud'), findsOneWidget);
      await t.tap(find.byType(Switch).first);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await settleFor(t, frames: 4);
      expect(svc.alarms.single.enabled, isFalse);
      await t.tap(find.text('Tahajjud'));
      await settleFor(t);
      await t.tap(find.byTooltip('Delete'.tr));
      await settleFor(t);
      expect(find.text('Delete this alarm?'.tr), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Delete'.tr));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await settleFor(t);
      expect(svc.alarms, isEmpty);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('a\'mal month and entry, and By Masoom open', (t) async {
      mockPlatform();
      await t.runAsync(() => bootAll(lang: 'en'));
      await t.pumpWidget(probeApp());
      await settleFor(t);
      await openRoute(t, AppRoutes.amal);
      // All 12 months are listed, but the list is lazy: at the test surface
      // only the first months are laid out, so scroll down to Rajab (7th).
      expect(find.text('Muharram'.tr), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Rajab'.tr),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Rajab'.tr), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Dhu al-Hijjah'.tr),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dhu al-Hijjah'.tr), findsOneWidget);
      await openRoute(t, AppRoutes.amalMonth, 4);
      expect(find.textContaining('Rabi al-Thani'), findsWidgets);
      await openRoute(t, AppRoutes.amalEntry, 'amal.04.rabi-sani');
      expect(find.text('In short'.tr), findsOneWidget);
      expect(find.textContaining('mafatih.duas.co/rabi-sani'), findsOneWidget);
      await openRoute(t, AppRoutes.byMasum);
      expect(find.text('By Masoom'.tr), findsNothing);
      expect(find.textContaining('Imam Husayn'), findsWidgets);
      // Open Imam Husayn's texts the way a user does: tap the tile (the
      // same route again, pushed with preventDuplicates: false).
      await t.tap(find.textContaining('Imam Husayn').first);
      await settleFor(t, frames: 16);
      expect(find.text('Ziyarat'.tr), findsWidgets);
      expect(find.text('Ziarat Ashura'), findsWidgets);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  });
}
