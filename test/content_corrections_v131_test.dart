import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// v1.3.1: every objective Arabic correction from the content audit
/// (test/fixtures/content_corrections_v131.json, applied with
/// tool/content/apply_corrections_v131.py) is in the data: the corrected
/// text is present in its row and the faulty text is gone. Missing-passage
/// insertions are documented findings, not applied: their records keep
/// their row count.
void main() {
  final spec =
      jsonDecode(
            File(
              'test/fixtures/content_corrections_v131.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final items = (spec['corrections'] as List).cast<Map<String, dynamic>>();
  final replacements = items
      .where((c) => c['operation'] == 'replace_substring')
      .toList();
  final insertions = items
      .where((c) => c['operation'] == 'insert_rows_after')
      .toList();

  test('30 corrections and 4 insertions are listed', () {
    expect(replacements.length, 30);
    expect(insertions.length, 4);
  });

  for (var n = 0; n < replacements.length; n++) {
    final c = replacements[n];
    test('correction #$n ${c['dua_name']} ${c['json_path']}', () {
      final m = RegExp(
        r'^\$\.rows\[(\d+)\]\.(\w+)$',
      ).firstMatch(c['json_path'] as String)!;
      final rows =
          (jsonDecode(File(c['file'] as String).readAsStringSync())['rows']
                  as List)
              .cast<Map<String, dynamic>>();
      final text = rows[int.parse(m.group(1)!)][m.group(2)!] as String;
      expect(text, contains(c['new_text'] as String));
      expect(text.contains(c['old_text'] as String), isFalse);
      // Rows with a single correction equal the audited line exactly.
      final sameRow = replacements
          .where((o) => o['file'] == c['file'] && o['json_path'] == c['json_path'])
          .length;
      if (sameRow == 1) expect(text, c['new_full_line']);
    });
  }

  test('missing passages are not inserted (no translation-pending state '
      'exists in the data)', () {
    final index =
        (jsonDecode(File('assets/duas/index.json').readAsStringSync())
                as Map<String, dynamic>)['items']
            as List;
    for (final c in insertions) {
      final e = index.firstWhere((x) => x['id'] == c['dua_id']);
      final rows =
          (jsonDecode(File(c['file'] as String).readAsStringSync())['rows']
                  as List)
              .where((r) => ((r['a'] as String?) ?? '').trim().isNotEmpty)
              .length;
      expect('$rows/$rows', e['ur_rows'], reason: '${c['dua_name']}');
    }
  });
}
