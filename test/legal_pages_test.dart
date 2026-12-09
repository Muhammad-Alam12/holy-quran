import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shia_companion/core/constants/app_info.dart';
import 'package:shia_companion/features/legal/legal_pages.dart';
import 'package:shia_companion/core/widgets/ui_kit.dart';
import 'package:shia_companion/features/settings/settings_page.dart';

import 'support/l10n_probe.dart';

/// Settings and every About / legal page render in English and Urdu, in
/// the light and the dark theme, with the right text direction.
void main() {
  test('App version constant matches pubspec.yaml', () {
    final m = RegExp(
      r'^version:\s*([0-9.]+)\+(\d+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!;
    expect(AppInfo.version, m.group(1), reason: 'run tool/gen_app_info.py');
    expect(AppInfo.buildNumber, int.parse(m.group(2)!));
    expect(AppInfo.contactEmail, 'muhammadalamrush044@gmail.com');
  });

  // v1.6: ads (Google AdMob) and feature switches (Firebase Remote Config)
  // are declared in the privacy policy, next to the optional AI chat
  // (Groq). Still no analytics SDK.
  test(
    'privacy text matches the release manifest (ads, Firebase, AI chat)',
    () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest.contains('android.permission.INTERNET'), isTrue);
      expect(manifest, contains('com.google.android.gms.ads.APPLICATION_ID'));
      final privacy = File('lib/features/legal/legal_pages.dart')
          .readAsStringSync();
      expect(privacy, contains('Groq (groq.com)'));
      expect(privacy, contains('Google AdMob'));
      expect(privacy, contains('Firebase Remote Config'));
      expect(privacy, isNot(contains('no ads')));
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('google_mobile_ads'));
      expect(pubspec, contains('firebase_remote_config'));
      expect(pubspec.contains('analytics'), isFalse);
    },
  );

  final pages = <String, Widget Function()>{
    'settings': () => const SettingsPage(),
    'about': () => const AboutPage(),
    'privacy': () => const PrivacyPolicyPage(),
    'terms': () => const TermsPage(),
    'disclaimer': () => const DisclaimerPage(),
    'contact': () => const ContactPage(),
  };

  for (final lang in const ['en', 'ur']) {
    for (final dark in const [false, true]) {
      for (final e in pages.entries) {
        testWidgets('$lang ${dark ? 'dark' : 'light'}: ${e.key} renders', (
          t,
        ) async {
          mockPlatform();
          await t.runAsync(() => bootAll(lang: lang));
          await t.pumpWidget(probeApp(dark: dark));
          await settleFor(t, frames: 10);
          Get.to(e.value);
          await settleFor(t, frames: 12);
          final scaffold = find.byType(Scaffold).last;
          expect(t.takeException(), isNull);
          expect(
            Directionality.of(t.element(scaffold)),
            lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
          );
          expect(
            Theme.of(t.element(scaffold)).brightness,
            dark ? Brightness.dark : Brightness.light,
          );
          if (e.key == 'contact') {
            expect(find.text(AppInfo.contactEmail), findsOneWidget);
          }
          if (e.key == 'about') {
            expect(find.byKey(const Key('about-version')), findsOneWidget);
            expect(find.textContaining(AppInfo.version), findsWidgets);
          }
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 3));
        });
      }
    }
  }

  testWidgets('Settings links open each legal page', (t) async {
    t.view.physicalSize = const Size(1080, 2400 * 6);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    mockPlatform();
    await t.runAsync(() => bootAll(lang: 'en'));
    await t.pumpWidget(probeApp());
    await settleFor(t, frames: 10);
    Get.to(() => const SettingsPage());
    await settleFor(t, frames: 12);
    expect(find.byKey(const Key('app-version')), findsOneWidget);
    expect(find.byKey(const Key('link-share')), findsOneWidget);
    for (final (key, type) in [
      ('link-about', AboutPage),
      ('link-privacy', PrivacyPolicyPage),
      ('link-terms', TermsPage),
      ('link-disclaimer', DisclaimerPage),
      ('link-contact', ContactPage),
    ]) {
      await t.tap(find.byKey(Key(key)).first);
      await settleFor(t, frames: 16);
      expect(find.byType(type), findsOneWidget, reason: key);
      Get.back();
      await settleFor(t, frames: 16);
    }
    // Every group and section appears once: nothing in Settings twice.
    final titles = [
      for (final w in t.widgetList<SectionTitle>(find.byType(SectionTitle)))
        w.text,
      // Redesign: SectionCard draws its own gold group label instead of a
      // SectionTitle, so read its title directly.
      for (final w in t.widgetList<SectionCard>(find.byType(SectionCard)))
        w.title,
      for (final w in t.widgetList<SettingsGroupHeader>(
        find.byType(SettingsGroupHeader),
      ))
        w.text,
    ];
    expect(titles.toSet().length, titles.length, reason: '$titles');
    for (final title in [
      'Language',
      'Appearance',
      'Typography',
      'Quran & dua reading',
      'Notifications',
      'Azan alerts',
      'Reminders',
      'Prayer times',
      'Calculation method',
      'Location',
      'About & legal',
    ]) {
      expect(titles, contains(title));
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
