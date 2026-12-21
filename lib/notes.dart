import 'package:flutter/foundation.dart';

import 'db/app_database.dart';
import 'riwaya.dart';

/// The user's own words to an ayah, kept in the user database.
class Notes extends ChangeNotifier {
  static final Notes instance = Notes();
  static const maxLength = 1000;

  final _db = AppDatabase.instance;
  final _all = <Riwaya, Map<(int, int), String>>{
    for (final r in Riwaya.values) r: {},
  };
  bool _loaded = false;

  Future<void> load() async {
    for (final r in Riwaya.values) {
      _all[r] = await _db.notes(r);
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> loadOnce() async {
    if (!_loaded) await load();
  }

  /// Of both riwayat, in the order of the Quran.
  List<({Riwaya riwaya, int sura, int aya, String text})> get all => [
        for (final MapEntry(key: r, value: notes) in _all.entries)
          for (final MapEntry(key: (sura, aya), value: text) in notes.entries)
            (riwaya: r, sura: sura, aya: aya, text: text),
      ]..sort((a, b) => a.sura != b.sura
          ? a.sura - b.sura
          : a.aya != b.aya
              ? a.aya - b.aya
              : a.riwaya.index - b.riwaya.index);

  String? of(int sura, int aya, [Riwaya riwaya = Riwaya.doori]) =>
      _all[riwaya]![(sura, aya)];

  /// Nothing written removes the note.
  Future<void> save(int sura, int aya, String text,
      [Riwaya riwaya = Riwaya.doori]) async {
    final words = text.trim();
    if (words.isEmpty) {
      _all[riwaya]!.remove((sura, aya));
      notifyListeners();
      await _db.deleteNote(sura, aya, riwaya);
    } else {
      _all[riwaya]![(sura, aya)] = words;
      notifyListeners();
      await _db.saveNote(sura, aya, words, riwaya);
    }
  }
}
