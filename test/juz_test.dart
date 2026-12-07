import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/features/quran/domain/entities/juz.dart';
import 'package:shia_companion/features/quran/presentation/controllers/surah_reader_controller.dart';

import 'support/l10n_probe.dart';

/// The 30 paras: boundaries (Tanzil / Hafs), coverage of every ayah, and
/// that each Para tile opens the reader at its first ayah.
void main() {
  // Standard Tanzil juz starts (tanzil.net quran-data.js, QuranData.Juz).
  const tanzilStarts = [
    '1:1', '2:142', '2:253', '3:93', '4:24', '4:148', '5:82', '6:111', //
    '7:88', '8:41', '9:93', '11:6', '12:53', '15:1', '17:1', '18:75', //
    '21:1', '23:1', '25:21', '27:56', '29:46', '33:31', '36:28', '39:32', //
    '41:47', '46:1', '51:31', '58:1', '67:1', '78:1',
  ];
  const expectedEnds = [
    '2:141', '2:252', '3:92', '4:23', '4:147', '5:81', '6:110', '7:87', //
    '8:40', '9:92', '11:5', '12:52', '14:52', '16:128', '18:74', '20:135', //
    '22:78', '25:20', '27:55', '29:45', '33:30', '36:27', '39:31', //
    '41:46', '45:37', '51:30', '57:29', '66:12', '77:50', '114:6',
  ];

  final index = (jsonDecode(
    File('assets/quran/surahs_index.json').readAsStringSync(),
  ) as List).cast<Map<String, dynamic>>();

  group('para boundaries', () {
    test('30 paras with the Tanzil starts', () {
      expect(QuranJuz.all, hasLength(30));
      expect(QuranJuz.all.map((j) => j.startKey).toList(), tanzilStarts);
      expect(
        QuranJuz.all.map((j) => j.number),
        List.generate(30, (i) => i + 1),
      );
    });

    test('ends are the ayah before the next start; para 30 ends 114:6', () {
      expect(QuranJuz.all.map((j) => j.endKey).toList(), expectedEnds);
      expect(QuranJuz.byNumber(30).endKey, '114:6');
    });

    test('surah lengths match the app\'s own Quran data', () {
      expect(QuranJuz.surahLengths, hasLength(114));
      for (var i = 0; i < 114; i++) {
        expect(
          QuranJuz.surahLengths[i],
          index[i]['total_verses'],
          reason: 'surah ${i + 1}',
        );
      }
    });

    test('every one of the 6,236 ayahs is in exactly one para', () {
      var total = 0;
      for (var s = 1; s <= 114; s++) {
        final n = index[s - 1]['total_verses'] as int;
        for (var a = 1; a <= n; a++) {
          total++;
          final hits = QuranJuz.all.where((j) => j.contains(s, a)).length;
          expect(hits, 1, reason: '$s:$a');
        }
      }
      expect(total, 6236);
    });

    test('every boundary ayah exists in the chapter files', () {
      for (final j in QuranJuz.all) {
        for (final (s, a) in [
          (j.startSurah, j.startAyah),
          (j.endSurah, j.endAyah),
        ]) {
          final ch = jsonDecode(
            File('assets/quran/chapters/$s.json').readAsStringSync(),
          ) as Map<String, dynamic>;
          final ids = (ch['verses'] as List).map((v) => v['id']).toSet();
          expect(ids.contains(a), isTrue, reason: '${j.number}: $s:$a');
        }
      }
    });

    test('names, lookups and starts', () {
      expect(QuranJuz.byNumber(1).name, 'الم');
      expect(QuranJuz.byNumber(2).name, 'سیقول');
      expect(QuranJuz.byNumber(3).name, 'تلک الرسل');
      expect(QuranJuz.byNumber(30).name, 'عم');
      expect(QuranJuz.of(2, 255).number, 3);
      expect(QuranJuz.of(2, 252).number, 2);
      expect(QuranJuz.of(114, 6).number, 30);
      expect(QuranJuz.startingAt(18, 75)?.number, 16);
      expect(QuranJuz.startingAt(18, 76), isNull);
    });
  });

  group('Para tab opens the reader at the para start', () {
    for (final lang in const ['en', 'ur']) {
      for (var n = 1; n <= 30; n++) {
        testWidgets('$lang para $n', (t) async {
          t.view.physicalSize = const Size(1080, 2340);
          t.view.devicePixelRatio = 2.75;
          addTearDown(t.view.reset);
          mockPlatform();
          await t.runAsync(() => bootAll(lang: lang));
          await t.pumpWidget(probeApp());
          await settleFor(t, frames: 10);
          Get.toNamed(AppRoutes.surahList);
          await settleFor(t, frames: 20);
          await t.tap(find.byKey(const Key('tab-para')));
          await settleFor(t, frames: 20);
          final tile = find.byKey(Key('juz-$n'));
          await t.scrollUntilVisible(
            tile,
            300,
            scrollable: find
                .descendant(
                  of: find.byKey(const Key('para-list')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await settleFor(t, frames: 6);
          await t.tap(tile);
          await settleFor(t, frames: 30);
          final j = QuranJuz.byNumber(n);
          final c = Get.find<SurahReaderController>();
          expect(c.surah.value?.info.id, j.startSurah);
          expect(c.initialAyahId, j.startAyah);
          expect(c.paraMode.value, isTrue);
          expect(c.currentJuz.number, n);
          // The start ayah is on screen (scrolled to, mid-surah too).
          final visible = c.positionsListener.itemPositions.value
              .where((p) => p.itemTrailingEdge > 0 && p.itemLeadingEdge < 1)
              .map((p) => p.index);
          expect(visible, contains(j.startAyah));
          // The banner names the para and its extent.
          final banner = t.widget<Text>(
            find.byKey(const Key('para-banner-text')),
          );
          expect(banner.data, contains(j.startKey));
          expect(banner.data, contains(j.endKey));
          // Where the para begins mid-surah the reader marks it.
          if (j.startAyah > 1 || n == 1) {
            expect(find.byKey(Key('para-marker-$n')), findsOneWidget);
          }
          Get.back();
          await settleFor(t, frames: 4);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 4));
        });
      }
    }

    testWidgets('next para continues reading in place', (t) async {
      mockPlatform();
      await t.runAsync(() => bootAll(lang: 'en'));
      await t.pumpWidget(probeApp());
      await settleFor(t, frames: 10);
      Get.toNamed(
        AppRoutes.surahReader,
        arguments: {'surahId': 2, 'ayahId': 142, 'juz': 2},
      );
      await settleFor(t, frames: 20);
      final c = Get.find<SurahReaderController>();
      await t.tap(find.byKey(const Key('next-para')));
      await settleFor(t, frames: 24);
      expect(c.surah.value?.info.id, 2);
      expect(c.currentAyah.value, 253);
      expect(c.currentJuz.number, 3);
      await t.tap(find.byKey(const Key('next-para')));
      await settleFor(t, frames: 24);
      expect(c.surah.value?.info.id, 3);
      expect(c.currentJuz.number, 4);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 4));
    });
  });

  testWidgets('surah navigation still works (list → reader → next)', (t) async {
    mockPlatform();
    await t.runAsync(() => bootAll(lang: 'en'));
    await t.pumpWidget(probeApp());
    await settleFor(t, frames: 10);
    Get.toNamed(AppRoutes.surahList);
    await settleFor(t, frames: 12);
    expect(find.byKey(const Key('tab-surah')), findsOneWidget);
    await t.tap(find.text('Al-Baqarah').first);
    await settleFor(t, frames: 20);
    final c = Get.find<SurahReaderController>();
    expect(c.surah.value?.info.id, 2);
    expect(c.paraMode.value, isFalse);
    expect(find.byKey(const Key('para-banner')), findsNothing);
    c.nextSurah();
    await settleFor(t, frames: 20);
    expect(c.surah.value?.info.id, 3);
    c.previousSurah();
    await settleFor(t, frames: 20);
    expect(c.surah.value?.info.id, 2);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 4));
  });
}
