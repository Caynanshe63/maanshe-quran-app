import 'package:flutter/foundation.dart';

import 'db/app_database.dart';
import 'hifz.dart';
import 'prayer_times.dart';

/// The five daily prayers; sunrise is only a time.
const fivePrayers = [
  Prayer.fajr,
  Prayer.dhuhr,
  Prayer.asr,
  Prayer.maghrib,
  Prayer.isha,
];

enum SalahMark { prayed, missed }

/// Which prayers were prayed, as the user marks them, and how many are still
/// to be made up. Nothing is counted as missed without the user saying so: a
/// day without marks may only mean that the app was not opened.
class Salah extends ChangeNotifier {
  static final Salah instance = Salah();
  static const most = 99999; // prayers to make up

  final _db = AppDatabase.instance;
  Map<(String, Prayer), SalahMark> _marks = {};
  Map<Prayer, int> _owed = {};
  bool _loaded = false;

  Future<void> load() async {
    _marks = {
      for (final (day, prayer, mark) in await _db.prayers())
        (day, Prayer.values.byName(prayer)): SalahMark.values.byName(mark),
    };
    final s = await _db.allSettings();
    _owed = {
      for (final p in fivePrayers) p: int.tryParse(s['qada_${p.name}'] ?? '') ?? 0,
    };
    _loaded = true;
    notifyListeners();
  }

  Future<void> loadOnce() async {
    if (!_loaded) await load();
  }

  SalahMark? of(DateTime day, Prayer p) => _marks[(Hifz.day(day), p)];

  int prayedOn(DateTime day) =>
      fivePrayers.where((p) => of(day, p) == SalahMark.prayed).length;

  /// Prayers of a past day without a mark, once the user has begun to mark.
  int openOn(DateTime day) {
    final d = Hifz.day(day);
    if (!_marks.keys.any((k) => k.$1.compareTo(d) <= 0)) return 0;
    return fivePrayers.where((p) => of(day, p) == null).length;
  }

  int owed(Prayer p) => _owed[p] ?? 0;
  int get owedTotal => fivePrayers.fold(0, (n, p) => n + owed(p));

  /// Null takes the mark away. A missed prayer is one more to make up.
  Future<void> mark(DateTime day, Prayer p, SalahMark? mark) async {
    final key = (Hifz.day(day), p);
    final was = _marks[key];
    if (was == mark) return;
    mark == null ? _marks.remove(key) : _marks[key] = mark;
    final change = (mark == SalahMark.missed ? 1 : 0) -
        (was == SalahMark.missed ? 1 : 0);
    if (change != 0) _owed[p] = (owed(p) + change).clamp(0, most);
    notifyListeners();
    await _db.savePrayer(key.$1, p.name, mark?.name);
    if (change != 0) await _saveOwed(p);
  }

  Future<void> setOwed(Prayer p, int n) async {
    _owed[p] = n.clamp(0, most);
    notifyListeners();
    await _saveOwed(p);
  }

  Future<void> _saveOwed(Prayer p) =>
      _db.setSettings({'qada_${p.name}': '${owed(p)}'});
}
