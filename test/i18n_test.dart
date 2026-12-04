import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_companion/core/constants/quran_languages.dart';
import 'package:shia_companion/core/i18n/urdu_strings.dart';
import 'package:shia_companion/core/utils/hijri_utils.dart';
import 'package:shia_companion/core/utils/prayer_calc.dart';
import 'package:shia_companion/features/duas/data/dua_models.dart';
import 'package:shia_companion/features/duas/presentation/widgets/dua_line_view.dart';
import 'package:shia_companion/features/prayer/cities.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_controller.dart';

/// Every English UI string passed to `.tr` / `.trParams` in lib/.
Set<String> sourceKeys() {
  final rx = RegExp(
    r"""(?:'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)")\s*\.tr(?:Params)?\b""",
  );
  final keys = <String>{};
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart')) continue;
    if (f.path.contains(
      '${Platform.pathSeparator}i18n${Platform.pathSeparator}',
    )) {
      continue;
    }
    for (final m in rx.allMatches(f.readAsStringSync())) {
      final k = (m.group(1) ?? m.group(2)!)
          .replaceAll(r"\'", "'")
          .replaceAll(r'\"', '"');
      // Interpolated keys are covered by dynamicKeys().
      if (!k.contains(r'$')) keys.add(k);
    }
  }
  return keys;
}

/// Strings translated at run time from data/constants.
Set<String> dynamicKeys() => {
  'AM',
  'PM',
  ...PrayerCalc.names,
  for (final m in PrayerMethod.all) m.name,
  for (final g in DuaSections.groups) g.$1,
  'More',
  for (final c in DuaCategory.all) ...[c.title, c.subtitle],
  for (final p in TasbeehPresets.builtIn) ...[p.name, ?p.note],
  for (final c in Cities.all) c.country,
  ...HijriUtils.monthNames,
  'Urdu: partly reviewed',
  'Urdu: machine translation, needs review',
  'Urdu: some lines unattributed, needs review',
  'Urdu: some lines not translated yet',
  'Urdu: unattributed translation, needs review',
  'Urdu: not available yet',
  DuaLineView.urduFallbackNote,
  'Sermons',
  'Letters',
  'Sayings',
  for (final l in QuranLanguages.all) 'language.${l.code}',
};

void main() {
  test('every English UI string has an Urdu translation', () {
    final keys = {...sourceKeys(), ...dynamicKeys()};
    expect(keys.length, greaterThan(300));
    final missing = keys.where((k) => !urduStrings.containsKey(k)).toList();
    expect(missing, isEmpty, reason: 'Missing Urdu for: $missing');
  });

  test('Urdu values are non-empty and keep every @placeholder', () {
    final ph = RegExp(r'@\w+');
    urduStrings.forEach((en, ur) {
      expect(ur.trim(), isNotEmpty, reason: en);
      for (final m in ph.allMatches(en)) {
        expect(ur, contains(m.group(0)), reason: en);
      }
    });
  });
}
