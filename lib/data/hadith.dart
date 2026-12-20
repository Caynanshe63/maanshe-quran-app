import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'bundled_db.dart';

/// A hadith in Somali, translated and explained by HadeethEnc.com, shown
/// unchanged.
class Hadith {
  Hadith.fromMap(Map<String, Object?> m)
      : id = m['id'] as int,
        title = isolateArabic((m['title'] as String? ?? '').trim()),
        text = isolateArabic((m['hadeeth'] as String? ?? '').trim()),
        explanation = isolateArabic((m['explanation'] as String? ?? '').trim()),
        lessons = [for (final l in _list(m['hints'] as String?)) isolateArabic(l)],
        arabic = (m['hadeeth_ar'] as String? ?? '').trim(),
        grade = (m['grade'] as String? ?? '').trim(),
        attribution = (m['attribution'] as String? ?? '').trim();

  final int id;
  final String title, text, explanation, arabic, grade, attribution;
  final List<String> lessons;

  static final _arabic = RegExp(
      '[\u0600-\u06FF\uFB50-\uFDFF\uFE70-\uFEFF]'
      '(?:[\u0600-\u06FF\uFB50-\uFDFF\uFE70-\uFEFF\\s]*'
      '[\u0600-\u06FF\uFB50-\uFDFF\uFE70-\uFEFF])?');

  /// Arabic words in a Somali text, each run kept apart as right-to-left
  /// (between the marks RLI and PDI): else the words around them, and
  /// brackets, are put in the wrong order.
  static String isolateArabic(String s) =>
      s.replaceAllMapped(_arabic, (m) => '\u2067${m[0]}\u2069');

  static List<String> _list(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      return [
        for (final s in jsonDecode(json) as List)
          if ('$s'.trim().isNotEmpty) '$s'.trim(),
      ];
    } catch (_) {
      return [json.trim()];
    }
  }
}

typedef HadithCategory = ({int id, String title, int count});

/// The Somali hadith of HadeethEnc.com (assets/hadith/hadeethenc_so.db, the
/// downloaded so.sqlite as it is; tool/build_hadith.py).
class Hadiths {
  Hadiths._();
  static final instance = Hadiths._();

  /// The site gives no version number for the download: its date.
  static const downloaded = '2026-12-20';

  Database? _db;
  Future<Database> get _open async => _db ??= await openBundled(
      'assets/hadith/hadeethenc_so.db', 'hadeethenc_so_2026_12_20.db');

  /// The categories under [parent] (0: the main ones).
  Future<List<HadithCategory>> categories([int parent = 0]) async {
    final rows = await (await _open).rawQuery(
        'SELECT c.id, c.title, '
        '(SELECT COUNT(*) FROM category_hadeeth h WHERE h.category_id = c.id) '
        'AS n FROM categories c WHERE c.parent_id = ? ORDER BY c.id',
        [parent]);
    return [
      for (final r in rows)
        (
          id: r['id'] as int,
          title: (r['title'] as String).trim(),
          count: r['n'] as int
        ),
    ];
  }

  /// The hadith of a category itself (not of the ones under it). The site
  /// puts a few in a category and also in one under it: those are shown
  /// only there, so that one page does not show them twice.
  Future<List<Hadith>> inCategory(int category) async {
    final rows = await (await _open).rawQuery(
        'WITH RECURSIVE below(id) AS ('
        ' SELECT id FROM categories WHERE parent_id = ?'
        ' UNION SELECT c.id FROM categories c JOIN below b ON c.parent_id = b.id)'
        ' SELECT h.* FROM hadeeths h JOIN category_hadeeth c '
        'ON c.hadeeth_id = h.id WHERE c.category_id = ? '
        'AND h.id NOT IN (SELECT hadeeth_id FROM category_hadeeth '
        'WHERE category_id IN (SELECT id FROM below)) '
        'ORDER BY h.tarteeb, h.id',
        [category, category]);
    return rows.map(Hadith.fromMap).toList();
  }

  Set<int>? _sameTitle;

  /// The hadith whose Somali title another one has as well: different
  /// hadith (other words, another narrator), told apart by their Arabic.
  Future<Set<int>> sameTitle() async => _sameTitle ??= {
        for (final r in await (await _open).rawQuery(
            'SELECT id FROM hadeeths WHERE title IN '
            '(SELECT title FROM hadeeths GROUP BY title HAVING COUNT(*) > 1)'))
          r['id'] as int,
      };

  /// Hadith with [words] in the Somali text, the title, the explanation or
  /// the Arabic.
  Future<List<Hadith>> search(String words) async {
    final w = '%${words.trim()}%';
    final rows = await (await _open).rawQuery(
        'SELECT * FROM hadeeths WHERE title LIKE ? OR hadeeth LIKE ? '
        'OR explanation LIKE ? OR hadeeth_ar LIKE ? ORDER BY id LIMIT 100',
        [w, w, w, w]);
    return rows.map(Hadith.fromMap).toList();
  }

  /// Another hadith each day (asked again at each look at Home: kept).
  Future<Hadith> ofDay(DateTime day) {
    final key = '${day.year}-${day.month}-${day.day}';
    if (_dayKey != key) {
      _dayKey = key;
      _day = _ofDay(day);
    }
    return _day!;
  }

  String? _dayKey;
  Future<Hadith>? _day;

  Future<Hadith> _ofDay(DateTime day) async {
    final db = await _open;
    final n = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM hadeeths')) ??
        1;
    final index =
        DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
            Duration.millisecondsPerDay %
            n;
    final rows = await db.rawQuery(
        'SELECT * FROM hadeeths ORDER BY id LIMIT 1 OFFSET ?', [index]);
    return Hadith.fromMap(rows.first);
  }
}
