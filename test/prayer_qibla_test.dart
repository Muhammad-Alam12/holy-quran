import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/services/notification_service.dart';
import 'package:shia_companion/core/utils/prayer_calc.dart';
import 'package:shia_companion/features/prayer/cities.dart';
import 'package:shia_companion/features/prayer/prayer_service.dart';

int mins(DateTime t) => t.hour * 60 + t.minute;

void main() {
  group('Qibla bearing', () {
    test('Rawalpindi is about 256 degrees', () {
      // Great-circle bearing; Islamabad/Rawalpindi published values are
      // ~255.9-256.1 degrees (the brief's 258-259 is not reproducible).
      final b = PrayerCalc.qiblaBearing(33.5651, 73.0169);
      expect(b, closeTo(256.1, 0.6));
    });
    test('London is about 119 degrees', () {
      expect(PrayerCalc.qiblaBearing(51.5074, -0.1278), closeTo(119.0, 0.6));
    });
    test('New York is about 58 degrees', () {
      expect(PrayerCalc.qiblaBearing(40.7128, -74.0060), closeTo(58.5, 0.8));
    });
    test('Karachi and Najaf point the right way', () {
      // Karachi: west-south-west; Najaf: south-south-west.
      expect(
        PrayerCalc.qiblaBearing(24.8607, 67.0011),
        inInclusiveRange(265, 270),
      );
      expect(
        PrayerCalc.qiblaBearing(32.0003, 44.3354),
        inInclusiveRange(195, 205),
      );
    });
    test('distance from Rawalpindi to the Kaaba is about 3,500 km', () {
      expect(
        PrayerCalc.distanceToKaaba(33.5651, 73.0169),
        inInclusiveRange(3400, 3700),
      );
    });
  });

  group('Prayer times (Jafari) for several cities', () {
    void inOrder(Map<String, DateTime?> t) {
      const order = [
        'Fajr',
        'Sunrise',
        'Dhuhr',
        'Asr',
        'Sunset',
        'Maghrib',
        'Isha',
      ];
      for (var i = 1; i < order.length; i++) {
        // Maghrib may equal sunset (Sunni methods).
        expect(
          !t[order[i]]!.isBefore(t[order[i - 1]]!),
          isTrue,
          reason: order[i],
        );
      }
    }

    test('Rawalpindi, 21 March 2026 (PKT, UTC+5)', () {
      final t = PrayerCalc.compute(DateTime(2026, 3, 21), 33.5651, 73.0169, 5);
      inOrder(t);
      expect(mins(t['Dhuhr']!), inInclusiveRange(12 * 60 + 11, 12 * 60 + 18));
      expect(mins(t['Sunrise']!), inInclusiveRange(6 * 60 + 6, 6 * 60 + 16));
      expect(mins(t['Sunset']!), inInclusiveRange(18 * 60 + 16, 18 * 60 + 26));
      // Shia Maghrib: after the eastern redness, ~15-20 min after sunset.
      final gap = t['Maghrib']!.difference(t['Sunset']!).inMinutes;
      expect(gap, inInclusiveRange(12, 24));
      // Jafari midnight is between sunset and the next Fajr.
      expect(t['Midnight']!.isAfter(t['Isha']!), isTrue);
    });

    test('London, 21 June 2026 (BST, UTC+1)', () {
      final t = PrayerCalc.compute(DateTime(2026, 6, 21), 51.5074, -0.1278, 1);
      inOrder(t);
      expect(mins(t['Sunrise']!), inInclusiveRange(4 * 60 + 39, 4 * 60 + 48));
      expect(mins(t['Dhuhr']!), inInclusiveRange(13 * 60 + 0, 13 * 60 + 5));
      // The sun never reaches 16 degrees below: high-latitude rule gives a
      // Fajr before sunrise instead of none.
      expect(t['Fajr'], isNotNull);
      final before = t['Sunrise']!.difference(t['Fajr']!).inMinutes;
      expect(before, inInclusiveRange(60, 150));
    });

    test('New York, 1 July 2026 (EDT, UTC-4)', () {
      final t = PrayerCalc.compute(DateTime(2026, 7, 1), 40.7128, -74.0060, -4);
      inOrder(t);
      expect(mins(t['Dhuhr']!), inInclusiveRange(12 * 60 + 55, 13 * 60 + 1));
    });

    test('Karachi method puts Maghrib at sunset; offsets apply', () {
      final base = PrayerCalc.compute(
        DateTime(2026, 3, 21),
        24.86,
        67.0,
        5,
        method: PrayerMethod.karachi,
      );
      expect(base['Maghrib'], base['Sunset']);
      final adj = PrayerCalc.compute(
        DateTime(2026, 3, 21),
        24.86,
        67.0,
        5,
        method: PrayerMethod.karachi,
        offsets: const {'Fajr': 3},
      );
      expect(adj['Fajr']!.difference(base['Fajr']!).inMinutes, 3);
    });

    test('computeLocal equals the UTC calculation (DST-safe)', () {
      final day = DateTime(2026, 3, 29);
      final utc = PrayerCalc.compute(day, 51.5, -0.12, 0);
      final local = PrayerCalc.computeLocal(day, 51.5, -0.12);
      for (final k in PrayerCalc.names) {
        final u = utc[k]!;
        final asUtc = DateTime.utc(u.year, u.month, u.day, u.hour, u.minute);
        expect(local[k]!.toUtc(), asUtc, reason: k);
      }
    });

    test('every method gives ordered times in Rawalpindi', () {
      for (final m in PrayerMethod.all) {
        final t = PrayerCalc.compute(
          DateTime(2026, 12, 1),
          33.5651,
          73.0169,
          5,
          method: m,
        );
        inOrder(t);
      }
    });
  });

  test('nearest built-in city', () {
    expect(
      Cities.nearest(33.60, 73.05)?.name,
      anyOf('Rawalpindi', 'Islamabad'),
    );
    expect(Cities.nearest(0, -150), isNull);
  });

  group('Alarm planner', () {
    final now = DateTime(2026, 3, 21, 13, 0);
    final day1 = PrayerCalc.compute(DateTime(2026, 3, 21), 33.56, 73.01, 5);
    final day2 = PrayerCalc.compute(DateTime(2026, 3, 22), 33.56, 73.01, 5);

    List<PlannedNotification> plan(
      Set<String> on,
      int before, [
      String sound = 'default',
    ]) => AlarmPlanner.prayers(
      now: now,
      days: [day1, day2],
      enabled: on,
      minutesBefore: before,
      sound: sound,
      title: (p) => 'T $p',
      body: (p) => 'B $p',
      beforeTitle: (p, m) => 'P $p $m',
    );

    test('only future, enabled prayers; unique ids', () {
      final items = plan({...PrayerCalc.obligatory}, 0);
      // Day 1 after 13:00: Asr, Maghrib, Isha; day 2: all five.
      expect(items.length, 8);
      expect(items.every((i) => i.when.isAfter(now)), isTrue);
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(items.first.title, 'T Asr');
    });

    test('per-prayer toggles and reminders before', () {
      final items = plan({'Fajr', 'Maghrib'}, 10);
      expect(items.where((i) => i.title.startsWith('T ')).length, 3);
      final pre = items.where((i) => i.title.startsWith('P ')).toList();
      expect(pre.length, 3);
      expect(
        pre.every((p) => p.channel == NotificationService.chPrayerBefore),
        isTrue,
      );
      final maghrib = items.firstWhere((i) => i.title == 'T Maghrib');
      final preM = items.firstWhere((i) => i.title == 'P Maghrib 10');
      expect(maghrib.when.difference(preM.when).inMinutes, 10);
    });

    test('sound choice selects the channel', () {
      expect(
        plan({'Isha'}, 0, 'alarm').first.channel,
        NotificationService.chPrayerAlarm,
      );
      expect(
        plan({'Isha'}, 0, 'silent').first.channel,
        NotificationService.chPrayerSilent,
      );
    });
  });
}
