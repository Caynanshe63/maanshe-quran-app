import '../riwaya.dart';
import 'quran_repository.dart';

/// The words where Ad-Duri and Hafs differ, for the reader of each: by ayah,
/// the words (counted from 0, as [wordRanges] counts them) to colour.
class DifferenceMarks {
  DifferenceMarks._();
  static final instance = DifferenceMarks._();

  final _cache = <(Riwaya, int), Map<int, Set<int>>>{};

  /// What was read before, to show it without waiting.
  Map<int, Set<int>>? read(Riwaya r, int sura) => _cache[(r, sura)];

  Future<Map<int, Set<int>>> of(Riwaya r, int sura) async {
    final known = _cache[(r, sura)];
    if (known != null) return known;
    final out = <int, Set<int>>{};
    for (final d in await QuranRepository.hafs.differences(sura)) {
      for (final (aya, word) in r == Riwaya.hafs ? d.hafsWords : d.dooriWords) {
        (out[aya] ??= {}).add(word);
      }
    }
    return _cache[(r, sura)] = out;
  }

  /// The place that word [word] of ayah [aya] is in, in the text of [r].
  Future<Difference?> place(Riwaya r, int sura, int aya, int word) async {
    for (final d in await QuranRepository.hafs.differences(sura)) {
      if ((r == Riwaya.hafs ? d.hafsWords : d.dooriWords)
          .contains((aya, word))) {
        return d;
      }
    }
    return null;
  }
}
