import 'package:flutter/foundation.dart';

import 'data/hizb.dart';
import 'data/quran_repository.dart';
import 'db/app_database.dart';
import 'models/surah.dart';

enum WirdUnit {
  ayah(50),
  page(70),
  hizb(10),
  juz(10);

  const WirdUnit(this.max);

  /// Largest amount per day offered in the app.
  final int max;
}

/// The daily wird: how much to read each day, where today's part starts and
/// ends, and the streak of days on which it was completed.
///
/// Each wird starts right after the last completed one. A missed day moves
/// nothing forward: the same part is waiting the next day.
class WirdController extends ChangeNotifier {
  WirdController({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final _db = AppDatabase.instance;
  final _quran = QuranRepository.instance;

  List<int> _surahStart = const []; // id of the first ayah of each surah
  List<int> _hizbIds = const [];

  /// Null until the user has chosen a goal.
  WirdUnit? unit;
  int count = 1;

  /// Number of completed readings of the whole Quran.
  int khatmas = 0;

  int _start = 1; // first ayah of the current part
  int _progress = 0; // last ayah reached in it
  Set<String> _days = {};
  Map<String, List<(int, int)>> _parts = {};
  bool _extra = false; // a new plan after a reset, on a day already done

  /// First and last ayah of the current part.
  Ayah? from;
  Ayah? to;
  int _end = 1;
  int endPage = 1;

  /// The last page goes on after the end of the part.
  bool endsMidPage = false;

  /// True when the end of the part has been on the screen.
  bool reachedEnd = false;

  bool get isSet => unit != null;
  int get ayahTotal => _end - _start + 1;

  // ---- days ----

  static String _key(DateTime d) =>
      '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

  DateTime _daysAgo(int n) {
    final t = _now();
    return DateTime(t.year, t.month, t.day - n);
  }

  /// The time now (set in tests).
  DateTime get now => _now();

  bool doneDaysAgo(int n) => _days.contains(_key(_daysAgo(n)));
  DateTime dayAgo(int n) => _daysAgo(n);
  bool get doneToday => doneDaysAgo(0);

  bool doneOn(DateTime day) => _days.contains(_key(day));

  /// First and last ayah (ids) of what was finished on [day].
  List<(int, int)> partsOn(DateTime day) => _parts[_key(day)] ?? const [];

  /// The first day on which a part was finished.
  DateTime? get firstDay => _days.isEmpty
      ? null
      : DateTime.parse(_days.reduce((a, b) => a.compareTo(b) < 0 ? a : b));

  /// The part is open for reading today.
  bool get isOpen => isSet && (!doneToday || _extra);

  /// Days in a row. Today counts once it is done; until then the streak of
  /// yesterday is still alive.
  int get streak {
    var n = doneToday ? 0 : 1;
    var total = 0;
    while (doneDaysAgo(n)) {
      n++;
      total++;
    }
    return total;
  }

  int get bestStreak {
    var best = 0, run = 0;
    DateTime? prev;
    for (final k in _days.toList()..sort()) {
      final d = DateTime.parse(k);
      final follows = prev != null &&
          DateTime(prev.year, prev.month, prev.day + 1) == d;
      run = follows ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  int get daysTotal => _days.length;

  // ---- progress ----

  int idOf(int sura, int aya) => _surahStart[sura - 1] + aya - 1;

  /// 0..1 of the current part.
  double get progress {
    if (!isOpen) return isSet ? 1 : 0;
    if (reachedEnd) return 1;
    return ((_progress - _start + 1) / ayahTotal).clamp(0, 1).toDouble();
  }

  bool get started => _progress >= _start;

  /// How much of each of the 30 juz is behind in this reading of the whole
  /// Quran (0..1): all that comes before today's part.
  List<double> juzRead() {
    if (_hizbIds.isEmpty) return List.filled(30, 0);
    final read = isSet ? _start - 1 : 0;
    return [
      for (var j = 0; j < 30; j++)
        () {
          final from = _hizbIds[j * 2];
          final to = j == 29 ? totalAyat : _hizbIds[j * 2 + 2] - 1;
          return ((read - from + 1) / (to - from + 1)).clamp(0, 1).toDouble();
        }(),
    ];
  }

  /// Where "Read" continues: the last place reached in the part.
  Future<Ayah> resumeAt() =>
      _quran.ayahById(started ? _progress : _start);

  /// The place to open in the part for a wanted ayah: the same one when it
  /// lies inside the part.
  Future<Ayah> inside(Ayah a) async {
    final id = idOf(a.sura, a.aya);
    if (id < _start) return from!;
    return id > _end ? resumeAt() : a;
  }

  /// Called while the wird is read, with the first and last ayah on the
  /// screen. [page] is the mushaf page shown in mushaf mode.
  void seen(int sura, int aya, {int? page, int? lastAya}) {
    if (!isOpen) return;
    final id = idOf(sura, aya);
    final ended = page != null
        ? page >= endPage
        : idOf(sura, lastAya ?? aya) >= _end;
    var changed = false;
    if (id > _progress && id >= _start && id <= _end) {
      _progress = id;
      changed = true;
      _db.setSettings({'wird_progress': '$_progress'});
    }
    if (ended && !reachedEnd && id >= _start) {
      reachedEnd = true;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  // ---- changes ----

  void forget() {
    unit = null;
    reachedEnd = false;
    _extra = false;
  }

  Future<void> load(List<Surah> surahs, Map<String, String> s) async {
    var next = 1;
    _surahStart = [
      for (final x in surahs) (next += x.ayahCount) - x.ayahCount,
    ];
    _hizbIds = [for (final (sura, aya) in hizbStarts) idOf(sura, aya)];
    for (final u in WirdUnit.values) {
      if (u.name == s['wird_unit']) unit = u;
    }
    int read(String key, int fallback) =>
        int.tryParse(s[key] ?? '') ?? fallback;
    count = read('wird_count', 1).clamp(1, 100);
    _start = read('wird_start', 1).clamp(1, totalAyat);
    _progress = read('wird_progress', 0);
    khatmas = read('khatma_count', 0);
    _days = await _db.wirdDays();
    _parts = await _db.wirdParts();
    await _findEnd();
    notifyListeners();
  }

  /// Sets the goal. [startId] moves the beginning of the current part.
  Future<void> setGoal(WirdUnit u, int n, {int? startId}) async {
    unit = u;
    count = n;
    if (startId != null && startId != _start) {
      _start = startId;
      _progress = startId - 1;
    }
    reachedEnd = false;
    await _findEnd();
    await _save();
    notifyListeners();
  }

  Future<void> _save() => _db.setSettings({
        'wird_unit': unit?.name ?? '',
        'wird_count': '$count',
        'wird_start': '$_start',
        'wird_progress': '$_progress',
        'khatma_count': '$khatmas',
      });

  Future<void> _findEnd() async {
    _end = await endFor(unit ?? WirdUnit.page, count, _start);
    from = await _quran.ayahById(_start);
    to = await _quran.ayahById(_end);
    endPage = await _quran.pageEnd(_end);
    endsMidPage = _end < totalAyat &&
        (await _quran.ayahById(_end + 1)).page <= endPage;
  }

  /// Last ayah of a part of [n] units that starts at ayah [start].
  Future<int> endFor(WirdUnit u, int n, int start) async {
    int boundary(List<int> starts) {
      final next = starts.where((id) => id > start).toList();
      return next.length < n ? totalAyat : next[n - 1] - 1;
    }

    final int end;
    switch (u) {
      case WirdUnit.ayah:
        end = start + n - 1;
      case WirdUnit.page:
        final last = await _quran.readingPage(start) + n - 1;
        end = last >= totalPages
            ? totalAyat
            : await _quran.lastIdThroughPage(last);
      case WirdUnit.hizb:
        end = boundary(_hizbIds);
      case WirdUnit.juz:
        end = boundary([
          for (var i = 0; i < _hizbIds.length; i += 2) _hizbIds[i],
        ]);
    }
    return end.clamp(start, totalAyat);
  }

  /// Days the whole Quran takes from ayah [start] with [n] units a day.
  Future<int> daysToEnd(WirdUnit u, int n, int start) async {
    int parts(Iterable<int> starts) =>
        starts.where((id) => id > start).length + 1;
    final units = switch (u) {
      WirdUnit.ayah => totalAyat - start + 1,
      WirdUnit.page => totalPages - await _quran.readingPage(start) + 1,
      WirdUnit.hizb => parts(_hizbIds),
      WirdUnit.juz => parts([
          for (var i = 0; i < _hizbIds.length; i += 2) _hizbIds[i],
        ]),
    };
    return (units / n).ceil();
  }

  /// Marks the current part as read; the next one starts after it.
  /// Returns a function that takes it back.
  Future<Future<void> Function()> complete() async {
    final before = (
      start: _start,
      progress: _progress,
      khatmas: khatmas,
      extra: _extra,
      reached: reachedEnd,
    );
    final wasDone = doneToday;
    final today = _key(_now());
    await _db.saveWirdDay(today, _start, _end);
    _days.add(today);
    final part = (_start, _end);
    final partId = await _db.addWirdPart(today, _start, _end);
    (_parts[today] ??= []).add(part);
    if (_end >= totalAyat) {
      khatmas++;
      _start = 1;
    } else {
      _start = _end + 1;
    }
    _progress = _start - 1;
    _extra = false;
    reachedEnd = false;
    await _findEnd();
    await _save();
    notifyListeners();

    return () async {
      _start = before.start;
      _progress = before.progress;
      khatmas = before.khatmas;
      _extra = before.extra;
      reachedEnd = before.reached;
      await _db.deleteWirdPart(partId);
      _parts[today]?.remove(part);
      if (!wasDone) {
        _days.remove(today);
        await _db.deleteWirdDay(today);
      }
      await _findEnd();
      await _save();
      notifyListeners();
    };
  }

  /// Removes the plan; a new one begins at the start of the Quran and can be
  /// read at once. The streak and the completed readings stay.
  Future<void> reset() async {
    unit = null;
    count = 1;
    _start = 1;
    _progress = 0;
    _extra = true;
    reachedEnd = false;
    await _findEnd();
    await _save();
    notifyListeners();
  }

  String? _lastDay;

  /// Called when the app returns to the front: a new day may have begun.
  void refreshDay() {
    final today = _key(_now());
    if (_lastDay != null && _lastDay != today) _extra = false;
    _lastDay = today;
    notifyListeners();
  }
}
