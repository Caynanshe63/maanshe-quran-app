import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/surah.dart';

/// The user's own data (separate from the read-only Quran database):
///  - bookmarks : saved ayat
///  - settings  : key/value (theme, reading mode, position, font size, wird)
///  - wird_days : the days on which the daily wird was completed
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'maanshe_user.db');
    return openDatabase(
      path,
      version: 2,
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
        await _createWirdDays(db);
      },
      onUpgrade: (db, from, to) async {
        if (from < 2) await _createWirdDays(db);
      },
    );
  }

  static Future<void> _createWirdDays(Database db) => db.execute('''
        CREATE TABLE wird_days(
          day     TEXT PRIMARY KEY,   -- yyyy-mm-dd, local date
          from_id INTEGER NOT NULL,   -- first ayah read (1..6217)
          to_id   INTEGER NOT NULL    -- last ayah read
        )''');

  // ---------------- Daily wird ----------------

  Future<Set<String>> wirdDays() async {
    final rows = await (await db).query('wird_days', columns: ['day']);
    return {for (final r in rows) r['day'] as String};
  }

  Future<void> saveWirdDay(String day, int fromId, int toId) async {
    // Reading a second wird on the same day extends that day.
    await (await db).rawInsert(
        'INSERT OR REPLACE INTO wird_days(day, from_id, to_id) VALUES(?, '
        'COALESCE((SELECT from_id FROM wird_days WHERE day = ?), ?), ?)',
        [day, day, fromId, toId]);
  }

  Future<void> deleteWirdDay(String day) async {
    await (await db).delete('wird_days', where: 'day = ?', whereArgs: [day]);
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

  // ---------------- A copy of everything (lib/backup.dart) ----------------

  static const _tables = {
    'bookmarks': ['sura', 'aya', 'page', 'created_at'],
    'settings': ['key', 'value'],
    'wird_days': ['day', 'from_id', 'to_id'],
  };

  Future<Map<String, List<List<Object?>>>> export() async => {
        for (final MapEntry(key: table, value: columns) in _tables.entries)
          table: [
            for (final r in await (await db).query(table, columns: columns))
              [for (final c in columns) r[c]],
          ],
      };

  /// Replaces everything, or throws and changes nothing.
  Future<void> import(Map<String, dynamic> data) async {
    await (await db).transaction((t) async {
      for (final MapEntry(key: table, value: columns) in _tables.entries) {
        await t.delete(table);
        for (final row in data[table] as List) {
          final values = (row as List).cast<Object>();
          if (values.length != columns.length) throw const FormatException();
          await t.insert(table, Map.fromIterables(columns, values));
        }
      }
    });
  }
}
