import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/differ.dart';
import 'package:maanshe_quran/riwaya.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Colouring what differs between Ad-Duri and Hafs.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('only the vowel: malik / maalik', () {
    final r = compare('مَٰلِكِ', 'مَلِكِ');
    expect(r.change, Change.vowels);
    expect(r.a.where((p) => p.$2).map((p) => p.$1).join(), 'مَٰ');
    expect(r.b.where((p) => p.$2).map((p) => p.$1).join(), 'مَ');
    expect(r.a.map((p) => p.$1).join(), 'مَٰلِكِ'); // nothing lost
  });

  test('the signs of imala and taqlil are not coloured', () {
    // Hafs مُوسَىٰٓ, Ad-Duri مُوسۭيٰٓ (taqlil sign, and ي for ى)
    final r = compare('\u0645\u064F\u0648\u0633\u064E\u0649\u0670\u0653',
        '\u0645\u064F\u0648\u0633\u06ED\u064A\u0670\u0653');
    expect(r.a.any((p) => p.$2) || r.b.any((p) => p.$2), isFalse);
  });

  test('tasheel is not coloured; a dropped hamza comes with the next word',
      () async {
    // Hafs أَلَآ, Ad-Duri اَ۬لَآ
    final r = compare('\u0623\u064E\u0644\u064E\u0627\u0653',
        '\u0627\u06EC\u064E\u0644\u064E\u0627\u0653');
    expect(r.a.any((p) => p.$2) || r.b.any((p) => p.$2), isFalse);
    final baqarah = await QuranRepository.hafs.differences(2);
    expect(baqarah.where((d) => d.hafsAya == 13), isEmpty);
    final d = baqarah.firstWhere((d) => d.hafsAya == 31);
    expect(d.doori.split(' ').length, 2); // هَٰٓؤُلَآ إِن
    expect(d.hafs.split(' ').last, d.doori.split(' ').last);
  });

  test('another letter, and a word only one has', () {
    expect(compare('قَالَ', 'قُلۡ').change, Change.letters);
    expect(compare('وَمَالِيَ', 'وَمَا لِيَ').change, Change.apart);
    final w = compare('بِسۡمِ', '');
    expect(w.change, Change.word);
    expect(w.b, isEmpty);
  });

  test('every place of the data is compared without losing a letter',
      () async {
    final counts = <Change, int>{};
    for (var sura = 1; sura <= 114; sura++) {
      for (final d in await QuranRepository.hafs.differences(sura)) {
        final h = Riwaya.hafs.show(d.hafs), a = Riwaya.doori.show(d.doori);
        final r = compare(h, a);
        expect(r.a.map((p) => p.$1).join(), h);
        expect(r.b.map((p) => p.$1).join(), a);
        if (r.change != Change.word) { // apart: coloured whole
          expect(r.a.any((p) => p.$2) || r.b.any((p) => p.$2), isTrue,
              reason: '$sura: $h / $a');
        }
        counts[r.change] = (counts[r.change] ?? 0) + 1;
      }
    }
    // ignore: avoid_print
    print('differences by kind: $counts');
    expect(counts.values.fold(0, (a, b) => a + b), 1522);
  });
}
