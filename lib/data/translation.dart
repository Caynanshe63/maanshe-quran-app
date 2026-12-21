import 'package:sqflite/sqflite.dart';

import '../riwaya.dart';
import 'bundled_db.dart';

/// The meaning of one Hafs ayah in Somali, with its footnotes ("[1] …").
typedef Meaning = ({int aya, String text, String footnotes});

/// The Somali translation of the meanings of the Quran by Abdullah Hasan
/// Yaqoub, from QuranEnc.com, shown unchanged (assets/quran/somali_yacob.db,
/// built by tool/build_translation.py). It counts the ayat as Hafs does; an
/// Ad-Duri ayah shows every Hafs ayah that has words in it.
class Translation {
  Translation._();
  static final instance = Translation._();

  /// Shown with the translation, as QuranEnc asks.
  static const version = 'V1.0.27';

  Database? _db;
  Future<Database> get _open async => _db ??= await openBundled(
      'assets/quran/somali_yacob.db', 'quranenc_somali_yacob_v1_0_27.db');

  final _cache = <(Riwaya, int), Map<int, List<Meaning>>>{};

  /// What was read before, to show it without waiting.
  Map<int, List<Meaning>>? readSurah(Riwaya r, int sura) => _cache[(r, sura)];

  /// The ayah of [to] with the words of ayah [aya] of the other riwaya; the
  /// first, should they be in more than one.
  Future<int> ayahIn(Riwaya to, int sura, int aya) async {
    final doori = await surah(Riwaya.doori, sura);
    if (to == Riwaya.hafs) return doori[aya]?.first.aya ?? 1;
    for (final MapEntry(:key, :value) in doori.entries) {
      if (value.any((m) => m.aya == aya)) return key;
    }
    return 1; // the basmala of Al-Fatihah, which Ad-Duri does not count
  }

  /// The meanings of a surah, by the ayah number of [r].
  Future<Map<int, List<Meaning>>> surah(Riwaya r, int sura) async {
    final cached = _cache[(r, sura)];
    if (cached != null) return cached;
    final db = await _open;
    final rows = r == Riwaya.hafs
        ? await db.rawQuery(
            'SELECT aya AS shown, aya, text, footnotes FROM translation '
            'WHERE sura = ? ORDER BY aya',
            [sura])
        : await db.rawQuery(
            'SELECT d.doori_aya AS shown, t.aya, t.text, t.footnotes '
            'FROM doori d JOIN translation t '
            'ON t.sura = d.sura AND t.aya = d.hafs_aya '
            'WHERE d.sura = ? ORDER BY d.doori_aya, t.aya',
            [sura]);
    final out = <int, List<Meaning>>{};
    for (final row in rows) {
      (out[row['shown'] as int] ??= []).add((
        aya: row['aya'] as int,
        text: row['text'] as String,
        footnotes: row['footnotes'] as String,
      ));
    }
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return _cache[(r, sura)] = out;
  }
}
