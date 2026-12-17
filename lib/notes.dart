import 'package:flutter/foundation.dart';

import 'db/app_database.dart';

/// The user's own words to an ayah, kept in the user database.
class Notes extends ChangeNotifier {
  static final Notes instance = Notes();
  static const maxLength = 1000;

  final _db = AppDatabase.instance;
  Map<(int, int), String> _all = {};
  bool _loaded = false;

  Future<void> load() async {
    _all = await _db.notes();
    _loaded = true;
    notifyListeners();
  }

  Future<void> loadOnce() async {
    if (!_loaded) await load();
  }

  /// In the order of the Quran.
  List<((int, int), String)> get all {
    final keys = _all.keys.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final k in keys) (k, _all[k]!)];
  }

  String? of(int sura, int aya) => _all[(sura, aya)];

  /// Nothing written removes the note.
  Future<void> save(int sura, int aya, String text) async {
    final words = text.trim();
    if (words.isEmpty) {
      _all.remove((sura, aya));
      notifyListeners();
      await _db.deleteNote(sura, aya);
    } else {
      _all[(sura, aya)] = words;
      notifyListeners();
      await _db.saveNote(sura, aya, words);
    }
  }
}
