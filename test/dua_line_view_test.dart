import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/features/duas/data/dua_models.dart';
import 'package:shia_companion/features/duas/presentation/widgets/dua_line_view.dart';

Widget _host(DuaLine line, String mode) => GetMaterialApp(
  home: Scaffold(
    body: DuaLineView(
      line: line,
      arabicSize: 24,
      translationSize: 15,
      showTransliteration: false,
      showTranslation: true,
      translationMode: mode,
    ),
  ),
);

void main() {
  const withUrdu = DuaLine(
    arabic: 'بِسْمِ اللَّهِ',
    english: 'In the name of Allah',
    urdu: 'اللہ کے نام سے',
    urduSource: 'mdc',
  );
  const noUrdu = DuaLine(
    arabic: 'سُبْحَانَ اللَّهِ',
    english: 'Glory be to Allah',
  );

  testWidgets('Urdu-only mode shows Urdu when the line has it', (t) async {
    await t.pumpWidget(_host(withUrdu, 'ur'));
    expect(find.text('اللہ کے نام سے'), findsOneWidget);
    expect(find.text('In the name of Allah'), findsNothing);
    expect(find.byKey(const Key('urdu-fallback-note')), findsNothing);
  });

  testWidgets('Urdu-only mode falls back to English with a review note', (
    t,
  ) async {
    await t.pumpWidget(_host(noUrdu, 'ur'));
    expect(find.text('Glory be to Allah'), findsOneWidget);
    expect(find.byKey(const Key('urdu-fallback-note')), findsOneWidget);
  });

  testWidgets('English mode never shows the fallback note', (t) async {
    await t.pumpWidget(_host(noUrdu, 'en'));
    expect(find.text('Glory be to Allah'), findsOneWidget);
    expect(find.byKey(const Key('urdu-fallback-note')), findsNothing);
  });

  test('Urdu status badges', () {
    DuaInfo info(String? s) => DuaInfo(
      id: 1,
      name: 'x',
      category: 'famous',
      lines: 1,
      opening: '',
      urStatus: s,
    );
    expect(info('verified').urduBadge, isNull);
    expect(info('partial').urduBadge, 'Urdu: some lines not translated yet');
    expect(info('mixed').urduBadge, contains('unattributed'));
    expect(info('needs_review').hasUrdu, isFalse);
  });
}
