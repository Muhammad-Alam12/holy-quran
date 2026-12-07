import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/core/i18n/app_translations.dart';
import 'package:shia_companion/core/services/settings_service.dart';
import 'package:shia_companion/features/calendar/calendar.dart';
import 'package:shia_companion/features/prayer/location_service.dart';
import 'package:shia_companion/features/prayer/prayer_pages.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_page.dart';

const _sensors = 'dev.fluttercommunity.plus/sensors';

/// Fake sensors: phone lying flat, magnetic north straight ahead.
void mockSensors({bool present = true}) {
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  m.setMockMethodCallHandler(
    const MethodChannel('$_sensors/method'),
    (_) async => null,
  );
  m.setMockMethodCallHandler(
    const MethodChannel('shia_companion/geomag'),
    (_) async => 2.0,
  );
  for (final (name, values) in [
    ('accelerometer', [0.0, 0.0, 9.8]),
    ('magnetometer', [0.0, 30.0, -40.0]),
  ]) {
    m.setMockStreamHandler(
      EventChannel('$_sensors/$name'),
      MockStreamHandler.inline(
        onListen: (args, sink) {
          if (!present) return;
          for (var i = 0; i < 5; i++) {
            sink.success([...values, 0.0]);
          }
        },
      ),
    );
  }
}

Future<void> boot({String lang = 'en'}) async {
  Get.reset();
  Get.testMode = true;
  SharedPreferences.setMockInitialValues({'app_language': lang});
  await Get.putAsync<SettingsService>(() => SettingsService().init());
  await Get.putAsync<CalendarService>(() => CalendarService().init());
  Get.put(LocationService().init());
}

Widget app(Widget home, {String lang = 'en'}) => GetMaterialApp(
  translations: AppTranslations(),
  locale: lang == 'ur' ? const Locale('ur', 'PK') : const Locale('en', 'US'),
  fallbackLocale: const Locale('en', 'US'),
  supportedLocales: const [Locale('en', 'US'), Locale('ur', 'PK')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

Future<void> settle(WidgetTester t, [int frames = 20]) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1.0;
  for (var i = 0; i < frames; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('Qibla: shows bearing from Rawalpindi and a live heading', (
    t,
  ) async {
    mockSensors();
    await t.runAsync(() => boot());
    await t.runAsync(
      () => Get.find<LocationService>().save(33.5651, 73.0169, 'Rawalpindi'),
    );
    await t.pumpWidget(app(const QiblaPage()));
    await settle(t);
    expect(find.text('256.1°'), findsOneWidget);
    expect(find.text('Rawalpindi'), findsOneWidget);
    expect(find.text('Waiting for compass…'), findsNothing);
    expect(
      find.textContaining(RegExp(r'Turn (left|right)|facing the Qibla')),
      findsOneWidget,
    );
    expect(find.text('Without a compass'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Qibla: clear message when there is no compass sensor', (
    t,
  ) async {
    mockSensors(present: false);
    await t.runAsync(() => boot());
    await t.runAsync(
      () => Get.find<LocationService>().save(51.5074, -0.1278, 'London'),
    );
    await t.pumpWidget(app(const QiblaPage()));
    await settle(t);
    await t.pump(const Duration(seconds: 5));
    await t.pump();
    expect(find.text('No compass sensor found on this phone.'), findsOneWidget);
    expect(find.text('119.0°'), findsOneWidget);
  });

  testWidgets('Qibla without a location offers GPS and city fallback', (
    t,
  ) async {
    mockSensors();
    await t.runAsync(() => boot());
    await t.pumpWidget(app(const QiblaPage()));
    await settle(t);
    expect(find.text('Use my current location'), findsOneWidget);
    expect(find.text('Choose city'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Urdu UI: tasbeeh labels in Urdu and right-to-left layout', (
    t,
  ) async {
    await t.runAsync(() => boot(lang: 'ur'));
    await t.pumpWidget(app(const TasbeehPage(), lang: 'ur'));
    await settle(t);
    expect(find.text('تسبیح'), findsOneWidget);
    expect(find.text('واپس لیں'), findsWidgets); // Undo
    final dir = Directionality.of(t.element(find.text('تسبیح')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('Prayer settings: method, alerts and city picker', (t) async {
    await t.runAsync(() => boot());
    await t.runAsync(
      () => Get.find<LocationService>().save(33.5651, 73.0169, 'Rawalpindi'),
    );
    await t.pumpWidget(app(const PrayerSettingsPage()));
    await settle(t);
    expect(find.text('Shia Ithna-Ashari (Jafari)'), findsOneWidget);
    expect(find.text('Alert at prayer times'), findsOneWidget);
    final svc = prayerService();
    await t.tap(find.text('Muslim World League'));
    await t.pump();
    expect(svc.methodKey.value, 'mwl');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('prayer_method'), 'mwl');
    // Turning off Isha alerts persists.
    await svc.togglePrayerAlarm('Isha', false);
    expect(prefs.getStringList('alarm_prayers'), isNot(contains('Isha')));
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('Location picker: choosing a city saves it', (t) async {
    await t.runAsync(() => boot());
    await t.pumpWidget(app(const LocationPickerPage()));
    await settle(t);
    await t.enterText(find.byType(TextField), 'Karbala');
    await t.pump();
    await t.tap(find.widgetWithText(ListTile, 'Karbala'));
    await settle(t, 5);
    final loc = Get.find<LocationService>();
    expect(loc.label.value, 'Karbala');
    expect(loc.auto.value, isFalse);
    expect(loc.lat.value, closeTo(32.6, 0.1));
    await t.pump(const Duration(seconds: 1));
  });
}
