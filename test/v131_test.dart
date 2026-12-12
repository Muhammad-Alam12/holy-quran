import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/app/routes/app_pages.dart';
import 'package:shia_companion/app/routes/app_routes.dart';
import 'package:shia_companion/core/constants/app_info.dart';
import 'package:shia_companion/core/constants/storage_keys.dart';
import 'package:shia_companion/core/i18n/app_translations.dart';
import 'package:shia_companion/core/i18n/l10n.dart';
import 'package:shia_companion/core/services/onboarding_service.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/core/theme/app_theme.dart';
import 'package:shia_companion/features/home/presentation/pages/home_page.dart';
import 'package:shia_companion/features/onboarding/onboarding_page.dart';
import 'package:shia_companion/features/splash/splash_page.dart';

import 'support/l10n_probe.dart';
import 'support/overflow_finder.dart';

/// v1.3.1: the new name (Tawalla), the splash routing (first launch,
/// finished introduction, upgrade from v1.3.0) and the introduction
/// (Skip, Next, page indicators, Get Started, Urdu right-to-left), plus
/// renders of the new screens. With V131_SCREENS_DIR set, every render is
/// written there as a PNG.
Future<void> _loadFonts() async {
  final manifest = <String, List<String>>{
    'AmiriQuran': ['assets/fonts/AmiriQuran-Regular.ttf'],
    'Amiri': ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf'],
    'NotoNaskhArabic': ['assets/fonts/NotoNaskhArabic.ttf'],
    'NotoNastaliqUrdu': ['assets/fonts/NotoNastaliqUrdu.ttf'],
    'Roboto': [
      'assets/fonts/Roboto-Regular.ttf',
      'assets/fonts/Roboto-Bold.ttf',
    ],
  };
  for (final e in manifest.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(
        Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
      );
    }
    await loader.load();
  }
  final root =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable)
          .parent
          .parent
          .parent
          .parent
          .parent
          .parent
          .path;
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

/// The real routes and themes, starting at [initialRoute].
Widget _app({String initialRoute = AppRoutes.splash, bool dark = false}) {
  final s = Get.find<SettingsService>();
  return GetMaterialApp(
    translations: AppTranslations(),
    locale: s.locale,
    fallbackLocale: const Locale('en', 'US'),
    supportedLocales: const [Locale('en', 'US'), Locale('ur', 'PK')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light(urdu: s.isUrdu),
    darkTheme: AppTheme.dark(urdu: s.isUrdu),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    initialRoute: initialRoute,
    getPages: AppPages.pages,
  );
}

/// Boots the app's services with [prefs] as the saved preferences of the
/// install, then decides the introduction like main() does.
Future<OnboardingService> _boot(
  WidgetTester t, {
  String lang = 'en',
  Map<String, Object>? prefs,
  bool existingDatabase = false,
}) async {
  mockPlatform();
  late OnboardingService o;
  await t.runAsync(() async {
    await bootAll(lang: lang);
    final p = Get.find<SettingsService>().prefs;
    if (prefs != null) {
      await p.clear();
      for (final e in prefs.entries) {
        final v = e.value;
        if (v is String) await p.setString(e.key, v);
        if (v is int) await p.setInt(e.key, v);
        if (v is bool) await p.setBool(e.key, v);
      }
    }
    o = await OnboardingService(p).init(existingInstall: existingDatabase);
    Get.put<OnboardingService>(o, permanent: true);
  });
  return o;
}

Future<void> _pastSplash(WidgetTester t) async {
  await t.pump(SplashPage.total + const Duration(milliseconds: 50));
  await settleFor(t, frames: 16);
}

Future<void> _teardown(WidgetTester t) async {
  Get.closeAllSnackbars();
  await t.pump(const Duration(seconds: 1));
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 2));
}

void main() {
  group('Name', () {
    test('one constant: Tawalla / تولّا', () {
      expect(AppInfo.name, 'Shia Quran & Duas');
      expect(AppInfo.nameArabic, 'تولّا');
      expect(AppInfo.nameMeaning, contains('Ahl al-Bayt'));
    });

    test('launcher labels use the same name; no old name left', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:label="@string/app_name"'));
      expect(
        File('android/app/src/main/res/values/strings.xml').readAsStringSync(),
        contains(
          '<string name="app_name">${AppInfo.name.replaceAll('&', '&amp;')}</string>',
        ),
      );
      for (final l in ['ur', 'ar']) {
        expect(
          File('android/app/src/main/res/values-$l/strings.xml')
              .readAsStringSync(),
          contains('<string name="app_name">${AppInfo.nameArabic}</string>'),
        );
      }
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
        plist,
        matches(
          RegExp('CFBundleDisplayName</key>\\s*<string>Shia Quran &amp; Duas<'),
        ),
      );
      final old = RegExp(r'Shia (Islamic )?Companion');
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final src = f
            .readAsStringSync()
            .replaceAll('ShiaCompanionApp', '')
            .split('\n')
            .where((l) => !l.trimLeft().startsWith('///'))
            .join('\n');
        expect(old.hasMatch(src), isFalse, reason: f.path);
      }
      expect(old.hasMatch(manifest), isFalse);
    });

    testWidgets('L10n.appName follows the UI language', (t) async {
      await _boot(t, lang: 'en');
      await t.pumpWidget(_app(initialRoute: AppRoutes.home));
      await settleFor(t);
      expect(L10n.appName, 'Shia Quran & Duas');
      expect(find.text('Shia Quran & Duas'), findsWidgets); // Home app bar.
      final s = Get.find<SettingsService>();
      final f = s.setLanguage('ur');
      await settleFor(t);
      await t.runAsync(() => f);
      await settleFor(t);
      expect(L10n.appName, 'تولّا');
      expect(find.text('تولّا'), findsWidgets);
      await _teardown(t);
    });
  });

  test('Disclaimer: Tanzil terms for the Quran translations, Commons link '
      'for the adhan', () {
    final src = File('lib/features/legal/legal_pages.dart').readAsStringSync();
    expect(src.contains('quran-json v3.1.2 (CC BY-SA 4.0); Uthmani'), isFalse);
    expect(src, contains('for non-commercial use only'));
    expect(src, contains('credit to Tanzil.net'));
    expect(src, contains('must not be modified'));
    expect(
      src,
      contains('https://commons.wikimedia.org/wiki/File:اذان_حسین_صبحدل.webm'),
    );
    expect(src, contains('https://creativecommons.org/licenses/by-sa/4.0/'));
  });

  group('Introduction decision (OnboardingService.resolve)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('new install: shown, and the decision is kept', () async {
      final p = await SharedPreferences.getInstance();
      expect(await OnboardingService.resolve(p), isFalse);
      expect(p.getBool(StorageKeys.onboardingCompleted), isFalse);
      // Preferences written later (e.g. by prayer setup) do not flip it.
      await p.setString('prayer_method', 'jafari');
      expect(await OnboardingService.resolve(p), isFalse);
    });

    test('upgrade from v1.3.0 with saved settings: never shown', () async {
      SharedPreferences.setMockInitialValues({
        'theme_mode': 2,
        'app_language': 'ur',
        'tasbeeh_count': 33,
      });
      final p = await SharedPreferences.getInstance();
      expect(await OnboardingService.resolve(p), isTrue);
      expect(p.getBool(StorageKeys.onboardingCompleted), isTrue);
    });

    test('upgrade with only the database file: never shown', () async {
      final p = await SharedPreferences.getInstance();
      expect(await OnboardingService.resolve(p, existingInstall: true), isTrue);
    });

    test('finished introduction stays finished', () async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.onboardingCompleted: true,
      });
      final p = await SharedPreferences.getInstance();
      expect(await OnboardingService.resolve(p), isTrue);
      final o = OnboardingService(p);
      await o.markCompleted();
      expect(p.getBool(StorageKeys.onboardingCompleted), isTrue);
    });

    test('v1.3.0 keys are untouched', () async {
      SharedPreferences.setMockInitialValues({
        'theme_mode': 1,
        'last_read_surah': 18,
      });
      final p = await SharedPreferences.getInstance();
      await OnboardingService.resolve(p);
      expect(p.getInt('theme_mode'), 1);
      expect(p.getInt('last_read_surah'), 18);
    });
  });

  group('Splash routing', () {
    testWidgets('first launch → introduction', (t) async {
      final o = await _boot(t, prefs: {});
      expect(o.completed.value, isFalse);
      await t.pumpWidget(_app());
      await t.pump();
      expect(find.byKey(const Key('splash')), findsOneWidget);
      expect(find.text(AppInfo.nameArabic), findsOneWidget);
      await _pastSplash(t);
      expect(find.byKey(const Key('onboarding')), findsOneWidget);
      expect(find.byKey(const Key('splash')), findsNothing);
      await _teardown(t);
    });

    testWidgets('introduction finished → introduction again (v1.7.2)', (t) async {
      await _boot(t, prefs: {StorageKeys.onboardingCompleted: true});
      await t.pumpWidget(_app());
      await _pastSplash(t);
      expect(find.byKey(const Key('onboarding')), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
      await _teardown(t);
    });

    testWidgets('upgrade from v1.3.0 (saved settings) → introduction', (t) async {
      final o = await _boot(
        t,
        prefs: {
          'theme_mode': 1,
          'app_language': 'en',
          'prayer_method': 'jafari',
        },
      );
      expect(o.completed.value, isTrue);
      await t.pumpWidget(_app());
      await _pastSplash(t);
      expect(find.byKey(const Key('onboarding')), findsOneWidget);
      expect(
        Get.find<SettingsService>().prefs.getString('prayer_method'),
        'jafari',
      );
      await _teardown(t);
    });

    testWidgets('upgrade from v1.3.0 (database only) → introduction', (t) async {
      await _boot(t, prefs: {}, existingDatabase: true);
      await t.pumpWidget(_app());
      await _pastSplash(t);
      expect(find.byKey(const Key('onboarding')), findsOneWidget);
      await _teardown(t);
    });
  });

  group('Introduction', () {
    Finder activeDot(int i) => find.byKey(Key('onboarding-dot-$i-active'));

    testWidgets('Next moves page and indicator; Get Started saves', (t) async {
      await _boot(t, prefs: {});
      await t.pumpWidget(_app(initialRoute: AppRoutes.onboarding));
      await settleFor(t);
      final total = OnboardingPage.slides.length;
      expect(total, 7);
      expect(activeDot(0), findsOneWidget);
      expect(find.text('Welcome to Shia Quran & Duas'), findsOneWidget);
      for (var i = 1; i < total; i++) {
        await t.tap(find.byKey(const Key('onboarding-next')));
        await settleFor(t, frames: 10);
        expect(activeDot(i), findsOneWidget, reason: 'page $i');
      }
      expect(find.text('Notifications & alarms'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-next')), findsNothing);
      expect(find.byKey(const Key('onboarding-start')), findsOneWidget);
      // Skip is hidden (and disabled) on the last page.
      final skip = t.widget<TextButton>(
        find.byKey(const Key('onboarding-skip')),
      );
      expect(skip.onPressed, isNull);
      await t.tap(find.byKey(const Key('onboarding-start')));
      await settleFor(t, frames: 16);
      expect(
        Get.find<SettingsService>().prefs.getBool(
          StorageKeys.onboardingCompleted,
        ),
        isTrue,
      );
      expect(Get.find<OnboardingService>().completed.value, isTrue);
      expect(find.byType(HomePage), findsOneWidget);
      await _teardown(t);
    });

    testWidgets('Skip finishes at once', (t) async {
      await _boot(t, prefs: {});
      await t.pumpWidget(_app(initialRoute: AppRoutes.onboarding));
      await settleFor(t);
      await t.tap(find.byKey(const Key('onboarding-skip')));
      await settleFor(t, frames: 16);
      expect(find.byType(HomePage), findsOneWidget);
      expect(
        Get.find<SettingsService>().prefs.getBool(
          StorageKeys.onboardingCompleted,
        ),
        isTrue,
      );
      await _teardown(t);
    });

    testWidgets('swipe and indicator tap change pages', (t) async {
      await _boot(t, prefs: {});
      await t.pumpWidget(_app(initialRoute: AppRoutes.onboarding));
      await settleFor(t);
      await t.fling(
        find.byKey(const Key('onboarding-pages')),
        const Offset(-400, 0),
        1000,
      );
      await settleFor(t, frames: 10);
      expect(activeDot(1), findsOneWidget);
      await t.tap(find.byKey(const Key('onboarding-dot-4')));
      await settleFor(t, frames: 10);
      expect(activeDot(4), findsOneWidget);
      await _teardown(t);
    });

    testWidgets('Urdu: right-to-left, Urdu text, no English', (t) async {
      await _boot(t, lang: 'ur', prefs: {'app_language': 'ur'});
      await t.pumpWidget(_app(initialRoute: AppRoutes.onboarding));
      await settleFor(t);
      final scaffold = find.byKey(const Key('onboarding'));
      expect(Directionality.of(t.element(scaffold)), TextDirection.rtl);
      expect(find.text('تولّا میں خوش آمدید'), findsOneWidget);
      expect(find.text('اگلا'), findsOneWidget);
      expect(find.text('چھوڑیں'), findsOneWidget);
      for (var i = 0; i < OnboardingPage.slides.length; i++) {
        final leaks = latinLeaks(visibleStrings(t));
        expect(leaks, isEmpty, reason: 'page $i shows English: $leaks');
        if (i < OnboardingPage.slides.length - 1) {
          await t.tap(find.byKey(const Key('onboarding-next')));
          await settleFor(t, frames: 10);
        }
      }
      expect(find.text('شروع کریں'), findsOneWidget);
      await _teardown(t);
    });

    testWidgets('Settings > View introduction again returns to Settings', (
      t,
    ) async {
      await _boot(t, prefs: {StorageKeys.onboardingCompleted: true});
      await t.pumpWidget(_app(initialRoute: AppRoutes.home));
      await settleFor(t);
      await t.tap(find.byTooltip('Settings'));
      await settleFor(t);
      final link = find.byKey(const Key('open-introduction'));
      await t.scrollUntilVisible(
        link,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(link);
      await settleFor(t, frames: 16);
      expect(find.byKey(const Key('onboarding')), findsOneWidget);
      await t.tap(find.byKey(const Key('onboarding-skip')));
      await settleFor(t, frames: 16);
      expect(find.byKey(const Key('onboarding')), findsNothing);
      expect(link, findsOneWidget);
      await _teardown(t);
    });

    test('asks for no permission', () {
      final src = File('lib/features/onboarding/onboarding_page.dart')
          .readAsStringSync();
      for (final call in [
        'requestNotificationPermission',
        'requestExactAlarmPermission',
        'requestPermission',
        'runSetup',
        'detect(',
      ]) {
        expect(src.contains(call), isFalse, reason: call);
      }
    });
  });

  group('Renders', () {
    final outDir = Platform.environment['V131_SCREENS_DIR'];
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      WidgetsApp.debugAllowBannerOverride = false;
      await _loadFonts();
    });

    const sizes = [Size(360, 800), Size(411, 891)];
    const variants = [('en', false), ('en', true), ('ur', false)];
    // name -> (route, page index or -1 for none)
    final shots = <String, (String, int)>{
      'splash': (AppRoutes.splash, -1),
      for (var i = 0; i < 7; i++)
        'onboarding-${i + 1}': (AppRoutes.onboarding, i),
      'home': (AppRoutes.home, -1),
    };

    for (final size in sizes) {
      for (final (lang, dark) in variants) {
        final variant =
            '$lang-${dark ? 'dark' : 'light'}-${size.width.toInt()}x${size.height.toInt()}';
        for (final e in shots.entries) {
          // The second size covers the start, the last page and Home.
          if (size != sizes.first &&
              !{
                'splash',
                'onboarding-1',
                'onboarding-7',
                'home',
              }.contains(e.key)) {
            continue;
          }
          testWidgets('v1.3.1 render $variant: ${e.key}', (t) async {
            t.view.physicalSize = size * 2;
            t.view.devicePixelRatio = 2.0;
            addTearDown(t.view.reset);
            debugDisableShadows = false;
            await _boot(
              t,
              lang: lang,
              prefs: {
                'app_language': lang,
                if (e.key == 'home') StorageKeys.onboardingCompleted: true,
              },
            );
            await t.pumpWidget(
              RepaintBoundary(
                key: const Key('shot'),
                child: _app(initialRoute: e.value.$1, dark: dark),
              ),
            );
            if (e.key == 'splash') {
              // Mid-way through the fade/scale is not representative;
              // capture the settled splash before it navigates away.
              await t.pump(SplashPage.animation);
              await t.pump(const Duration(milliseconds: 20));
            } else {
              await settleFor(t, frames: 16);
              for (var i = 0; i < e.value.$2; i++) {
                await t.tap(find.byKey(const Key('onboarding-next')));
                await settleFor(t, frames: 10);
              }
            }
            expect(findOverflows(t), isEmpty, reason: '$variant ${e.key}');
            if (outDir != null) {
              final boundary = t.renderObject<RenderRepaintBoundary>(
                find.byKey(const Key('shot')),
              );
              await t.runAsync(() async {
                final image = await boundary.toImage(pixelRatio: 2.0);
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final file = File('$outDir/${e.key}-$variant.png');
                file.parent.createSync(recursive: true);
                file.writeAsBytesSync(bytes!.buffer.asUint8List());
              });
            }
            if (e.key == 'splash') {
              await t.pump(SplashPage.total);
              await settleFor(t, frames: 8);
            }
            await _teardown(t);
            debugDisableShadows = true;
          });
        }
      }
    }
  });
}
