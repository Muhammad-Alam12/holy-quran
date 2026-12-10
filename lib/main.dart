import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'app/bindings/initial_binding.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'core/i18n/app_translations.dart';
import 'core/i18n/app_locales.dart';
import 'core/i18n/l10n.dart';
import 'core/services/ads_service.dart';
import 'core/widgets/ad_slots.dart';
import 'core/services/database_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/onboarding_service.dart';
import 'core/services/remote_config_service.dart';
import 'core/services/settings_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'features/alarms/custom_alarm_service.dart';
import 'features/calendar/calendar.dart';
import 'features/library/library.dart';
import 'features/prayer/location_service.dart';
import 'features/prayer/prayer_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // v1.3.1: independent start-up work runs in parallel (it used to run one
  // step after another) while the native splash is on screen.
  final orientation = SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // Must be checked before DatabaseService opens (and so creates) the file.
  final hadDatabase = OnboardingService.databaseExists();

  final settings = SettingsService().init();
  final calendar = CalendarService().init();
  final notifications = NotificationService().init();
  // v1.6: Firebase Remote Config (ad switches, donate). Uses the last
  // fetched values at once; the network fetch runs in the background.
  final remote = RemoteConfigService().init();
  Get.put<SettingsService>(await settings, permanent: true);
  final prefs = Get.find<SettingsService>().prefs;
  await Get.putAsync<OnboardingService>(
    () async =>
        OnboardingService(prefs).init(existingInstall: await hadDatabase),
    permanent: true,
  );
  await Get.putAsync<DatabaseService>(
    () => DatabaseService().init(),
    permanent: true,
  );
  Get.put<CalendarService>(await calendar, permanent: true);
  Get.put<LocationService>(LocationService().init(), permanent: true);
  Get.put<LibraryService>(LibraryService().init(), permanent: true);
  Get.put<NotificationService>(await notifications, permanent: true);
  Get.put<PrayerService>(PrayerService().init(), permanent: true);
  Get.put<CustomAlarmService>(CustomAlarmService().init(), permanent: true);
  final rc = Get.put<RemoteConfigService>(
    await remote.timeout(
      const Duration(seconds: 4),
      onTimeout: () => RemoteConfigService(),
    ),
    permanent: true,
  );
  Get.put<AdsService>(AdsService(rc), permanent: true).firstLaunch =
      !Get.find<OnboardingService>().completed.value;
  await orientation;

  runApp(const ShiaCompanionApp());

  // Location, permissions and alarm scheduling run after the first frame
  // so the app opens immediately.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(const Duration(milliseconds: 600), () async {
      // v1.6: consent (where required), then the Mobile Ads SDK. v1.7.0:
      // started alongside (not after) location and alarm scheduling, so a
      // slow location fix never keeps the introduction's banner away.
      unawaited(Get.find<AdsService>().start());
      await Get.find<PrayerService>().start();
      await Get.find<CustomAlarmService>().start();
    });
  });
}

class ShiaCompanionApp extends StatelessWidget {
  const ShiaCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    // Rebuilt when the language changes so the Urdu UI gets its own font
    // metrics; GetX switches the strings and the direction itself.
    return Obx(() {
      final urdu = settings.isUrdu;
      // Reading the font choices here rebuilds the theme (and with it
      // every screen) the moment one changes in Settings.
      final typography = AppTypography.fromSettings();
      return GetMaterialApp(
        onGenerateTitle: (_) => L10n.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(urdu: urdu, typography: typography),
        darkTheme: AppTheme.dark(urdu: urdu, typography: typography),
        themeMode: settings.themeMode.value,
        translations: AppTranslations(),
        locale: settings.locale,
        fallbackLocale: const Locale('en', 'US'),
        supportedLocales: AppLocales.supported,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialBinding: InitialBinding(),
        // v1.3.1: a short branded splash, then the introduction on the first
        // launch or Home.
        initialRoute: AppRoutes.splash,
        getPages: AppPages.pages,
        // v1.6: interstitial when leaving a screen (inter_<screen>) and
        // the bottom banner of the screen on top (banner_<screen>).
        navigatorObservers: [AdsRouteObserver()],
        builder: (context, child) =>
            ScreenBannerHost(child: child ?? const SizedBox.shrink()),
        defaultTransition: Transition.cupertino,
      );
    });
  }
}
