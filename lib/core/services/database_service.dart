import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database for user data (bookmarks now; more tables in
/// later phases via [_onUpgrade]).
class DatabaseService extends GetxService {
  static const String _dbName = 'shia_companion.db';
  static const int _dbVersion = 1;

  static const String tableAyahBookmarks = 'ayah_bookmarks';

  late final Database db;

  Future<DatabaseService> init() async {
    final dir = await getDatabasesPath();
    db = await openDatabase(
      p.join(dir, _dbName),
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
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
