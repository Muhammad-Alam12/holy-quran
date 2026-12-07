import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// One check per dua / ziyarat record: every recited Arabic line has its own
/// Urdu line (line-by-line mapping), the Urdu is Urdu script (no English
/// shows in Urdu mode), and the index agrees with the text file.
void main() {
  final index =
      (jsonDecode(File('assets/duas/index.json').readAsStringSync())['items']
              as List)
          .cast<Map<String, dynamic>>();
  final latin = RegExp(r'[A-Za-z]');
  final arabicScript = RegExp(r'[\u0600-\u06FF]');
  const sources = {'mdc', 'fzic', 'quran', 'hark', 'duas.pro'};

  test('index lists 418 texts with unique ids and a file each', () {
    expect(index.length, 418);
    final ids = index.map((e) => e['id']).toSet();
    expect(ids.length, index.length);
    for (final e in index) {
      expect(File('assets/duas/texts/${e['id']}.json').existsSync(), isTrue);
    }
  });

  group('every record', () {
    for (final e in index) {
      final id = e['id'] as int;
      test('#$id ${e['name']}', () {
        final t = jsonDecode(
          File('assets/duas/texts/$id.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        expect(t['id'], id);
        final rows = (t['rows'] as List).cast<Map<String, dynamic>>();
        final recited = rows.where(
          (r) => ((r['a'] as String?) ?? '').trim().isNotEmpty,
        );
        expect(recited, isNotEmpty);
        var n = 0;
        for (final r in recited) {
          n++;
          final u = ((r['u'] as String?) ?? '').trim();
          expect(u, isNotEmpty, reason: 'no Urdu: ${r['a']}');
          expect(latin.hasMatch(u), isFalse, reason: 'Latin in Urdu: $u');
          expect(arabicScript.hasMatch(u), isTrue, reason: u);
          expect(
            u == (r['a'] as String).trim(),
            isFalse,
            reason: 'Urdu is a copy of the Arabic: $u',
          );
          expect(sources.contains(r['us']), isTrue, reason: '${r['us']}');
        }
        expect(e['ur_rows'], '$n/$n');
        expect(e['ur_status'], isNot(anyOf('partial', 'needs_review')));
        if (e['ur_status'] == 'verified') {
          expect(
            recited.every((r) => r['us'] != 'hark' && r['us'] != 'duas.pro'),
            isTrue,
          );
        }
      });
    }
  });

  test('Arafah tasbihat: tahmid, tahlil and takbir sections use their own '
      'masdar (Mafatih al-Jinan)', () {
    final id = index.firstWhere((e) => e['name'] == 'Arafah Tasbeehat')['id'];
    final rows =
        (jsonDecode(
                  File('assets/duas/texts/$id.json').readAsStringSync(),
                )['rows']
                as List)
            .cast<Map<String, dynamic>>();
    final a = rows.map((r) => (r['a'] as String?) ?? '').toList();
    expect(a.where((x) => x.contains('حَمْدَ الْحَامِدِيْنَ')).length, 4);
    expect(a.where((x) => x.contains('تَهْلِيلَ الْمُهَلِّلِيْنَ')).length, 4);
    expect(a.where((x) => x.contains('تَكْبِيرَ الْمُكَبِّرِيْنَ')).length, 4);
    expect(a.where((x) => x.contains('تَسْبِيحَ الْمُسَبِّحِيْنَ')).length, 4);
  });
}
