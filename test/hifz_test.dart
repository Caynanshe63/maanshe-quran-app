import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/backup.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/hifz.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/widgets/hidden_ayah.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Memorising: when an ayah comes back, and the screens.
void main() {
  var now = DateTime(2026, 3, 27, 9);
  late AppController c;
  final h = Hifz.instance;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(
              File('assets/fonts/roboto-regular.ttf').readAsBytesSync()))))
        .load();
    final dir = await Directory.systemTemp.createTemp('maanshe_hifz');
    await databaseFactory.setDatabasesPath(dir.path);
    // A phone with the version before, with a note.
    final old = await openDatabase(p.join(dir.path, 'maanshe_user.db'),
        version: 3, onCreate: (db, _) async {
      await db.execute('CREATE TABLE bookmarks(id INTEGER PRIMARY KEY '
          'AUTOINCREMENT, sura INTEGER NOT NULL, aya INTEGER NOT NULL, page '
          'INTEGER NOT NULL, created_at INTEGER NOT NULL, UNIQUE(sura, aya))');
      await db.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      await db.execute('CREATE TABLE wird_days(day TEXT PRIMARY KEY, '
          'from_id INTEGER NOT NULL, to_id INTEGER NOT NULL)');
      await db.execute('CREATE TABLE wird_parts(id INTEGER PRIMARY KEY '
          'AUTOINCREMENT, day TEXT NOT NULL, from_id INTEGER NOT NULL, '
          'to_id INTEGER NOT NULL)');
      await db.execute('CREATE TABLE notes(sura INTEGER NOT NULL, aya INTEGER '
          'NOT NULL, text TEXT NOT NULL, updated_at INTEGER NOT NULL, '
          'PRIMARY KEY(sura, aya))');
      await db.insert(
          'notes', {'sura': 1, 'aya': 2, 'text': 'kept', 'updated_at': 1});
    });
    await old.close();
    c = AppController(now: () => now);
    await c.load();
    await c.setLang(AppLang.en);
    await h.load();
  });

  test('remembered ayat come back later and later, missed ones at once',
      () async {
    expect((await AppDatabase.instance.notes())[(1, 2)], 'kept');
    const a = (112, 1);
    var day = DateTime(2026, 3, 27); // over a daylight saving change
    expect(h.dueOn(day), isEmpty);
    for (final gap in [1, 3, 7, 14, 30, 60, 60]) {
      await h.answer(a, day, remembered: true);
      expect(h.dueOn(DateTime(day.year, day.month, day.day + gap - 1)),
          isEmpty);
      // once more on the same day changes nothing
      final was = h.of(112, 1);
      await h.answer(a, day, remembered: true);
      expect(h.of(112, 1), was);
      day = DateTime(day.year, day.month, day.day + gap);
      expect(h.dueOn(day), [a]);
    }
    await h.answer(a, day, remembered: false);
    expect(h.known, 0);
    expect(h.surahs[112], (known: 0, weak: 1, next: Hifz.day(day)));
    expect(h.dueOn(day), [a]); // still to be said today
    await h.answer(a, day, remembered: true);
    expect(h.dueOn(day), isEmpty);
    expect(h.dueOn(DateTime(day.year, day.month, day.day + 1)), [a]);
    await h.load();
    expect(h.of(112, 1)!.level, 1);
    await h.put({a: null});
  });

  test('a long surah that was known comes back over two weeks', () async {
    final today = DateTime(2026, 3, 27);
    await h.answer((2, 5), today, remembered: false);
    final fresh = await h
        .addKnown([for (var i = 1; i <= 285; i++) (2, i)], today);
    expect(fresh.length, 284);
    expect(h.of(2, 5)!.level, 0); // the mistake stays
    expect(h.known, 284);
    expect(h.dueOn(today), [(2, 5)]);
    var before = 1;
    for (var d = 1; d <= 14; d++) {
      final n = h.dueOn(DateTime(2026, 3, 27 + d)).length;
      expect(n - before, inInclusiveRange(20, 21));
      before = n;
    }
    expect(before, 285);

    final copy = await Backup.write();
    await AppDatabase.instance
        .import({'bookmarks': [], 'settings': [], 'wird_days': []});
    await h.load();
    expect(h.known, 0);
    expect(await Backup.read(copy, c), isTrue);
    expect(h.known, 284);
    await h.put({for (var i = 1; i <= 285; i++) (2, i): null});
    await h.load();
    expect(h.surahs, isEmpty);
  });

  test('the next lesson goes on where the last one ended', () async {
    final today = DateTime(2026, 3, 27);
    int ayat(int n) => c.surah(n).ayahCount;
    await h.setSura(78);
    expect(h.nextLesson(today, ayat), [for (var a = 1; a <= 5; a++) (78, a)]);
    await h.learned((78, 1), today);
    await h.learned((78, 2), today);
    // what is left of the day
    expect(h.nextLesson(today, ayat), [(78, 3), (78, 4), (78, 5)]);
    await h.load();
    expect(h.learnedOn(today), 2);
    expect(h.learnedOn(DateTime(2026, 3, 28)), 0);

    // 112 whole: the one before it; 2 whole: the one after it
    await h.setSura(112);
    await h.addKnown([for (var a = 1; a <= ayat(112); a++) (112, a)], today);
    expect(h.nextSura(ayat), 111);
    await h.setSura(2);
    await h.addKnown([for (var a = 1; a <= ayat(2); a++) (2, a)], today);
    expect(h.nextSura(ayat), 3);
    await h.addKnown([
      for (var n = 1; n <= 114; n++)
        for (var a = 1; a <= ayat(n); a++) (n, a),
    ], today);
    expect(h.nextSura(ayat), isNull);
    expect(h.nextLesson(DateTime(2026, 3, 28), ayat), isEmpty);
    await AppDatabase.instance
        .import({'bookmarks': [], 'settings': [], 'wird_days': []});
    await h.load();
  });

  testWidgets('choose, say, miss, take back and repeat', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await settle();
    }

    String number(String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;
    final next = find.byKey(const Key('lessonNext'));
    await tester.pumpWidget(MaansheQuranApp(controller: c));
    await settle();
    // in the card of today, below the last place read and the days
    await tester.scrollUntilVisible(find.text('Start memorising'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
    await settle();
    await tap(find.text('Start memorising').hitTestable());
    await tap(find.text('Memorise a surah or a page'));

    // the lesson: Al-Fatihah whole, two more than the five of a day
    await tap(find.text('Start the lesson · 7 ayat'));
    for (var i = 1; i <= 7; i++) {
      expect(find.text('$i / 7'), findsOneWidget);
      expect(find.byKey(Key('text 1:$i')), findsOneWidget); // read
      await tap(next);
      if (find.byType(AyahWithGaps).evaluate().isNotEmpty) await tap(next);
      expect(find.byKey(Key('text 1:$i')), findsNothing); // by heart
      await tap(find.text('Show'));
      expect(find.byKey(Key('text 1:$i')), findsOneWidget);
      if (i == 2) {
        await tap(find.text('Read again'));
        expect(h.of(1, 2), isNull); // not known before the last step
        await tap(find.text('By heart'));
        await tap(find.text('Show'));
      }
      await tap(find.text('I know it'));
      if (i > 1) {
        // together with the ones before it
        expect(find.byType(CoveredLines), findsNWidgets(i > 5 ? 5 : i));
        await tap(find.text('Show'));
        await tap(find.text('I know it'));
      }
      expect(h.of(1, i)!.level, 1);
    }
    expect(find.text('New ayat you know: 7'), findsOneWidget);
    await tap(find.text('Finish'));
    expect(find.text('Done for today'), findsOneWidget);
    expect(number('known'), '7');
    expect(number('whole'), '1');
    await tester.scrollUntilVisible(find.text('Review: Tomorrow'), 300,
        scrollable: find.byType(Scrollable).first);

    // the next day: the review, all on one page
    now = DateTime(2026, 3, 28, 9);
    c.wird.refreshDay();
    await settle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
    await settle();
    expect(number('due'), '7 ayat');
    // after Al-Fatihah comes An-Nas
    expect(number('lesson'), 'An-Nas 1–6');
    await tap(find.text('Start the review'));
    expect(find.text('1 / 1'), findsOneWidget);
    await tap(find.text('First words'));
    await tap(find.text('Show all'));
    await tap(find.byKey(const Key('ayah 1:1')));
    await tap(find.byKey(const Key('ayah 1:2')));
    await tap(find.byKey(const Key('ayah 1:2'))); // it was right after all
    await tap(find.text('Next · mistakes: 1'));
    expect(find.text('You remembered 6 of 7'), findsOneWidget);
    expect(h.of(1, 1)!.level, 0);
    expect(h.of(1, 2)!.level, 2);
    await tap(find.byTooltip('Undo'));
    expect(h.of(1, 1)!.level, 1);
    expect(h.of(1, 2)!.level, 1);
    await tap(find.text('Show all'));
    await tap(find.byKey(const Key('ayah 1:1')));
    await tap(find.byKey(const Key('reviewNext')));
    await tap(find.text('Repeat the mistakes (1)'));
    await tap(find.text('Show all'));
    await tap(find.text('All without a mistake'));
    await tap(find.text('Finish'));
    expect(find.byKey(const Key('due')), findsNothing);

    // another number of new ayat each day
    await tap(find.byKey(const Key('daily')));
    await tap(find.text('3'));
    expect(number('lesson'), 'An-Nas 1–3');

    await tester.scrollUntilVisible(find.byKey(const Key('surah 1')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await settle();
    await tap(find.byKey(const Key('map')));
    await tester.scrollUntilVisible(find.byKey(const Key('map 114')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.scrollUntilVisible(find.byKey(const Key('surah 1')), -200,
        scrollable: find.byType(Scrollable).first);
    await settle();
    await tap(find.byKey(const Key('surah 1')));
    await tap(find.text('Take off the list'));
    await tap(find.text('Delete'));
    expect(find.byKey(const Key('surah 1')), findsNothing);

    // by page, known already
    await tap(find.text('Memorise a surah or a page'));
    await tap(find.text('Page').first);
    await tap(find.text('I know them already'));
    expect(number('known'), '7');
    await tap(find.text('Undo'));
    expect(find.byKey(const Key('known')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
