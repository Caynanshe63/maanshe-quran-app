import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/surah.dart';
import 'arabic.dart';

const int totalPages = 604;

/// Read-only access to the bundled Quran database (assets/quran/quran.db),
/// built by tool/build_quran_db.py from the official KFGQPC As-Susi data.
/// It is copied out of the app bundle once and then opened read-only, so the
/// Quran works fully offline.
class QuranRepository {
  QuranRepository._();
  static final QuranRepository instance = QuranRepository._();

  static const _asset = 'assets/quran/quran.db';

  /// Change this name whenever quran.db is rebuilt, so the new copy is used.
  static const _fileName = 'quran_kfgqpc_soosi_v1.db';

  Database? _db;
  final _pageCache = <int, List<MushafLine>>{};
  final _surahCache = <int, List<Ayah>>{};

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    if (kIsWeb) {
      // Browser storage: write the bundled bytes once, then reuse them.
      if (!await databaseExists(_fileName)) {
        final data = await rootBundle.load(_asset);
        await databaseFactory.writeDatabaseBytes(_fileName,
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      }
      return openDatabase(_fileName, readOnly: true);
    }
    final dir = await getDatabasesPath();
    final path = p.join(dir, _fileName);
    if (!await File(path).exists()) {
      await Directory(dir).create(recursive: true);
      final data = await rootBundle.load(_asset);
      final tmp = File('$path.tmp');
      await tmp.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true);
      await tmp.rename(path);
    }
    return openDatabase(path, readOnly: true);
  }

  Future<List<Surah>> surahs() async {
    final rows = await (await db).query('surahs', orderBy: 'number');
    return rows.map(Surah.fromMap).toList();
  }

  Future<String> meta(String key) async {
    final rows = await (await db)
        .query('meta', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? '' : rows.first['value'] as String;
  }

  /// The lines of one mushaf page, top to bottom.
  Future<List<MushafLine>> page(int page) async {
    final cached = _pageCache[page];
    if (cached != null) return cached;
    final rows = await (await db).query('mushaf_lines',
        where: 'page = ?', whereArgs: [page], orderBy: 'line');
    final lines = rows.map(MushafLine.fromMap).toList();
    if (_pageCache.length > 40) _pageCache.remove(_pageCache.keys.first);
    return _pageCache[page] = lines;
  }

  Future<List<Ayah>> surahAyahs(int sura) async {
    final cached = _surahCache[sura];
    if (cached != null) return cached;
    final rows = await (await db).query('ayahs',
        where: 'sura = ?', whereArgs: [sura], orderBy: 'aya');
    final list = rows.map(Ayah.fromMap).toList();
    if (_surahCache.length > 6) _surahCache.remove(_surahCache.keys.first);
    return _surahCache[sura] = list;
  }

  Future<Ayah?> ayah(int sura, int aya) async {
    final rows = await (await db).query('ayahs',
        where: 'sura = ? AND aya = ?', whereArgs: [sura, aya], limit: 1);
    return rows.isEmpty ? null : Ayah.fromMap(rows.first);
  }

  /// First ayah printed on a page (it may have started on the page before).
  Future<Ayah> firstAyahOnPage(int page) async {
    final rows = await (await db).rawQuery('''
      SELECT * FROM ayahs WHERE page <= ? AND page_end >= ?
      ORDER BY id LIMIT 1''', [page, page]);
    return Ayah.fromMap(rows.first);
  }

  /// Search the Quran text. Matches are found on the normalised `search`
  /// column; results keep the original Uthmani text.
  Future<List<SearchHit>> search(String query, {int limit = 300}) async {
    final q = normalizeArabic(query);
    if (q.isEmpty) return const [];
    final escaped = q.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
    final rows = await (await db).rawQuery('''
      SELECT a.*, s.name_ar AS surah_name FROM ayahs a
      JOIN surahs s ON s.number = a.sura
      WHERE a.search LIKE ? ESCAPE '\\'
      ORDER BY a.id LIMIT ?''', ['%$escaped%', limit]);
    return rows
        .map((r) => SearchHit(Ayah.fromMap(r), r['surah_name'] as String))
        .toList();
  }
}
