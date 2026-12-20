import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/differ.dart';
import 'package:maanshe_quran/riwaya.dart';
import 'package:maanshe_quran/widgets/difference_pop.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Colouring what differs between Ad-Duri and Hafs.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  popTests();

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

  test('tasheel is not coloured; a dropped hamza is a place of its own',
      () async {
    // Hafs أَلَآ, Ad-Duri اَ۬لَآ
    final r = compare('\u0623\u064E\u0644\u064E\u0627\u0653',
        '\u0627\u06EC\u064E\u0644\u064E\u0627\u0653');
    expect(r.a.any((p) => p.$2) || r.b.any((p) => p.$2), isFalse);
    final baqarah = await QuranRepository.hafs.differences(2);
    expect(baqarah.where((d) => d.hafsAya == 13), isEmpty);
    final d = baqarah.firstWhere((d) => d.hafsAya == 31);
    // هَٰٓؤُلَآ / هَٰٓؤُلَآءِ: the whole ayah shows the next word, إِن
    expect(d.doori.split(' ').length, 1);
    expect(d.hafsWords, [(31, 11)]); // word 12 of 2:31
  });

  test('the words of each place are where the reader colours them', () async {
    for (var sura = 1; sura <= 114; sura++) {
      final doori = {
        for (final a in await QuranRepository.instance.surahAyahs(sura))
          a.aya: Riwaya.doori.show(a.text)
      };
      final hafs = {
        for (final a in await QuranRepository.hafs.surahAyahs(sura))
          a.aya: Riwaya.hafs.show(a.text)
      };
      for (final d in await QuranRepository.hafs.differences(sura)) {
        for (final (refs, text, ayat) in [
          (d.dooriWords, Riwaya.doori.show(d.doori), doori),
          (d.hafsWords, Riwaya.hafs.show(d.hafs), hafs),
        ]) {
          final words = [
            for (final (aya, w) in refs)
              () {
                final t = ayat[aya]!, r = wordRanges(t)[w];
                return t.substring(r.$1, r.$2);
              }(),
          ];
          expect(words.join(' '), text, reason: '$sura: $refs');
        }
      }
    }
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

/// A tap on a coloured word: a small box with what the other riwaya reads.
void popTests() {
  testWidgets('a coloured word shows the other riwaya', (tester) async {
    final d = (await tester.runAsync(() => QuranRepository.hafs.differences(2)))!
        .firstWhere((d) => d.hafsAya == 31);
    final hafs = Riwaya.hafs.show(
        (await tester.runAsync(() => QuranRepository.hafs.ayah(2, 31)))!.text);
    final (s, e) = wordRanges(hafs)[d.hafsWords.single.$2];
    final (aya, word) = d.dooriWords.first;

    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold();
    })));
    showDifferencePop(ctx,
        at: const Offset(200, 300),
        riwaya: Riwaya.doori,
        sura: 2,
        aya: aya,
        word: word);
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('differencePop')), findsOneWidget);
    expect(find.text(hafs.substring(s, e)), findsOneWidget);
    expect(find.text('Xafs · Caasim · 2:31'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10)); // outside: it closes
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('differencePop')), findsNothing);
  });
}
