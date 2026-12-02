import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'app/bindings/initial_binding.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'core/i18n/app_translations.dart';
import 'core/services/database_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/settings_service.dart';
import 'core/theme/app_theme.dart';
import 'features/calendar/calendar.dart';
import 'features/library/library.dart';
import 'features/prayer/location_service.dart';
import 'features/prayer/prayer_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Get.putAsync<SettingsService>(
    () => SettingsService().init(),
    permanent: true,
  );
  await Get.putAsync<DatabaseService>(
    () => DatabaseService().init(),
    permanent: true,
  );
  await Get.putAsync<CalendarService>(
    () => CalendarService().init(),
    permanent: true,
  );
  Get.put<LocationService>(LocationService().init(), permanent: true);
  Get.put<LibraryService>(LibraryService().init(), permanent: true);
  await Get.putAsync<NotificationService>(
    () => NotificationService().init(),
    permanent: true,
  );
  Get.put<PrayerService>(PrayerService().init(), permanent: true);

  runApp(const ShiaCompanionApp());

  // Location, permissions and alarm scheduling run after the first frame
  // so the app opens immediately.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(
      const Duration(milliseconds: 600),
      () => Get.find<PrayerService>().start(),
    );
  });
}

class ShiaCompanionApp extends StatelessWidget {
  const ShiaCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    return GetMaterialApp(
      title: 'Shia Islamic Companion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode.value,
      translations: AppTranslations(),
      locale: settings.locale,
      fallbackLocale: const Locale('en', 'US'),
      supportedLocales: const [Locale('en', 'US'), Locale('ur', 'PK')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.home,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
    );
  }
}
