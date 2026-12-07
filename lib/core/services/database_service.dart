import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database for user data (bookmarks now; more tables in
/// later phases via [_onUpgrade]).
class DatabaseService extends GetxService {
  /// File name of the user database (unchanged since v0.1; the file of an
  /// earlier version is how OnboardingService recognises an upgrade).
  static const String dbName = 'shia_companion.db';
  static const String _dbName = dbName;
  static const int _dbVersion = 1;

  static const String tableAyahBookmarks = 'ayah_bookmarks';

  late final Database db;

  /// False when the database file could not be opened and an in-memory
  /// database is used instead (bookmarks then last until the app closes).
  bool persistent = true;

  Future<DatabaseService> init() async {
    try {
      final dir = await getDatabasesPath();
      db = await openDatabase(
        p.join(dir, _dbName),
        version: _dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } catch (e) {
      // v1.3.1: a storage error (full disk, damaged file) no longer stops
      // the app from starting. The file is left untouched so nothing is
      // lost; the session uses a temporary database.
      debugPrint('DatabaseService: falling back to memory: $e');
      persistent = false;
      db = await openDatabase(
        inMemoryDatabasePath,
        version: _dbVersion,
        onCreate: _onCreate,
        singleInstance: false,
      );
    }
    return this;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableAyahBookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        surah_id INTEGER NOT NULL,
        ayah_id INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        UNIQUE(surah_id, ayah_id)
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future phases add tables here (dua bookmarks, tasbeeh history...).
  }
}
