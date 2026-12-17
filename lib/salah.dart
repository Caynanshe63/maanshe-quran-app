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

/// Which prayers were prayed, as the user marks them.
class Salah extends ChangeNotifier {
  static final Salah instance = Salah();
  static const _prayed = 'prayed'; // an older version also wrote 'missed'

  final _db = AppDatabase.instance;
  Set<(String, Prayer)> _marks = {};
  bool _loaded = false;

  Future<void> load() async {
    _marks = {
      for (final (day, prayer, mark) in await _db.prayers())
        if (mark == _prayed) (day, Prayer.values.byName(prayer)),
    };
    _loaded = true;
    notifyListeners();
  }

  Future<void> loadOnce() async {
    if (!_loaded) await load();
  }

  bool prayed(DateTime day, Prayer p) => _marks.contains((Hifz.day(day), p));

  int prayedOn(DateTime day) =>
      fivePrayers.where((p) => prayed(day, p)).length;

  /// Marks the prayer, or takes the mark away.
  Future<void> toggle(DateTime day, Prayer p) async {
    final key = (Hifz.day(day), p);
    final on = !_marks.remove(key);
    if (on) _marks.add(key);
    notifyListeners();
    await _db.savePrayer(key.$1, p.name, on ? _prayed : null);
  }
}
