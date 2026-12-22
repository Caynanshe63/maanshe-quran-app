import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/data/arabic.dart';
import 'package:maanshe_quran/data/daily_dua.dart';
import 'package:maanshe_quran/data/hizb.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/wird.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var now = DateTime(2026, 3, 28, 21);
  late AppController c;

  String at(WirdController w) =>
      '${w.from!.sura}:${w.from!.aya}-${w.to!.sura}:${w.to!.aya}';

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('maanshe_wird');
    await databaseFactory.setDatabasesPath(dir.path);
    // A phone that already has the app: user database of version 1.
    final old = await openDatabase(p.join(dir.path, 'maanshe_user.db'),
        version: 1, onCreate: (db, _) async {
      await db.execute('CREATE TABLE bookmarks(id INTEGER PRIMARY KEY '
          'AUTOINCREMENT, sura INTEGER NOT NULL, aya INTEGER NOT NULL, page '
          'INTEGER NOT NULL, created_at INTEGER NOT NULL, UNIQUE(sura, aya))');
      await db.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      await db.insert('bookmarks',
          {'sura': 18, 'aya': 10, 'page': 294, 'created_at': 1});
      await db.insert('settings', {'key': 'last_sura', 'value': '18'});
    });
    await old.close();
    c = AppController(now: () => now);
    await c.load();
    expect(c.lang.value, AppLang.so);
    await c.setLang(AppLang.en);
  });

  test('an older user database keeps its data', () async {
    expect((await AppDatabase.instance.bookmarks()).single.sura, 18);
    expect(c.position.sura, 18);
    expect(c.wird.isSet, isFalse);
    expect(c.wird.streak, 0);
  });

  test('alif of wasl is only drawn differently', () async {
    final db = await QuranRepository.instance.db;
    final rows = await db.query('ayahs', columns: ['text'], orderBy: 'id');
    var n = 0;
    for (final r in rows) {
      final text = r['text'] as String, shown = showWasl(text);
      final alifs = 'ٱ'.allMatches(shown).length;
      n += alifs;
      expect('ا'.allMatches(shown).length + alifs,
          'ا'.allMatches(text).length);
      // every other letter and mark is still there, in its place
      String rest(String s) =>
          s.replaceAll(RegExp('[اٱ][َ-ِ۪۬۟]*'), '|');
      expect(rest(shown), rest(text.replaceAll('\u06E4', '')));
    }
    // the places checked against the PDF
    expect(n, 13484);
    expect(showWasl('بِّالۡ'),
        'بِّٱلۡ');
    // an eased hamza (dot before the vowel) is no wasl
    expect(showWasl('اَ۬لَا'),
        'اَ۬لَا');
  });

  test('hizb table follows the juz and the marks of the mushaf', () async {
    final db = await QuranRepository.instance.db;
    final juz = await db.rawQuery(
        'SELECT MIN(id) AS id FROM ayahs GROUP BY juz ORDER BY juz');
    expect(hizbStarts.length, 60);
    var last = 0;
    for (var i = 0; i < 60; i++) {
      final (s, a) = hizbStarts[i];
      final id = c.wird.idOf(s, a);
      expect(id, greaterThan(last));
      last = id;
      final ayah = await QuranRepository.instance.ayahById(id);
      // every hizb and juz begins at a sign of the mushaf, or a surah;
      // juz 7 where it begins in Hafs, at "latajidanna"
      expect(a == 1 || ayah.text.contains('۞') || (s, a) == (5, 84), isTrue,
          reason: '$s:$a');
      if (i.isEven) {
        expect(id, juz[i ~/ 2]['id'], reason: 'juz ${i ~/ 2 + 1}');
      } else {
        expect((ayah.sura, ayah.aya), (s, a));
      }
    }
  });

  test('the hizb of an ayah', () {
    expect(hizbOf(1, 1), 1);
    expect(hizbOf(2, 73), 1);
    expect(hizbOf(2, 74), 2);
    expect(hizbOf(9, 94), 20);
    expect(hizbOf(9, 95), 21);
    expect(hizbOf(114, 6), 60);
  });

  test('parts for every unit', () async {
    final w = c.wird;
    await w.setGoal(WirdUnit.ayah, 5, startId: 1);
    expect(at(w), '1:1-1:5');
    await w.setGoal(WirdUnit.page, 2);
    expect((w.from!.page, w.endPage), (1, 2));
    await w.setGoal(WirdUnit.hizb, 1);
    expect(at(w), '1:1-2:73');
    await w.setGoal(WirdUnit.juz, 1);
    expect(at(w), '1:1-2:140');
    await w.setGoal(WirdUnit.juz, 30);
    expect(at(w), '1:1-114:6');
  });

  test('whole Quran is covered without gaps, page by page', () async {
    final w = c.wird;
    var start = 1, days = 0;
    while (start <= totalAyat) {
      final end = await w.endFor(WirdUnit.page, 1, start);
      expect(end, greaterThanOrEqualTo(start));
      start = end + 1;
      days++;
    }
    expect(days, inInclusiveRange(590, totalPages));
  });

  test('streak: continues next day, survives undo, breaks on a missed day',
      () async {
    final w = c.wird;
    await w.setGoal(WirdUnit.ayah, 5, startId: 1);
    await w.complete(); // 28 March
    expect(w.streak, 1);
    expect(w.doneToday, isTrue);
    expect(at(w), '1:6-2:3'); // tomorrow starts where today ended

    now = DateTime(2026, 3, 29, 0, 5); // also a daylight saving change
    w.refreshDay();
    expect(w.doneToday, isFalse);
    expect(w.streak, 1);
    final undo = await w.complete();
    expect(w.streak, 2);
    await undo();
    expect(w.streak, 1);
    expect(at(w), '1:6-2:3');
    await w.complete();
    now = DateTime(2026, 3, 30, 9);
    await w.complete();
    expect(w.streak, 3);
    final next = at(w);

    now = DateTime(2026, 4, 1, 9); // 31 March was missed
    expect(w.streak, 0);
    expect(w.bestStreak, 3);
    expect(at(w), next); // but the place is kept
    await w.complete();
    expect(w.streak, 1);

    // everything is still there after a restart
    final again = AppController(now: () => now);
    await again.load();
    expect(again.wird.streak, 1);
    expect(again.wird.bestStreak, 3);
    expect(at(again.wird), at(w));
    expect((again.wird.unit, again.wird.count), (WirdUnit.ayah, 5));
    expect(again.lang.value, AppLang.en);
  });

  test('finishing the Quran starts again and counts a khatma', () async {
    final w = c.wird;
    await w.setGoal(WirdUnit.juz, 1, startId: w.idOf(78, 1));
    expect(at(w), '78:1-114:6');
    await w.complete();
    expect(w.khatmas, 1);
    expect(at(w), '1:1-2:140');
  });

  test('Quran passages in the adhkar are the text of the database', () async {
    final groups = jsonDecode(
        await File('assets/adhkar/adhkar.json').readAsString()) as List;
    final db = await QuranRepository.instance.db;
    final rows = await db.query('ayahs', columns: ['text'], orderBy: 'id');
    final all =
        '${c.basmala} ${rows.map((r) => r['text'] as String).join(' ')}';
    var passages = 0;
    for (final g in groups) {
      for (final i in g['items'] as List) {
        for (final part in i['parts'] as List) {
          final q = part['q'] as String?;
          if (q != null) {
            passages++;
            expect(all.contains(q), isTrue, reason: '${g['id']} ${i['id']}');
          }
          expect('${part['t'] ?? part['n'] ?? ''}'.contains('﴿'), isFalse);
        }
      }
    }
    expect(passages, greaterThan(20));

    final duas = await loadDailyDuas();
    for (final d in duas.where((d) => d.sura != null)) {
      expect(all.contains(d.text), isTrue, reason: '${d.sura}:${d.aya}');
    }
    // another dua every day, also over a month and a clock change
    final texts = [
      for (var i = 0; i < duas.length; i++)
        duaFor(DateTime(2026, 3, 10 + i), duas).text,
    ];
    expect(texts.toSet().length, duas.length);
  });

  testWidgets('set a goal, read the wird, press Done', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    now = DateTime(2026, 4, 2, 9);
    await tester.runAsync(() => c.setMode(ReadingMode.mushaf));
    await tester.pumpWidget(MaansheQuranApp(controller: c));
    await settle();
    await tester.scrollUntilVisible(find.byKey(const Key('streak')), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('streak')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('streak'))).data, '1');

    // choices: language, then reading mode
    await tester.tap(find.text('Settings'));
    await settle();
    await tester.tap(find.text('Soomaali').hitTestable());
    await settle();
    expect(c.lang.value, AppLang.so);
    await tester.tap(find.text('English').hitTestable());
    await settle();
    expect(c.lang.value, AppLang.en);
    await tester.tap(find.byKey(const Key('reading')));
    await settle();
    await tester.tap(find.text('Ayah by Ayah').hitTestable());
    await settle();
    expect(c.mode, ReadingMode.ayah);
    await tester.tap(find.text('Mushaf').hitTestable());
    await settle();
    expect(c.mode, ReadingMode.mushaf);
    for (final k in ['sample', 'meaningSwitch', 'diffSwitch', 'nightSwitch']) {
      expect(find.byKey(Key(k)), findsOneWidget);
    }
    // night reading: on, kept, and off again
    await tester.ensureVisible(find.byKey(const Key('nightSwitch')));
    await tester.tap(find.byKey(const Key('nightSwitch')));
    await settle();
    expect(c.nightReading, isTrue);
    expect((await tester.runAsync(AppDatabase.instance.allSettings))!['night_reading'],
        '1');
    await tester.tap(find.byKey(const Key('nightSwitch')));
    await settle();
    expect(c.nightReading, isFalse);
    await tester.pageBack();
    await settle();
    await tester.tap(find.text('Home').first);
    await settle();

    await tester.tap(find.text('Settings').last);
    await settle();
    await tester.ensureVisible(find.byKey(const Key('plan')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('plan')));
    await settle();
    await tester.tap(find.text('Pages'));
    await settle();
    expect(find.text('2 pages'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle();
    await tester.tap(find.text('Home').last);
    await settle();
    await tester.scrollUntilVisible(find.text('Today’s plan · 2 pages'), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(find.text('Today’s plan · 2 pages'), findsOneWidget);

    // only the two pages of the wird are there
    await tester.tap(find.text('Read'));
    await settle();
    expect(find.textContaining('1 / 2'), findsOneWidget);
    expect(find.textContaining('604'), findsNothing);
    expect(find.text('Finish'), findsNothing);
    await tester.tap(find.byTooltip('Next page'));
    await settle();
    expect(find.byTooltip('Next page'), findsNothing);
    await tester.fling(find.byType(PageView), const Offset(400, 0), 2000);
    await settle();
    expect(c.position.page, 2);
    await tester.tap(find.text('Finish'));
    await tester.tap(find.text('Finish')); // a double tap counts once
    await settle();
    expect(c.wird.streak, 2);
    expect((c.wird.from!.page, c.wird.endPage), (3, 4));
    expect(find.text('Congratulations!'), findsOneWidget);
    expect(find.textContaining('2 pages'), findsWidgets);
    expect(find.text('Streak: 2 days'), findsOneWidget);
    // taking it back, then finishing again
    await tester.tap(find.text('Not finished yet'));
    await settle();
    expect(c.wird.streak, 1);
    expect((c.wird.from!.page, c.wird.endPage), (1, 2));
    await tester.tap(find.text('Finish'));
    await settle();

    // Continue: the whole mushaf from the next page, the plan stays as it is
    await tester.tap(find.text('Continue').hitTestable());
    await settle();
    expect(find.text('Congratulations!'), findsNothing);
    expect(find.textContaining('Page 3 / 604'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Next page'));
      await settle();
    }
    expect(find.textContaining('Page 5 / 604'), findsOneWidget);
    expect(find.text('Finish'), findsNothing);
    expect((c.wird.from!.page, c.wird.endPage), (3, 4));
    expect(c.wird.started, isFalse);
    expect(c.wird.reachedEnd, isFalse);
    await tester.pageBack();
    await settle();

    // Ayah by Ayah: the list holds only the wird; Stop goes home
    now = DateTime(2026, 4, 3, 9);
    c.wird.refreshDay();
    await tester.runAsync(() => c.setMode(ReadingMode.ayah));
    await tester.runAsync(
        () => c.wird.setGoal(WirdUnit.ayah, 2, startId: c.wird.idOf(2, 283)));
    await settle();
    await tester.tap(find.text('Read'));
    await settle();
    expect(find.text('2:282'), findsNothing);
    expect(find.text('2:283'), findsOneWidget);
    for (var i = 0; i < 15 && find.text('Finish').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
      await settle();
    }
    expect(find.textContaining('Surah '), findsNothing);
    await tester.tap(find.text('Finish'));
    await settle();
    await tester.tap(find.text('Stop'));
    await settle();
    // Home is still scrolled down to the plan: the days are above it
    await tester.scrollUntilVisible(find.byKey(const Key('streak')), -300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('streak')));
    await tester.pump();
    expect(find.byKey(const Key('streak')), findsOneWidget);
    expect(c.wird.streak, 3);
    expect(find.text('Read'), findsNothing); // today is done

    // 3 April 2026 is a Friday: Al-Kahf; the next day a dua
    expect(find.byKey(const Key('dua')), findsNothing);
    final home = find.byType(Scrollable).first;
    await tester.drag(home, const Offset(0, -600));
    await settle();
    await tester.tap(find.text('Read Surah Al-Kahf'));
    await settle();
    expect((c.position.sura, c.position.aya), (18, 1));
    await tester.pageBack();
    await settle();
    now = DateTime(2026, 4, 4, 9);
    c.wird.refreshDay();
    await settle();
    expect(find.byKey(const Key('dua')), findsOneWidget);
    expect(find.text('Read Surah Al-Kahf'), findsNothing);
    await tester.drag(home, const Offset(0, 900));
    now = DateTime(2026, 4, 3, 9);
    c.wird.refreshDay();
    await settle();

    // Reset: no plan, the streak stays, a new plan starts at once
    await tester.tap(find.text('Settings').last);
    await settle();
    await tester.ensureVisible(find.byKey(const Key('plan')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('plan')));
    await settle();
    await tester.tap(find.text('Reset plan'));
    await settle();
    await tester.tap(find.text('Reset'));
    await settle();
    await tester.tap(find.text('Home').last);
    await settle();
    expect(c.wird.isSet, isFalse);
    expect(c.wird.streak, 3);
    final again = AppController(now: () => now);
    await tester.runAsync(again.load);
    expect(again.wird.isSet, isFalse);
    await tester.tap(find.text('Set my daily plan'));
    await settle();
    expect(find.text('Reset plan'), findsNothing);
    await tester.tap(find.text('Save'));
    await settle();
    expect(find.text('Read'), findsOneWidget);
    expect((c.wird.from!.page, c.wird.endPage), (1, 2));

    // the large tick on Home finishes the part
    await tester.ensureVisible(find.byKey(const Key('tick')));
    await settle();
    await tester.tap(find.byKey(const Key('tick')));
    await settle();
    expect(find.text('Congratulations!'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await settle();
    expect(find.text('Today is done'), findsOneWidget);
    expect((c.wird.from!.page, c.wird.endPage), (3, 4));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    await settle();
  });
}
