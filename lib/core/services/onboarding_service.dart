import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../constants/storage_keys.dart';
import 'database_service.dart';

/// v1.3.1: whether the introduction (onboarding) still has to be shown.
///
/// * A new install sees it once; finishing or skipping it sets
///   [StorageKeys.onboardingCompleted].
/// * Someone upgrading from v1.3.0 or earlier never sees it. They are
///   recognised by data the earlier version left behind: any saved
///   setting, or the user database file that every earlier version
///   created on its first launch. The decision is saved on the first run,
///   so later launches (and preferences written after it) never change it.
class OnboardingService extends GetxService {
  OnboardingService(this._prefs);

  final SharedPreferences _prefs;

  /// True once the introduction is finished, skipped or not needed.
  final RxBool completed = false.obs;

  /// Reads (or, on the first launch of v1.3.1, decides and saves) whether
  /// the introduction is done. [existingInstall] is true when an earlier
  /// version's data was found outside SharedPreferences (the database
  /// file). Never throws.
  static Future<bool> resolve(
    SharedPreferences prefs, {
    bool existingInstall = false,
  }) async {
    const key = StorageKeys.onboardingCompleted;
    try {
      final saved = prefs.getBool(key);
      if (saved != null) return saved;
      final earlierData =
          existingInstall || prefs.getKeys().any((k) => k != key);
      await prefs.setBool(key, earlierData);
      return earlierData;
    } catch (_) {
      // Unreadable preferences: do not block the app behind the intro.
      return true;
    }
  }

  /// Whether the database file of an earlier version already exists.
  /// Must run before DatabaseService opens (and so creates) it.
  static Future<bool> databaseExists() async {
    try {
      final dir = await getDatabasesPath();
      return await databaseFactory.databaseExists(
        p.join(dir, DatabaseService.dbName),
      );
    } catch (_) {
      return false;
    }
  }

  Future<OnboardingService> init({bool existingInstall = false}) async {
    completed.value = await resolve(_prefs, existingInstall: existingInstall);
    return this;
  }

  /// Called by Get Started / Skip.
  Future<void> markCompleted() async {
    completed.value = true;
    try {
      await _prefs.setBool(StorageKeys.onboardingCompleted, true);
    } catch (_) {}
  }
}
