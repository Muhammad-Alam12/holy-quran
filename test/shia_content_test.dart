import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/utils/prayer_calc.dart';
import 'package:shia_companion/features/duas/data/dua_models.dart';

/// Integrity checks for the bundled Shia content and calculations.
void main() {
  group('Dua library', () {
    final index =
        (jsonDecode(File('assets/duas/index.json').readAsStringSync())
                as Map<String, dynamic>)['items']
            as List;
    final infos = index
        .map((e) => DuaInfo.fromJson(e as Map<String, dynamic>))
        .toList();

    test('index has every text and every text parses', () {
      expect(infos.length, greaterThanOrEqualTo(390));
      final keys = DuaCategory.all.map((c) => c.key).toSet();
      for (final d in infos) {
        expect(keys.contains(d.category), isTrue, reason: d.name);
        final f = File('assets/duas/texts/${d.id}.json');
        expect(f.existsSync(), isTrue, reason: 'missing ${d.id}');
        final t = DuaText.fromJson(jsonDecode(f.readAsStringSync()));
        expect(t.id, d.id);
        expect(t.lines.length, d.lines);
        expect(
          t.lines.where((l) => l.isRecited),
          isNotEmpty,
          reason: 'no Arabic in ${d.name}',
        );
      }
    });

    test('key texts carry Urdu', () {
      for (final n in [
        'Dua Kumayl',
        'Ziarat Ashura',
        'Dua Tawassul',
        'Ziarat Ale Yasin',
        'Ziarat Waritha',
        'Dua Nudba',
      ]) {
        final d = infos.firstWhere((x) => x.name == n);
        expect(d.hasUrdu, isTrue, reason: n);
        final t = DuaText.fromJson(
          jsonDecode(File('assets/duas/texts/${d.id}.json').readAsStringSync()),
        );
        final recited = t.lines.where((l) => l.isRecited).toList();
        final withUrdu = recited.where((l) => l.urdu != null).length;
        expect(withUrdu / recited.length, greaterThan(0.9), reason: n);
      }
    });

    test('key texts are present', () {
      final names = infos.map((d) => d.name.toLowerCase()).toList();
      for (final n in [
        'dua kumayl',
        'dua tawassul',
        'dua nudba',
        'ziarat ashura',
        'ziarat waritha',
        'ziarat ameenullah',
        'ziarat arbaeen',
        'ziarat ale yasin',
        'dua jawshan kabeer',
        'dua abu hamza thumali',
        'dua makarimul akhlaq',
      ]) {
        expect(names.any((x) => x.contains(n)), isTrue, reason: n);
      }
    });

    test('every text carries a source and an Urdu status', () {
      const statuses = {
        'verified',
        'complete',
        'mixed',
        'partial',
        'unverified',
        'needs_review',
      };
      const rowSources = {'mdc', 'fzic', 'quran', 'hark', 'duas.pro'};
      for (final e in index.cast<Map<String, dynamic>>()) {
        final name = e['name'] as String;
        expect(
          (e['src_ref'] as String?)?.isNotEmpty ?? false,
          isTrue,
          reason: name,
        );
        final status = e['ur_status'] as String;
        expect(statuses.contains(status), isTrue, reason: name);
        final rows =
            (jsonDecode(
                      File('assets/duas/texts/${e['id']}.json')
                          .readAsStringSync(),
                    )['rows']
                    as List)
                .cast<Map<String, dynamic>>()
                .where((r) => r['a'] != null)
                .toList();
        final withUrdu = rows.where((r) => r['u'] != null).toList();
        for (final r in rows) {
          expect(
            (r['e'] as String?)?.isNotEmpty ?? false,
            isTrue,
            reason: 'English missing in $name',
          );
        }
        for (final r in withUrdu) {
          expect(rowSources.contains(r['us']), isTrue, reason: name);
        }
        if (status == 'verified' ||
            status == 'complete' ||
            status == 'mixed' ||
            status == 'unverified') {
          expect(withUrdu.length, rows.length, reason: name);
        }
        if (status == 'verified') {
          expect(
            withUrdu.every((r) => r['us'] != 'duas.pro' && r['us'] != 'hark'),
            isTrue,
            reason: name,
          );
        }
        if (status == 'needs_review') {
          expect(withUrdu, isEmpty, reason: name);
        }
      }
    });

    test('most texts carry published Urdu', () {
      final verified = infos.where((d) => d.urStatus == 'verified').length;
      final none = infos.where((d) => !d.hasUrdu).length;
      expect(verified, greaterThanOrEqualTo(180));
      expect(none, lessThanOrEqualTo(30));
      for (final n in [
        'Ziarat of the Imams of Baqi',
        'Ziarat Rajabiyya',
        'Salawat Zarrab Isfahani',
      ]) {
        final d = infos.firstWhere((x) => x.name == n);
        expect(d.urStatus, 'verified', reason: n);
        expect(d.urduNote, isNotNull, reason: n);
      }
    });

    test('Dua Kumayl opens with its known first line', () {
      final id = infos.firstWhere((d) => d.name == 'Dua Kumayl').id;
      final t = DuaText.fromJson(
        jsonDecode(File('assets/duas/texts/$id.json').readAsStringSync()),
      );
      expect(
        t.lines.take(4).any((l) => (l.arabic ?? '').contains('بِرَحْمَتِكَ')),
        isTrue,
      );
      // Urdu sits under the Arabic.
      expect(t.hasUrdu, isTrue);
      expect(t.lines.length, greaterThan(200));
    });
  });

  group('Masumeen and calendar data', () {
    test('14 Masumeen in order with sources', () {
      final list = jsonDecode(
        File('assets/data/masumeen.json').readAsStringSync(),
      ) as List;
      expect(list.length, 14);
      for (var i = 0; i < 14; i++) {
        final m = list[i] as Map<String, dynamic>;
        expect(m['order'], i + 1);
        expect((m['source_url'] as String).startsWith('http'), isTrue);
      }
    });

    test('events have valid Hijri dates and core occasions', () {
      final list = jsonDecode(
        File('assets/data/shia_events.json').readAsStringSync(),
      ) as List;
      for (final e in list.cast<Map<String, dynamic>>()) {
        expect(e['month'], inInclusiveRange(1, 12));
        expect(e['day'], inInclusiveRange(1, 30));
        expect([
          'birth',
          'martyrdom',
          'eid',
          'occasion',
          'night',
        ], contains(e['type']));
      }
      bool has(int m, int d) =>
          list.any((e) => e['month'] == m && e['day'] == d);
      expect(has(1, 10), isTrue); // Ashura
      expect(has(2, 20), isTrue); // Arbaeen
      expect(has(12, 18), isTrue); // Ghadir
      expect(has(7, 13), isTrue); // Imam Ali birth
      expect(has(8, 15), isTrue); // 15 Sha'ban
    });
  });

  group('Prayer calculation (Jafari)', () {
    test('times are in order for Chicago', () {
      final t = PrayerCalc.compute(DateTime(2026, 6, 21), 41.88, -87.63, -5);
      final order = [
        'Fajr',
        'Sunrise',
        'Dhuhr',
        'Asr',
        'Sunset',
        'Maghrib',
        'Isha',
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          t[order[i]]!.isAfter(t[order[i - 1]]!),
          isTrue,
          reason: order[i],
        );
      }
      // Solar noon in Chicago (CDT) on the solstice is about 12:52.
      final dhuhr = t['Dhuhr']!;
      expect(dhuhr.hour * 60 + dhuhr.minute, inInclusiveRange(770, 776));
      // Sunrise about 5:15 CDT.
      final sr = t['Sunrise']!;
      expect(sr.hour * 60 + sr.minute, inInclusiveRange(311, 319));
    });

    test('Qibla bearing from Chicago is about 48.6 degrees', () {
      expect(PrayerCalc.qiblaBearing(41.88, -87.63), closeTo(48.6, 0.6));
    });
  });

  group('Library', () {
    test('Nahj al-Balagha has sermons, letters and sayings', () {
      final j = jsonDecode(File('assets/library/nahj.json').readAsStringSync());
      final parts = j['parts'] as List;
      expect(parts.length, 3);
      expect((parts[0]['items'] as List).length, greaterThan(200));
      expect((parts[1]['items'] as List).length, greaterThan(70));
      expect((parts[2]['items'] as List).length, greaterThan(400));
      // Numbering follows the standard (Subhi Salih / thaqalayn.net) order:
      // item n matches the source number in its paragraph URLs, items are
      // sorted, and Sermon 1 is the creation sermon.
      for (final part in parts) {
        var prev = 0;
        for (final it in part['items'] as List) {
          final n = it['n'] as int;
          expect(n, greaterThan(prev));
          prev = n;
          for (final p in it['p'] as List) {
            final url = p['url'] as String?;
            if (url == null) continue;
            final m = RegExp(r'/hadith/32/\d/(\d+)/').firstMatch(url);
            expect(int.parse(m!.group(1)!), n, reason: url);
          }
        }
      }
      final s1 = (parts[0]['items'] as List).first;
      expect(s1['n'], 1);
      expect(
        (s1['p'] as List).any(
          (p) => (p['a'] as String).contains('لاَ يَبْلُغُ مِدْحَتَهُ'),
        ),
        isTrue,
      );
    });

    test('Nahj al-Balagha translations are labelled by provenance', () {
      final j = jsonDecode(File('assets/library/nahj.json').readAsStringSync());
      var humanUrdu = 0, humanEnglish = 0, paras = 0;
      for (final part in j['parts'] as List) {
        for (final it in part['items'] as List) {
          for (final p in (it['p'] as List).cast<Map<String, dynamic>>()) {
            paras++;
            if (p['u'] != null) {
              expect(['h', 'ai'], contains(p['us']));
              if (p['us'] == 'h') {
                humanUrdu++;
                expect((p['ut'] as String).isNotEmpty, isTrue);
              }
            }
            if (p['es'] == 'h') {
              humanEnglish++;
              expect((p['et'] as String).isNotEmpty, isTrue);
            }
          }
        }
      }
      expect(humanEnglish / paras, greaterThan(0.95));
      expect(humanUrdu / paras, greaterThan(0.9));
    });

    test('Al-Kafi entries all have Arabic, human English and a reference', () {
      final j = jsonDecode(File('assets/library/kafi.json').readAsStringSync());
      var n = 0;
      for (final v in j['volumes'] as List) {
        for (final c in v['chapters'] as List) {
          for (final h in c['h'] as List) {
            expect((h['a'] as String).isNotEmpty, isTrue);
            expect((h['e'] as String).isNotEmpty, isTrue);
            expect([
              'HubeAli.com',
              'Shaykh Muhammad Sarwar',
            ], contains(h['tr']));
            expect((h['e'] as String).contains('<sup>'), isFalse);
            n++;
          }
        }
      }
      expect(n, j['count']);
    });
  });
}
