import 'package:get/get.dart';

import '../../core/services/database_service.dart';
import '../../core/services/settings_service.dart';
import '../../features/duas/data/dua_repository.dart';
import '../../features/duas/presentation/controllers/duas_controller.dart';
import '../../features/quran/data/datasources/quran_local_datasource.dart';
import '../../features/quran/data/datasources/quran_user_datasource.dart';
import '../../features/quran/data/repositories/quran_repository_impl.dart';
import '../../features/quran/domain/repositories/quran_repository.dart';
import '../../features/quran/presentation/controllers/quran_controller.dart';

/// App-wide dependencies. Services are already initialised in main().
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final settings = Get.find<SettingsService>();

    Get.put<QuranLocalDataSource>(QuranLocalDataSource(), permanent: true);
    Get.put<QuranUserDataSource>(
      QuranUserDataSource(
        database: Get.find<DatabaseService>(),
        prefs: settings.prefs,
      ),
      permanent: true,
    );
    Get.put<QuranRepository>(
      QuranRepositoryImpl(
        local: Get.find<QuranLocalDataSource>(),
        user: Get.find<QuranUserDataSource>(),
      ),
      permanent: true,
    );
    // Shared by Home, Surah list, Reader and Bookmarks.
    Get.put<QuranController>(QuranController(), permanent: true);

    Get.put<DuaRepository>(
      DuaRepository(prefs: settings.prefs),
      permanent: true,
    );
    Get.put<DuasController>(
      DuasController(Get.find<DuaRepository>()),
      permanent: true,
    );
  }
}
