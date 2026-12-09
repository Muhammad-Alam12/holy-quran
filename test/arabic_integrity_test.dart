import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// The localisation work must never change a recited Arabic text. Same
/// walk as tool/l10n/arabic_hashes.py; the baseline was recorded before
/// any Urdu/RTL change (34,360 fields).
const _arabicKeys = {'a', 'name_ar', 'ta', 'text', 'i_ar', 'opening'};

void _walk(Object? o, String path, List<String> out, String? key) {
  if (o is Map) {
    o.forEach((k, v) => _walk(v, '$path.$k', out, k as String));
  } else if (o is List) {
    for (var i = 0; i < o.length; i++) {
      _walk(o[i], '$path[$i]', out, key);
    }
  } else if (o is String) {
    final arabic =
        _arabicKeys.contains(key) ||
        (key == 'name' && path.contains('/quran/')) ||
        (key == 'i' && path.contains('kafi'));
    if (arabic) out.add('$path\t$o');
  }
}

void main() {
  test('Arabic Quran/dua/ziyarat/hadith text is byte-identical', () {
    final base = jsonDecode(
      File('test/fixtures/arabic_hashes_baseline.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final files =
        Directory('assets')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    final now = <String, Map<String, Object>>{};
    var total = 0;
    for (final f in files) {
      final rows = <String>[];
      _walk(jsonDecode(f.readAsStringSync()), '', rows, null);
      if (rows.isEmpty) continue;
      final rel = f.path.substring('assets/'.length);
      now[rel] = {
        'fields': rows.length,
        'sha256': sha256.convert(utf8.encode(rows.join('\n'))).toString(),
      };
      total += rows.length;
    }
    // v1.3.0 adds new files only (listed with their own hashes in
    // arabic_hashes_v130_additions.json); every baseline file must stay
    // byte-identical in its Arabic, and no other file may appear.
    final added = jsonDecode(
      File('test/fixtures/arabic_hashes_v130_additions.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final want = (base['files'] as Map).cast<String, dynamic>();
    final extra = (added['files'] as Map).cast<String, dynamic>();
    // v1.3.1 changes the Arabic of 16 baseline files on purpose: the 30
    // objective corrections of the content audit (asserted one by one in
    // test/content_corrections_v131_test.dart). Their new hashes replace
    // the baseline ones; field counts stay the same.
    final changed =
        (jsonDecode(
              File('test/fixtures/arabic_hashes_v131_changes.json')
                  .readAsStringSync(),
            ) as Map<String, dynamic>)['files']
            as Map<String, dynamic>;
    expect(changed.keys.every(want.containsKey), isTrue);
    for (final e in changed.entries) {
      expect(want[e.key]['sha256'], e.value['baseline_sha256'], reason: e.key);
      want[e.key] = e.value;
    }
    expect(want.keys.toSet().intersection(extra.keys.toSet()), isEmpty);
    expect(now.keys.toSet(), {...want.keys, ...extra.keys});
    expect(total, (base['fields'] as int) + (added['fields'] as int));
    for (final k in want.keys) {
      expect(now[k]!['sha256'], want[k]['sha256'], reason: k);
      expect(now[k]!['fields'], want[k]['fields'], reason: k);
    }
    for (final k in extra.keys) {
      expect(now[k]!['sha256'], extra[k]['sha256'], reason: k);
      expect(now[k]!['fields'], extra[k]['fields'], reason: k);
    }
  });
}
