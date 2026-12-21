import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/surah.dart';
import 'arabic.dart';
import 'bundled_db.dart';

/// One place where the two readings differ: the words of each, the ayah
/// they are in (the two count the ayat differently), and which words of
/// which ayah they are (ayah, word counted from 0).
typedef Difference = ({
  int dooriAya,
  String doori,
  int hafsAya,
  String hafs,
  List<(int, int)> dooriWords,
  List<(int, int)> hafsWords,
});

List<(int, int)> _refs(String s) => [
      for (final r in s.split(','))
        if (r.contains(':'))
          (int.parse(r.split(':')[0]), int.parse(r.split(':')[1])),
    ];

const int totalPages = 604;
const int totalAyat = 6217;

/// Read-only access to a bundled Quran database (assets/quran/doori.db or
/// hafs.db), built by tool/build_quran_db.py from the official KFGQPC data.
/// It is copied out of the app bundle once and then opened read-only, so the
/// Quran works fully offline.
class QuranRepository {
  QuranRepository._(this._asset, this._fileName);

  /// Ad-Duri: the riwaya of the plan, memorising and bookmarks.
  static final QuranRepository instance =
      QuranRepository._('assets/quran/doori.db', 'quran_kfgqpc_doori_v1.db');

  /// Hafs, from the KFGQPC Hafs data (assets/quran/hafs.db), opened when it
  /// is first read.
  static final QuranRepository hafs =
      QuranRepository._('assets/quran/hafs.db', 'quran_kfgqpc_hafs_v6.db');

  final String _asset;

  /// Change the name whenever the file is rebuilt, so the new copy is used.
  final String _fileName;

  Database? _db;
  final _pageCache = <int, List<MushafLine>>{};
  final _surahCache = <int, List<Ayah>>{};

  Future<Database> get db async => _db ??= await _open();

  /// Copies left by earlier versions: As-Susi (replaced by Ad-Duri) and
  /// the first Hafs copy, whose differences were with As-Susi.
  static const _old = [
    'quran_kfgqpc_soosi_v1.db',
    'quran_kfgqpc_hafs_v1.db',
    'quran_kfgqpc_hafs_v2.db',
    'quran_kfgqpc_hafs_v3.db',
    'quran_kfgqpc_hafs_v4.db',
    'quran_kfgqpc_hafs_v5.db',
  ];
  static bool _cleaned = false;

  Future<void> _clean() async {
    if (_cleaned) return;
    _cleaned = true;
    for (final f in _old) {
      try {
        final path = kIsWeb ? f : p.join(await getDatabasesPath(), f);
        if (await databaseExists(path)) await deleteDatabase(path);
      } catch (_) {} // only space is lost
    }
  }

  Future<Database> _open() async {
    unawaited(_clean());
    return openBundled(_asset, _fileName);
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

  /// What was read before, to show it without waiting.
  List<MushafLine>? readPage(int page) => _pageCache[page];
  List<Ayah>? readSurah(int sura) => _surahCache[sura];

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

  /// The ayat that begin on a page.
  Future<List<Ayah>> pageAyahs(int page) async {
    final rows = await (await db)
        .query('ayahs', where: 'page = ?', whereArgs: [page], orderBy: 'id');
    return rows.map(Ayah.fromMap).toList();
  }

  Future<Ayah?> ayah(int sura, int aya) async {
    final rows = await (await db).query('ayahs',
        where: 'sura = ? AND aya = ?', whereArgs: [sura, aya], limit: 1);
    return rows.isEmpty ? null : Ayah.fromMap(rows.first);
  }

  // ---- ayah ids: 1..[totalAyat] in mushaf order ----

  Future<Ayah> ayahById(int id) async {
    final rows =
        await (await db).query('ayahs', where: 'id = ?', whereArgs: [id]);
    return Ayah.fromMap(rows.first);
  }

  /// Last ayah that is finished by the end of [page].
  Future<int> lastIdThroughPage(int page) async {
    final rows = await (await db)
        .rawQuery('SELECT MAX(id) AS id FROM ayahs WHERE page_end <= ?', [page]);
    return rows.first['id'] as int;
  }

  /// First page that still has to be read when starting at ayah [id]: the page
  /// it begins on, or the next one when it only begins at the foot of a page.
  Future<int> readingPage(int id) async {
    final rows = await (await db).rawQuery('''
      SELECT a.page, a.page_end, EXISTS(
        SELECT 1 FROM ayahs b WHERE b.id = a.id - 1 AND b.page_end = a.page
      ) AS shared FROM ayahs a WHERE a.id = ?''', [id]);
    final r = rows.first;
    return (r['shared'] == 1 ? r['page_end'] : r['page']) as int;
  }

  /// Page on which ayah [id] ends.
  Future<int> pageEnd(int id) async {
    final rows = await (await db).query('ayahs',
        columns: ['page_end'], where: 'id = ?', whereArgs: [id]);
    return rows.first['page_end'] as int;
  }

  Future<Ayah> firstOfJuz(int juz) async {
    final rows = await (await db).query('ayahs',
        where: 'juz = ?', whereArgs: [juz], orderBy: 'id', limit: 1);
    return Ayah.fromMap(rows.first);
  }

  /// First ayah printed on a page (it may have started on the page before).
  Future<Ayah> firstAyahOnPage(int page) async {
    final rows = await (await db).rawQuery('''
      SELECT * FROM ayahs WHERE page <= ? AND page_end >= ?
      ORDER BY id LIMIT 1''', [page, page]);
    return Ayah.fromMap(rows.first);
  }

  /// All ayat of which something is printed on [page].
  Future<List<Ayah>> ayahsOnPage(int page) async {
    final rows = await (await db).query('ayahs',
        where: 'page <= ? AND page_end >= ?',
        whereArgs: [page, page],
        orderBy: 'id');
    return rows.map(Ayah.fromMap).toList();
  }

  /// Where the Ad-Duri and Hafs texts differ in surah [sura] (Hafs data only).
  Future<List<Difference>> differences(int sura) async {
    final rows = await (await db).query('differences',
        where: 'sura = ?', whereArgs: [sura], orderBy: 'id');
    return [
      for (final r in rows)
        (
          dooriAya: r['doori_aya'] as int,
          doori: r['doori'] as String,
          hafsAya: r['hafs_aya'] as int,
          hafs: r['hafs'] as String,
          dooriWords: _refs(r['doori_words'] as String),
          hafsWords: _refs(r['hafs_words'] as String),
        ),
    ];
  }

  /// In how many ayat of each surah something differs (Hafs data only), as
  /// the list of a surah has them: an ayah with two places is one.
  Future<Map<int, int>> differenceCounts() async {
    final rows = await (await db).rawQuery('SELECT sura, '
        "COUNT(DISTINCT doori_aya || ':' || hafs_aya) AS n "
        'FROM differences GROUP BY sura');
    return {for (final r in rows) r['sura'] as int: r['n'] as int};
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
