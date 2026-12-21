import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'bundled_db.dart';
import 'hadith_topics.dart';

/// A hadith in Somali, translated and explained by HadeethEnc.com, shown
/// unchanged.
class Hadith {
  Hadith.fromMap(Map<String, Object?> m)
      : id = m['id'] as int,
        title = isolateArabic((m['title'] as String? ?? '').trim()),
        text = isolateArabic((m['hadeeth'] as String? ?? '').trim()),
        explanation = isolateArabic((m['explanation'] as String? ?? '').trim()),
        lessons = [
          for (final l in _list(m['hints'] as String?)) isolateArabic(l)
        ],
        arabic = (m['hadeeth_ar'] as String? ?? '').trim(),
        grade = (m['grade'] as String? ?? '').trim(),
        attribution = (m['attribution'] as String? ?? '').trim();

  final int id;
  final String title, text, explanation, arabic, grade, attribution;
  final List<String> lessons;

  static final _arabic = RegExp('[\u0600-\u06FF\uFB50-\uFDFF\uFE70-\uFEFF]'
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

  /// The hadith of [part] by heading, in the order of the headings.
  Future<List<({String title, List<Hadith> hadiths})>> inPart(
      HadithPart part) async {
    final ids = [for (final t in part.topics) ...t.ids];
    final rows = await (await _open)
        .rawQuery('SELECT * FROM hadeeths WHERE id IN (${ids.join(',')})');
    final byId = {for (final r in rows) r['id'] as int: Hadith.fromMap(r)};
    return [
      for (final t in part.topics)
        (title: t.title, hadiths: [for (final id in t.ids) byId[id]!]),
    ];
  }

  /// Not shown: the ones the source has a second time.
  static final _once = 'id NOT IN (${repeatedHadith.keys.join(',')})';

  /// Hadith with [words] in the Somali text, the title, the explanation or
  /// the Arabic.
  Future<List<Hadith>> search(String words) async {
    final w = '%${words.trim()}%';
    final rows = await (await _open).rawQuery(
        'SELECT * FROM hadeeths WHERE $_once AND (title LIKE ? '
        'OR hadeeth LIKE ? OR explanation LIKE ? OR hadeeth_ar LIKE ?) '
        'ORDER BY id LIMIT 100',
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
            await db.rawQuery('SELECT COUNT(*) FROM hadeeths WHERE $_once')) ??
        1;
    final index =
        DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
            Duration.millisecondsPerDay %
            n;
    final rows = await db.rawQuery(
        'SELECT * FROM hadeeths WHERE $_once ORDER BY id LIMIT 1 OFFSET ?',
        [index]);
    return Hadith.fromMap(rows.first);
  }
}
