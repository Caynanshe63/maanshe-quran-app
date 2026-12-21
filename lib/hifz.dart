import 'package:flutter/foundation.dart';

import 'db/app_database.dart';

/// One ayah that is being memorised: how well it is known (0 = a mistake was
/// made) and the day (yyyy-mm-dd) on which it is to be said again.
typedef HifzAyah = ({int level, String due});

/// What the user knows by heart. Each time an ayah is remembered on its day,
/// the next day is further away; after a mistake it begins again.
class Hifz extends ChangeNotifier {
  static final Hifz instance = Hifz();

  /// Days until the next review, by level.
  static const steps = [0, 1, 3, 7, 14, 30, 60];

  /// What was known before the app was used: checked in the next two weeks, so
  /// that a long surah does not come back on one day.
  static const _knownLevel = 3, _knownDays = 14;

  final _db = AppDatabase.instance;
  Map<(int, int), HifzAyah> _all = {};
  bool _loaded = false;

  /// New ayat each day, the surah that is being learned, and how many new
  /// ones were learned on which day.
  int daily = 5;
  int? _sura;
  String _learnedDay = '';
  int _learned = 0;

  Future<void> load() async {
    _all = await _db.hifz();
    final s = await _db.allSettings();
    daily = int.tryParse(s['hifz_daily'] ?? '')?.clamp(1, 50) ?? 5;
    _sura = int.tryParse(s['hifz_sura'] ?? '')?.clamp(1, 114);
    final day = (s['hifz_learned'] ?? '').split(' ');
    _learnedDay = day.first;
    _learned = day.length > 1 ? int.tryParse(day[1]) ?? 0 : 0;
    _loaded = true;
    notifyListeners();
  }

  Future<void> loadOnce() async {
    if (!_loaded) await load();
  }

  static String day(DateTime d, [int later = 0]) {
    final x = DateTime(d.year, d.month, d.day + later);
    return '${x.year}-${'${x.month}'.padLeft(2, '0')}-'
        '${'${x.day}'.padLeft(2, '0')}';
  }

  HifzAyah? of(int sura, int aya) => _all[(sura, aya)];

  /// Ayat that are known: the last time they were said without a mistake.
  int get known => _all.values.where((a) => a.level > 0).length;

  /// By surah: how many are known, how many had a mistake, and the first day
  /// on which something of it comes back.
  Map<int, ({int known, int weak, String next})> get surahs {
    final out = <int, ({int known, int weak, String next})>{};
    for (final k in _all.keys.toList()..sort((a, b) => a.$1 - b.$1)) {
      final (:level, :due) = _all[k]!;
      final was = out[k.$1] ?? (known: 0, weak: 0, next: due);
      out[k.$1] = (
        known: was.known + (level > 0 ? 1 : 0),
        weak: was.weak + (level > 0 ? 0 : 1),
        next: due.compareTo(was.next) < 0 ? due : was.next,
      );
    }
    return out;
  }

  /// What is to be said on [today], in the order of the Quran.
  List<(int, int)> dueOn(DateTime today) {
    final t = day(today);
    return [
      for (final MapEntry(:key, :value) in _all.entries)
        if (value.due.compareTo(t) <= 0) key,
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  }

  /// The answer of the user for one ayah.
  Future<void> answer((int, int) ayah, DateTime today,
      {required bool remembered}) async {
    final was = _all[ayah];
    if (!remembered) return put({ayah: (level: 0, due: day(today))});
    // Said again before its day: nothing is gained by it.
    if (was != null && was.due.compareTo(day(today)) > 0) return;
    final level = ((was?.level ?? 0) + 1).clamp(1, steps.length - 1);
    await put({ayah: (level: level, due: day(today, steps[level]))});
  }

  Future<void> setDaily(int n) async {
    daily = n;
    notifyListeners();
    await _db.setSettings({'hifz_daily': '$n'});
  }

  Future<void> setSura(int n) async {
    _sura = n;
    notifyListeners();
    await _db.setSettings({'hifz_sura': '$n'});
  }

  int learnedOn(DateTime today) => _learnedDay == day(today) ? _learned : 0;

  /// A new ayah at the end of its lesson.
  Future<void> learned((int, int) ayah, DateTime today) async {
    if (!_all.containsKey(ayah)) {
      _learned = learnedOn(today) + 1;
      _learnedDay = day(today);
      _db.setSettings({'hifz_learned': '$_learnedDay $_learned'});
    }
    await answer(ayah, today, remembered: true);
  }

  /// The last ayah of a lesson that begins at [from] in a surah of [count]:
  /// one or two left at the end of the surah are taken with it.
  int lessonEnd(int from, int count, [int? ayat]) {
    final to = from + (ayat ?? daily) - 1;
    return to + 2 >= count ? count : to;
  }

  /// The surah of the next new ayat: the one being learned; when it is on
  /// the list to its end, the one after it. In the last part of the Quran
  /// (from An-Naba), and after Al-Fatihah, it goes from An-Nas backwards, as
  /// children learn it. Null: every ayah is on the list.
  int? nextSura(int Function(int sura) ayat) {
    bool open(int n) {
      for (var a = 1; a <= ayat(n); a++) {
        if (!_all.containsKey((n, a))) return true;
      }
      return false;
    }

    final last = _sura ??
        _all.keys.fold<int>(1, (n, k) => k.$1 > n ? k.$1 : n);
    if (open(last)) return last;
    for (final n in [
      if (last == 1)
        for (var n = 114; n >= 78; n--) n
      else if (last >= 78)
        for (var n = last; n >= 78; n--) n
      else
        for (var n = last; n < 78; n++) n,
      for (var n = 114; n >= 1; n--) n,
    ]) {
      if (open(n)) return n;
    }
    return null;
  }

  /// The new ayat of [today], what is left of the day's number.
  List<(int, int)> nextLesson(DateTime today, int Function(int sura) ayat) {
    final n = nextSura(ayat);
    final left = daily - learnedOn(today);
    if (n == null || left <= 0) return const [];
    var from = 1;
    while (_all.containsKey((n, from))) {
      from++;
    }
    final to = lessonEnd(from, ayat(n), left);
    return [
      for (var a = from; a <= to && !_all.containsKey((n, a)); a++) (n, a),
    ];
  }

  /// Marks ayat that were known already; those on the list stay as they are.
  /// Returns the new ones.
  Future<List<(int, int)>> addKnown(
      Iterable<(int, int)> ayat, DateTime today) async {
    final fresh = [
      for (final a in ayat)
        if (!_all.containsKey(a)) a,
    ];
    await put({
      for (final (i, a) in fresh.indexed)
        a: (
          level: _knownLevel,
          due: day(today, 1 + i * _knownDays ~/ fresh.length),
        ),
    });
    return fresh;
  }

  /// Null takes an ayah off the list.
  Future<void> put(Map<(int, int), HifzAyah?> changes) async {
    changes.forEach((k, v) => v == null ? _all.remove(k) : _all[k] = v);
    notifyListeners();
    await _db.saveHifz(changes);
  }
}
