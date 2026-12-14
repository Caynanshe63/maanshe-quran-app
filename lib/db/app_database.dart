import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/surah.dart';

/// The user's own data (separate from the read-only Quran database):
///  - bookmarks : saved ayat
///  - settings  : key/value (theme, reading mode, position, font size)
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'maanshe_user.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE bookmarks(
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            sura       INTEGER NOT NULL,
            aya        INTEGER NOT NULL,
            page       INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            UNIQUE(sura, aya)
          )''');
        await db.execute('''
          CREATE TABLE settings(
            key   TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )''');
      },
    );
  }

  // ---------------- Bookmarks ----------------

  Future<List<Bookmark>> bookmarks() async {
    final rows = await (await db).query('bookmarks', orderBy: 'sura, aya');
    return rows.map(Bookmark.fromMap).toList();
  }

  Future<bool> isBookmarked(int sura, int aya) async {
    final rows = await (await db).query('bookmarks',
        where: 'sura = ? AND aya = ?', whereArgs: [sura, aya], limit: 1);
    return rows.isNotEmpty;
  }

  /// Adds the bookmark if missing, removes it if present. Returns the new state.
  Future<bool> toggleBookmark(int sura, int aya, int page) async {
    final d = await db;
    if (await isBookmarked(sura, aya)) {
      await d.delete('bookmarks',
          where: 'sura = ? AND aya = ?', whereArgs: [sura, aya]);
      return false;
    }
    await d.insert('bookmarks', {
      'sura': sura,
      'aya': aya,
      'page': page,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    return true;
  }

  Future<void> deleteBookmark(int id) async {
    await (await db).delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Settings ----------------

  Future<Map<String, String>> allSettings() async {
    final rows = await (await db).query('settings');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  Future<void> setSettings(Map<String, String> values) async {
    final batch = (await db).batch();
    values.forEach((k, v) => batch.insert('settings', {'key': k, 'value': v},
        conflictAlgorithm: ConflictAlgorithm.replace));
    await batch.commit(noResult: true);
  }
}
