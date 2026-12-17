import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'db/app_database.dart';

/// Bookmarked adhkar, newest first, kept in the settings table. Each is known
/// by its group ("morning", or "hisn_28" for a chapter of Hisn al-Muslim) and
/// its number in the source.
class DhikrBookmarks extends ChangeNotifier {
  static final DhikrBookmarks instance = DhikrBookmarks();

  static const _key = 'dhikr_bookmarks';
  final _db = AppDatabase.instance;
  List<(String, int)> _all = [];
  Future<void>? _loading;

  List<(String, int)> get all => List.unmodifiable(_all);
  bool has(String group, int id) => _all.contains((group, id));

  Future<void> load() => _loading ??= _load();

  Future<void> reload() {
    _all = [];
    notifyListeners();
    return _loading = _load();
  }

  Future<void> _load() async {
    final saved = (await _db.allSettings())[_key];
    if (saved == null) return;
    _all = [
      for (final b in jsonDecode(saved) as List)
        ((b as List)[0] as String, b[1] as int),
    ];
    notifyListeners();
  }

  /// Adds it, or removes it when it is there. Returns the new state.
  Future<bool> toggle(String group, int id) async {
    await load(); // never save over a list that is not read yet
    final b = (group, id);
    final added = !_all.remove(b);
    if (added) _all.insert(0, b);
    notifyListeners();
    await _db.setSettings({
      _key: jsonEncode([
        for (final (g, i) in _all) [g, i],
      ]),
    });
    return added;
  }
}
