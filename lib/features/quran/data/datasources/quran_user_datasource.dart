import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/database_service.dart';
import '../../domain/entities/ayah_bookmark.dart';
import '../../domain/entities/reading_position.dart';

/// User data: bookmarks in SQLite, last-read position in SharedPreferences.
class QuranUserDataSource {
  QuranUserDataSource({required this.database, required this.prefs});

  final DatabaseService database;
  final SharedPreferences prefs;

  Database get _db => database.db;

  Future<List<AyahBookmark>> getBookmarks() async {
    final rows = await _db.query(
      DatabaseService.tableAyahBookmarks,
      orderBy: 'created_at DESC',
    );
    return rows
        .map(
          (r) => AyahBookmark(
            surahId: r['surah_id'] as int,
            ayahId: r['ayah_id'] as int,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              r['created_at'] as int,
            ),
          ),
        )
        .toList();
  }

  Future<void> addBookmark(int surahId, int ayahId) async {
    await _db.insert(DatabaseService.tableAyahBookmarks, {
      'surah_id': surahId,
      'ayah_id': ayahId,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeBookmark(int surahId, int ayahId) async {
    await _db.delete(
      DatabaseService.tableAyahBookmarks,
      where: 'surah_id = ? AND ayah_id = ?',
      whereArgs: [surahId, ayahId],
    );
  }

  ReadingPosition? getLastRead() {
    final s = prefs.getInt(StorageKeys.lastReadSurah);
    final a = prefs.getInt(StorageKeys.lastReadAyah);
    final t = prefs.getInt(StorageKeys.lastReadAt);
    if (s == null || a == null) return null;
    return ReadingPosition(
      surahId: s,
      ayahId: a,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(t ?? 0),
    );
  }

  Future<void> saveLastRead(int surahId, int ayahId) async {
    await prefs.setInt(StorageKeys.lastReadSurah, surahId);
    await prefs.setInt(StorageKeys.lastReadAyah, ayahId);
    await prefs.setInt(
      StorageKeys.lastReadAt,
      DateTime.now().millisecondsSinceEpoch,
    );
  }
}
