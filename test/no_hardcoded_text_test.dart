import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Lint: user-visible English must go through the localisation table
/// (`.tr` / `.trParams` / `L10n`). Fails on a string literal with Latin
/// words passed straight to Text / a tooltip / a label / a hint / a
/// snackbar without `.tr`.
void main() {
  // file : literal — deliberate exceptions.
  const allowed = {
    // The language switch writes each language in its own script.
    'lib/core/widgets/ui_kit.dart': {'English'},
    // English names of the bundled Quran translations; shown via
    // 'language.<code>'.tr, never directly.
    'lib/core/constants/quran_languages.dart': {'English', 'Urdu'},
    // Font names (brand names) in the font picker; the Urdu UI shows each
    // one's urduLabel instead.
    'lib/core/theme/app_typography.dart': {
      'Roboto',
      'Inter',
      'Poppins',
      'Lato',
      'Merriweather',
      'Amiri Quran',
      'Amiri',
      'Scheherazade New',
      'Noto Naskh Arabic',
    },
  };
  final literal = r"""('(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")""";
  final patterns = [
    RegExp('\\b(?:Text|SelectableText|Tab|Tooltip)\\(\\s*$literal'),
    RegExp(
      '\\b(?:tooltip|labelText|hintText|helperText|errorText|label|'
      'semanticLabel|semanticsLabel|message|title|subtitle|'
      'content|text)\\s*:\\s*$literal',
    ),
    RegExp(r'Get\.snackbar\(\s*' + literal),
  ];
  final latin = RegExp(r'[A-Za-z]{2,}');

  test('no hard-coded English UI text outside the l10n system', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll(Platform.pathSeparator, '/');
      if (path.contains('/core/i18n/')) continue;
      final src = f.readAsStringSync();
      for (final rx in patterns) {
        for (final m in rx.allMatches(src)) {
          final lit = m.group(1)!;
          final value = lit.substring(1, lit.length - 1);
          // Interpolation-only literals ('${x}') carry data, not text.
          final words = value
              .replaceAll(RegExp(r'\$\{[^}]*\}?|\$\w+'), '')
              .replaceAll(RegExp(r'\\u[0-9A-Fa-f]{4}'), '');
          if (!latin.hasMatch(words)) continue;
          final after = src
              .substring(m.end, (m.end + 40).clamp(0, src.length))
              .trimLeft();
          if (after.startsWith('.tr')) continue;
          if (allowed[path]?.contains(value) ?? false) continue;
          final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
          offenders.add('$path:$line $lit');
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
