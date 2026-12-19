import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/learn.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Learning to read: the letters, practice, and examples from the Quran text.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('28 letters, six of them never join', () {
    expect(letters.length, 28);
    expect(letters.where((l) => !l.joins).map((l) => l.char).join(),
        'ادذرزو');
    expect(letters[2].middle, '\u200Dت\u200D');
    expect(letters[7].first, 'د');
  });

  test('every question has four readings, one of them right', () {
    final qs = quiz(Mark.values, count: 200, random: Random(1));
    for (final q in qs) {
      expect(q.choices.toSet().length, 4);
      expect(q.choices.where((c) => c == q.answer).length, 1);
      expect(q.letter.char, isNot('ا'));
    }
    // short vowels: the other two short vowels are always among the choices
    for (final q in quiz(Mark.short, count: 50, random: Random(3))) {
      for (final m in Mark.short) {
        expect(q.choices, contains(reading(q.letter, m)));
      }
    }
    final ha = quiz([Mark.kasra], count: 300, random: Random(2))
        .firstWhere((q) => q.letter.char == 'ح');
    expect((ha.text, ha.answer), ('حِ', 'xi'));
    final en = quiz([Mark.longU], count: 300, random: Random(2), english: true)
        .firstWhere((q) => q.letter.char == 'ع');
    expect(en.answer, 'ʿuu');
  });

  test('each lesson finds its words in the Quran text', () async {
    for (final f in Feature.values) {
      final found = await examples(f);
      expect(found.length, 3, reason: '$f');
      for (final e in found) {
        final a = await QuranRepository.instance.ayah(e.sura, e.aya);
        expect(a!.text.contains(e.word), isTrue, reason: '$f $e');
      }
    }
    final shadda = await examples(Feature.shadda);
    expect(shadda.every((e) => e.word.contains('\u0651')), isTrue);
  });
}
