import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'db/app_database.dart';

/// What is still left to say of each dhikr today, kept in the settings table
/// so closing the app loses nothing. A new day starts everything again.
class AdhkarProgress extends ChangeNotifier {
  AdhkarProgress({DateTime Function()? now}) : _now = now ?? DateTime.now;
  static final AdhkarProgress instance = AdhkarProgress();

  static const _key = 'adhkar_today';
  final DateTime Function() _now;
  final _db = AppDatabase.instance;

  String _day = '';
  Map<String, Map<String, int>> _left = {}; // group → dhikr id → left
  Future<void>? _loading;

  String get _today {
    final t = _now();
    return '${t.year}-${t.month}-${t.day}';
  }

  Future<void> load() => _loading ??= _load();

  Future<void> reload() {
    _day = '';
    _left = {};
    notifyListeners();
    return _loading = _load();
  }

  Future<void> _load() async {
    final saved = (await _db.allSettings())[_key];
    if (saved == null) return;
    try {
      final j = jsonDecode(saved) as Map<String, dynamic>;
      _left = {
        for (final g in (j['left'] as Map<String, dynamic>).entries)
          g.key: Map<String, int>.from(g.value as Map),
      };
      _day = j['day'] as String;
    } catch (_) {
      _left = {}; // unreadable: begin the day again
    }
    notifyListeners();
  }

  /// Times left of a dhikr that is said [repeat] times.
  int left(String group, int id, int repeat) =>
      (_day == _today ? _left[group] : null)?['$id'] ?? repeat;

  /// One repetition was said.
  Future<void> count(String group, int id, int repeat) async {
    final n = left(group, id, repeat);
    if (n == 0) return;
    if (_day != _today) {
      _day = _today;
      _left = {};
    }
    (_left[group] ??= {})['$id'] = n - 1;
    await _save();
  }

  /// Said as often as it should be, at once (the + in the list of the
  /// morning and the evening), or [undo]: not said yet.
  Future<void> finish(String group, int id, {bool undo = false}) async {
    if (_day != _today) {
      _day = _today;
      _left = {};
    }
    if (undo) {
      _left[group]?.remove('$id');
    } else {
      (_left[group] ??= {})['$id'] = 0;
    }
    await _save();
  }

  Future<void> restart(String group) async {
    _left.remove(group);
    await _save();
  }

  Future<void> _save() {
    notifyListeners();
    return _db.setSettings({
      _key: jsonEncode({'day': _day, 'left': _left}),
    });
  }
}
