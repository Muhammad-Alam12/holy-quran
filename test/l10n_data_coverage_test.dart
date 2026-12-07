import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/i18n/app_translations.dart';
import 'package:shia_companion/features/duas/data/dua_models.dart';
import 'package:shia_companion/features/prayer/cities.dart';

import 'support/l10n_probe.dart';

/// Every English text that the bundled data shows in the UI (dua titles,
/// source details, rubrics, calendar events, biographies, cities) has an
/// Urdu entry in the single translation table, and that entry has no
/// English left in it (URLs and site names are references, not text).
void main() {
  final ur = AppTranslations.urdu;
  final latin = RegExp(r'[A-Za-z][A-Za-z0-9]+');
  final missing = <String>[];
  final english = <String>[];

  void check(String kind, Object? v) {
    if (v == null) return;
    final t = '$v'.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.isEmpty || !latin.hasMatch(t)) return;
    final u = ur[t] ?? ur['$v'.trim()];
    if (u == null) {
      missing.add('$kind: $t');
    } else if (latinLeaks([u]).isNotEmpty) {
      english.add('$kind: $u');
    }
  }

  test('all data text shown in the UI has Urdu', () {
    final idx =
        jsonDecode(File('assets/duas/index.json').readAsStringSync()) as Map;
    for (final d in (idx['items'] as List).cast<Map>()) {
      check('dua', d['name']);
      final m = (d['meta'] as Map?) ?? const {};
      for (final k in ['attributed_to', 'occasion', 'source_book', 'note']) {
        check('meta.$k', m[k]);
      }
    }
    for (final f in Directory('assets/duas/texts').listSync()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final j = jsonDecode(f.readAsStringSync()) as Map;
      for (final r in (j['rows'] as List).cast<Map>()) {
        check('heading', r['h']);
        check('instruction', r['i']);
      }
    }
    final events =
        jsonDecode(File('assets/data/shia_events.json').readAsStringSync())
            as List;
    for (final e in events.cast<Map>()) {
      for (final k in ['title_en', 'explanation', 'disputed']) {
        check('event.$k', e[k]);
      }
      for (final r in (e['recommended'] as List? ?? const [])) {
        check('event.recommended', r);
      }
    }
    final masumeen =
        jsonDecode(File('assets/data/masumeen.json').readAsStringSync())
            as List;
    for (final m in masumeen.cast<Map>()) {
      for (final k in [
        'name_en',
        'title_en',
        'kunya',
        'father',
        'mother',
        'birth_hijri',
        'birth_place',
        'death_hijri',
        'burial_place',
        'summary_en',
        'notes',
      ]) {
        check('masum.$k', m[k]);
      }
    }
    for (final n in DuaMeta.masumNames.values) {
      check('masumName', n);
    }
    for (final c in Cities.all) {
      expect(latin.hasMatch(c.urdu), isFalse, reason: c.name);
      check('country', c.country);
    }
    expect(missing, isEmpty, reason: 'No Urdu for:\n${missing.join('\n')}');
    expect(english, isEmpty, reason: 'English in Urdu:\n${english.join('\n')}');
  });
}
