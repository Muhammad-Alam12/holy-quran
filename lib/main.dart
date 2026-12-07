import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'app/bindings/initial_binding.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'core/services/database_service.dart';
import 'core/services/settings_service.dart';
import 'core/services/tts_service.dart';
import 'core/theme/app_theme.dart';
import 'features/calendar/calendar.dart';
import 'features/library/library.dart';
import 'features/ai_chat/groq_service.dart';
import 'features/prayer/location_service.dart';
import 'features/search/text_search_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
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
  Get.put<TtsService>(TtsService(), permanent: true);
  Get.put<GroqService>(GroqService(), permanent: true);
  Get.put<TextSearchService>(TextSearchService(), permanent: true);

  runApp(const ShiaCompanionApp());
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
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.home,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
    );
  }
}
