import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/learn.dart';
import 'package:maanshe_quran/learn_progress.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/screens/learn_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Learning to read: the letters, practice, and examples from the Quran text.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Its own database: the test files run at the same time.
    final dir = await Directory.systemTemp.createTemp('maanshe_learn');
    await databaseFactory.setDatabasesPath(dir.path);
    // without them every letter is a wide square
    for (final (family, path) in [
      (quranFont, 'assets/fonts/doori.9.ttf'),
      (arabicUiFont, 'assets/fonts/amiri-bold-arabic.ttf'),
      ('Roboto', r'C:\Windows\Fonts\arial.ttf'),
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
          .load();
    }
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

  test('sukun and shadda: four readings, one of them right', () {
    for (final q in [
      ...sukunQuiz(count: 200, random: Random(4)),
      ...shaddaQuiz(count: 200, random: Random(5), english: true),
      ...mixedQuiz(random: Random(6)),
    ]) {
      expect(q.choices.toSet().length, 4, reason: '${q.text} ${q.choices}');
      expect(q.choices, contains(q.answer));
    }
    final b = sukunQuiz(count: 400, random: Random(7))
        .firstWhere((q) => q.text == 'أَب\u0652');
    expect(b.answer, 'ab');
    expect(b.choices, unorderedEquals(['ab', 'ib', 'ub', 'aba']));
    final bb = shaddaQuiz(count: 400, random: Random(8))
        .firstWhere((q) => q.text == 'أَب\u0651\u064F');
    expect(bb.answer, 'abbu');
    expect(bb.choices, unorderedEquals(['abba', 'abbi', 'abbu', 'abu']));
    expect(mixedQuiz(random: Random(9)).length, 10);
  });

  testWidgets('a lesson is done, the next one opens, and the list goes on '
      'from there', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> tap(String key) async {
      final f = find.byKey(Key(key));
      if (f.evaluate().isEmpty) {
        await tester.scrollUntilVisible(f, 300,
            scrollable: find.byType(Scrollable).first);
      }
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await settle();
    }

    final c = AppController();
    await tester.runAsync(c.load);
    await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.dark),
        builder: (_, child) => L10n(lang: AppLang.en, child: child!),
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => openLearn(context, c),
                child: const Text('open')))));
    await tester.tap(find.text('open'));
    await settle();
    expect(find.byKey(const Key('here')), findsNothing);
    await tap('lesson0');
    await tap('nextLesson'); // to the short vowels
    expect(find.text('Short vowels'), findsOneWidget);
    await tap('nextLesson'); // to sukun
    await tap('practice');
    // all right
    for (var i = 0; i < 10; i++) {
      final text = tester.widget<Text>(find.byKey(const Key('syllable'))).data!;
      final l = letters.firstWhere((l) => text[text.length - 2] == l.char);
      final v = {'أ\u064E': 'a', 'إ\u0650': 'i', 'أ\u064F': 'u'}[
          text.substring(0, 2)]!;
      await tester.tap(find.byKey(Key('choice $v${l.soundIn(true)}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('next')));
      await tester.pump();
    }
    expect(find.text('10 / 10'), findsOneWidget);
    await tap('nextLesson');
    expect(find.text('Long vowels'), findsOneWidget);
    await tester.pageBack();
    await settle();
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(Key('done$i')), findsOneWidget);
    }
    expect(find.byKey(const Key('done3')), findsNothing);
    expect(
        find.descendant(
            of: find.byKey(const Key('lesson3')),
            matching: find.byKey(const Key('here'))),
        findsOneWidget);
    // kept
    LearnProgress.instance.done = const {};
    await tester.runAsync(LearnProgress.instance.load);
    expect(LearnProgress.instance.done, {0, 1, 2});
    expect(tester.takeException(), isNull);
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
