import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/surah.dart';

/// The user's own data (separate from the read-only Quran database):
///  - bookmarks : saved ayat
///  - settings  : key/value (theme, reading mode, position, font size, wird)
///  - wird_days : the days on which the daily wird was completed
///  - wird_parts: what was read on them, one row for each finished part
///  - notes     : the user's own words to an ayah
///  - hifz      : ayat that are being memorised (lib/hifz.dart)
///  - prayers   : prayers marked as prayed or missed (lib/salah.dart)
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'maanshe_user.db');
    return openDatabase(
      path,
      version: 5,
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
        await _createPartsAndNotes(db);
        await _createHifz(db);
        await _createPrayers(db);
      },
      onUpgrade: (db, from, to) async {
        if (from < 2) await _createWirdDays(db);
        if (from < 3) {
          await _createPartsAndNotes(db);
          await _partsFromDays(db);
        }
        if (from < 4) await _createHifz(db);
        if (from < 5) await _createPrayers(db);
      },
    );
  }

  static Future<void> _createWirdDays(Database db) => db.execute('''
        CREATE TABLE wird_days(
          day     TEXT PRIMARY KEY,   -- yyyy-mm-dd, local date
          from_id INTEGER NOT NULL,   -- first ayah read (1..6217)
          to_id   INTEGER NOT NULL    -- last ayah read
        )''');

  static Future<void> _createPartsAndNotes(Database db) async {
    await db.execute('''
        CREATE TABLE wird_parts(
          id      INTEGER PRIMARY KEY AUTOINCREMENT,
          day     TEXT NOT NULL,
          from_id INTEGER NOT NULL,
          to_id   INTEGER NOT NULL
        )''');
    await db.execute('''
        CREATE TABLE notes(
          sura       INTEGER NOT NULL,
          aya        INTEGER NOT NULL,
          text       TEXT NOT NULL,
          updated_at INTEGER NOT NULL,
          PRIMARY KEY(sura, aya)
        )''');
  }

  static Future<void> _createHifz(Database db) => db.execute('''
        CREATE TABLE hifz(
          sura  INTEGER NOT NULL,
          aya   INTEGER NOT NULL,
          level INTEGER NOT NULL,
          due   TEXT NOT NULL,        -- yyyy-mm-dd, local date
          PRIMARY KEY(sura, aya)
        )''');

  static Future<void> _createPrayers(Database db) => db.execute('''
        CREATE TABLE prayers(
          day    TEXT NOT NULL,       -- yyyy-mm-dd, local date
          prayer TEXT NOT NULL,       -- fajr, dhuhr, asr, maghrib, isha
          mark   TEXT NOT NULL,       -- prayed, missed
          PRIMARY KEY(day, prayer)
        )''');

  /// Before version 3 a day had one row only. After a new plan on the same day
  /// its beginning and end belong to two plans; that day keeps no part.
  static Future<void> _partsFromDays(DatabaseExecutor db) =>
      db.execute('INSERT INTO wird_parts(day, from_id, to_id) SELECT day, '
          'from_id, to_id FROM wird_days WHERE from_id <= to_id ORDER BY day');

  // ---------------- Daily wird ----------------

  /// First and last ayah of every finished part, by day.
  Future<Map<String, List<(int, int)>>> wirdParts() async {
    final out = <String, List<(int, int)>>{};
    for (final r in await (await db).query('wird_parts', orderBy: 'id')) {
      (out[r['day'] as String] ??= [])
          .add((r['from_id'] as int, r['to_id'] as int));
    }
    return out;
  }

  Future<int> addWirdPart(String day, int fromId, int toId) async =>
      (await db).insert(
          'wird_parts', {'day': day, 'from_id': fromId, 'to_id': toId});

  Future<void> deleteWirdPart(int id) async {
    await (await db).delete('wird_parts', where: 'id = ?', whereArgs: [id]);
  }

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

  // ---------------- Notes ----------------

  Future<Map<(int, int), String>> notes() async => {
        for (final r in await (await db).query('notes', orderBy: 'sura, aya'))
          (r['sura'] as int, r['aya'] as int): r['text'] as String,
      };

  Future<void> saveNote(int sura, int aya, String text) async {
    await (await db).insert(
        'notes',
        {
          'sura': sura,
          'aya': aya,
          'text': text,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteNote(int sura, int aya) async {
    await (await db).delete('notes',
        where: 'sura = ? AND aya = ?', whereArgs: [sura, aya]);
  }

  // ---------------- Memorising ----------------

  Future<Map<(int, int), ({int level, String due})>> hifz() async => {
        for (final r in await (await db).query('hifz'))
          (r['sura'] as int, r['aya'] as int): (
            level: r['level'] as int,
            due: r['due'] as String,
          ),
      };

  /// Null deletes the ayah.
  Future<void> saveHifz(
      Map<(int, int), ({int level, String due})?> changes) async {
    final batch = (await db).batch();
    changes.forEach((k, v) => v == null
        ? batch.delete('hifz',
            where: 'sura = ? AND aya = ?', whereArgs: [k.$1, k.$2])
        : batch.insert('hifz',
            {'sura': k.$1, 'aya': k.$2, 'level': v.level, 'due': v.due},
            conflictAlgorithm: ConflictAlgorithm.replace));
    await batch.commit(noResult: true);
  }

  // ---------------- Prayers ----------------

  Future<List<(String day, String prayer, String mark)>> prayers() async => [
        for (final r in await (await db).query('prayers'))
          (r['day'] as String, r['prayer'] as String, r['mark'] as String),
      ];

  /// Null deletes the mark.
  Future<void> savePrayer(String day, String prayer, String? mark) async {
    final d = await db;
    if (mark == null) {
      await d.delete('prayers',
          where: 'day = ? AND prayer = ?', whereArgs: [day, prayer]);
    } else {
      await d.insert('prayers', {'day': day, 'prayer': prayer, 'mark': mark},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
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
    'wird_parts': ['day', 'from_id', 'to_id'],
    'notes': ['sura', 'aya', 'text', 'updated_at'],
    'hifz': ['sura', 'aya', 'level', 'due'],
    'prayers': ['day', 'prayer', 'mark'],
  };

  Future<Map<String, List<List<Object?>>>> export() async => {
        for (final MapEntry(key: table, value: columns) in _tables.entries)
          table: [
            for (final r in await (await db).query(table, columns: columns))
              [for (final c in columns) r[c]],
          ],
      };

  /// Replaces everything, or throws and changes nothing. A copy made by an
  /// older version has not all of the tables.
  Future<void> import(Map<String, dynamic> data) async {
    await (await db).transaction((t) async {
      for (final MapEntry(key: table, value: columns) in _tables.entries) {
        await t.delete(table);
        final rows = data[table];
        if (rows == null && table == 'wird_parts') await _partsFromDays(t);
        const newer = {'wird_parts', 'notes', 'hifz', 'prayers'};
        if (rows == null && newer.contains(table)) continue;
        for (final row in rows as List) {
          final values = (row as List).cast<Object>();
          if (values.length != columns.length) throw const FormatException();
          await t.insert(table, Map.fromIterables(columns, values));
        }
      }
    });
  }
}
