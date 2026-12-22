import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/backup.dart';
import 'package:maanshe_quran/adhkar_progress.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/dhikr_bookmarks.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/screens/adhkar_screen.dart';
import 'package:maanshe_quran/screens/hisn_screen.dart';
import 'package:maanshe_quran/screens/mushaf_screen.dart';
import 'package:maanshe_quran/screens/tasbih_screen.dart';
import 'package:maanshe_quran/widgets/quran_ink.dart';
import 'package:maanshe_quran/wird.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

List<AdhkarGroup> _read(String file) => [
      for (final g in jsonDecode(
          File('assets/adhkar/$file.json').readAsStringSync()) as List)
        AdhkarGroup.fromJson(g as Map<String, dynamic>),
    ];

/// Kept adhkar counts, the tasbih counter, finishing in a number of days,
/// enlarging a page and full screen.
void main() {
  late AppController c;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('maanshe_features');
    await databaseFactory.setDatabasesPath(dir.path);
    c = AppController();
    await c.load();
    await c.setLang(AppLang.en);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  test('adhkar counts are kept for the day and start again the next', () async {
    var now = DateTime(2026, 3, 28, 6);
    final a = AdhkarProgress(now: () => now);
    await a.load();
    expect(a.left('morning', 76, 3), 3);
    await a.count('morning', 76, 3);
    expect(a.left('evening', 76, 3), 3); // the same dhikr, another group

    final again = AdhkarProgress(now: () => now); // the app was closed
    await again.load();
    expect(again.left('morning', 76, 3), 2);
    await again.count('morning', 76, 3);
    await again.count('morning', 76, 3);
    await again.count('morning', 76, 3); // already finished
    expect(again.left('morning', 76, 3), 0);

    now = DateTime(2026, 3, 29, 6);
    expect(again.left('morning', 76, 3), 3);
    await again.count('morning', 76, 3);
    expect(again.left('morning', 76, 3), 2);
    await again.restart('morning');
    expect(again.left('morning', 76, 3), 3);
  });

  test('adhkar bookmarks are kept, newest first', () async {
    final b = DhikrBookmarks();
    expect(await b.toggle('morning', 76), isTrue);
    expect(await b.toggle('hisn_27', 76), isTrue);
    final again = DhikrBookmarks(); // the app was closed
    expect(again.all, isEmpty);
    expect(await again.toggle('sleep', 99), isTrue); // before it was loaded
    expect(again.all, [('sleep', 99), ('hisn_27', 76), ('morning', 76)]);
    expect(await again.toggle('hisn_27', 76), isFalse);
    expect(again.has('morning', 76), isTrue);
    expect(again.has('hisn_27', 76), isFalse);
  });

  test('pages a day for finishing the Quran in 30, 60 and 90 days', () async {
    for (final (days, pages) in [(30, 21), (60, 11), (90, 7)]) {
      final all = await c.wird.daysToEnd(WirdUnit.page, 1, 1);
      expect(all, 604);
      expect((all / days).ceil(), pages);
      expect(
          await c.wird.daysToEnd(WirdUnit.page, pages, 1), lessThanOrEqualTo(days));
    }
    expect(await c.wird.daysToEnd(WirdUnit.juz, 1, 1), 30);
    expect(await c.wird.daysToEnd(WirdUnit.hizb, 1, 1), 60);
    expect(await c.wird.daysToEnd(WirdUnit.ayah, 10, 1), 622);
    // counting the days agrees with the parts themselves
    for (final (u, n) in [
      (WirdUnit.page, 21),
      (WirdUnit.hizb, 3),
      (WirdUnit.juz, 2)
    ]) {
      var start = 1, parts = 0;
      while (start <= 6217) {
        start = await c.wird.endFor(u, n, start) + 1;
        parts++;
      }
      expect(await c.wird.daysToEnd(u, n, 1), parts, reason: '$u');
    }
  });

  test('a copy of the data brings everything back', () async {
    final db = AppDatabase.instance;
    await c.wird.setGoal(WirdUnit.page, 3, startId: 50);
    await db.saveWirdDay('2026-01-02', 1, 49);
    await db.toggleBookmark(2, 255, 42);
    await DhikrBookmarks.instance.toggle('hisn_64', 172);
    await c.setPageZoom(1.4);
    final copy = await Backup.write();

    // another app: empty, then a broken copy, then the whole one
    await db.import({'bookmarks': [], 'settings': [], 'wird_days': []});
    await c.reload();
    expect(c.wird.isSet, isFalse);
    for (final bad in ['', 'hello', copy.substring(0, copy.length ~/ 2)]) {
      expect(await Backup.read(bad, c), isFalse);
    }
    expect(await db.bookmarks(), isEmpty);
    final spaced = ' ${copy.substring(0, 20)}\n${copy.substring(20)} ';
    expect(await Backup.read(spaced, c), isTrue);
    expect((c.wird.unit, c.wird.count), (WirdUnit.page, 3));
    expect(c.wird.idOf(c.wird.from!.sura, c.wird.from!.aya), 50);
    expect(c.wird.daysTotal, 1);
    expect(c.pageZoom, 1.4);
    expect((await db.bookmarks()).single.aya, 255);
    expect(DhikrBookmarks.instance.has('hisn_64', 172), isTrue);
    expect(await Backup.write(), copy);
    await db.import({'bookmarks': [], 'settings': [], 'wird_days': []});
    await c.reload();
    await DhikrBookmarks.instance.reload();
  });

  testWidgets('tasbih counts, takes back and keeps the count', (tester) async {
    Widget app() => L10n(
        lang: AppLang.en, child: const MaterialApp(home: TasbihScreen()));
    await tester.pumpWidget(app());
    await settle(tester);
    for (var i = 0; i < 34; i++) {
      await tester.tap(find.bySemanticsLabel(RegExp('^Count')));
      await tester.pump();
      if (i == 32) expect(find.text('33'), findsNWidgets(2));
    }
    expect(find.text('Rounds: 1 · Total: 34'), findsOneWidget);
    await tester.tap(find.text('One less'));
    await settle(tester);
    expect(find.text('Rounds: 1 · Total: 33'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Rounds: 1 · Total: 33'), findsOneWidget);

    await tester.tap(find.text('Start again'));
    await settle(tester);
    expect(find.text('Rounds: 0 · Total: 0'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('Rounds: 1 · Total: 33'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('adhkar come one by one, with a celebration after the last',
      (tester) async {
    final group = _read('adhkar').firstWhere((g) => g.id == 'sleep');
    await tester.pumpWidget(L10n(
        lang: AppLang.en, child: MaterialApp(home: DhikrReader(group: group))));
    await settle(tester);
    final count = find.byKey(const Key('count'));
    for (var i = 0; i < group.items.length; i++) {
      expect(find.text('${i + 1} / ${group.items.length}'), findsOneWidget);
      for (var k = 0; k < group.items[i].repeat; k++) {
        expect(find.text('Congratulations!'), findsNothing);
        // anywhere on the screen, and the button itself
        if (i.isEven) {
          await tester.tapAt(const Offset(400, 250));
        } else {
          await tester.tap(count);
        }
        await tester.pump();
      }
      await settle(tester);
    }
    expect(find.text('Congratulations!'), findsOneWidget);
    expect(find.textContaining('Streak'), findsNothing);
    await tester.tap(find.text('Start again'));
    await settle(tester);
    expect(find.text('1 / ${group.items.length}'), findsOneWidget);
    expect(group.finished, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('the words of the tasbih are cut from Hisn al-Muslim', () {
    final words = tasbihWords(_read('adhkar'));
    final source = File('assets/adhkar/adhkar.json').readAsStringSync();
    expect(words.length, 8);
    for (final w in words) {
      expect(source, contains(w));
    }
    expect(words[1].startsWith('ال'), isTrue);
    expect(words[2].startsWith('الل'), isTrue);
  });

  test('Hisn al-Muslim is complete and quotes the Ad-Duri text', () async {
    final book = _read('hisn');
    expect(book.length, 132);
    expect([for (final g in book) for (final d in g.items) d.id]..sort(),
        List.generate(267, (i) => i + 1));
    final db = await QuranRepository.instance.db;
    final quran = (await db.query('ayahs', orderBy: 'id'))
        .map((r) => r['text'])
        .join(' ');
    final basmala = await QuranRepository.instance.meta('basmala');
    for (final g in book) {
      for (final d in g.items) {
        for (final (kind, text) in d.parts) {
          expect(text.contains(RegExp('[﴿﴾]')), isFalse);
          if (kind != DhikrPart.quran || text == basmala) continue;
          expect(quran, contains(text), reason: '${d.id}');
        }
      }
    }
  });

  test('the evening has its own words, and nothing is written after a dhikr',
      () {
    final groups = _read('adhkar');
    final evening = groups.firstWhere((g) => g.id == 'evening');
    final said = evening.items
        .expand((d) => d.parts)
        .map((p) => p.$2.replaceAll(RegExp('[^ء-ي ]'), ''))
        .toList();
    expect(said.where((t) => t.startsWith('أصبحنا')), isEmpty);
    expect(said.where((t) => t.contains('اليوم')), isEmpty);
    expect(said.where((t) => t.startsWith('أمسينا')).length, 3);
    for (final g in groups) {
      for (final d in g.items) {
        expect(d.parts.last.$1, isNot(DhikrPart.note), reason: '${d.id}');
      }
    }
  });

  test('the main adhkar and duas are there, the rest a tap away', () {
    final groups = _read('adhkar');
    final morning = AdhkarGroup.part(groups[0], mainAdhkar);
    final evening = AdhkarGroup.part(groups[1], mainAdhkar);
    expect([morning.items.length, evening.items.length], [12, 13]);
    expect(groups[0].items.length, 23); // nothing was taken out
    expect(morning.id, 'morning'); // counted as the whole group
    final hisn = {for (final g in _read('hisn')) int.parse(g.id.substring(5))};
    expect(mainDuas.length, 30);
    expect(hisn.containsAll(mainDuas), isTrue);
  });

  test('adhkar are only drawn differently', () {
    String bare(String s) => s.replaceAll(RegExp('[\u064B-\u0652\u06E1]'), '');
    const s = 'لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ، أَنْتَ (ثلاثاً)';
    expect(bare(likeQuran(s)), bare(s));
    expect(likeQuran(s), startsWith('لَا '));
    expect(dhikrSpan(s, const TextStyle(fontSize: 20)).toPlainText(),
        likeQuran(s));
  });

  testWidgets('two fingers enlarge the page; swiping still turns it',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(L10n(
        lang: AppLang.en,
        child: MaterialApp(
            theme: buildTheme(Brightness.light),
            home: MushafScreen(controller: c, initialPage: 50))));
    await settle(tester);
    // under the page number: the hizb, and what is left of juz 3 (to page 61)
    expect(find.text('Hizb 5  ·  11 pages left in the juz'), findsOneWidget);

    await tester.dragFrom(const Offset(100, 400), const Offset(250, 0));
    await settle(tester);
    expect(c.position.page, 51);
    expect(find.text('Whole page'), findsNothing);

    final one = await tester.startGesture(const Offset(170, 400), pointer: 7);
    final two = await tester.startGesture(const Offset(220, 400), pointer: 8);
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await one.moveBy(const Offset(-20, 0));
      await two.moveBy(const Offset(20, 0));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await settle(tester);
    expect(c.position.page, 51);
    expect(find.text('Whole page'), findsOneWidget);

    // one finger now moves over the page
    await tester.dragFrom(const Offset(100, 400), const Offset(250, 0));
    await settle(tester);
    expect(c.position.page, 51);

    await tester.tap(find.text('Whole page'));
    await settle(tester);
    expect(find.text('Whole page'), findsNothing);
    await tester.dragFrom(const Offset(100, 400), const Offset(250, 0));
    await settle(tester);
    expect(c.position.page, 52);

    // full screen and back
    await tester.tap(find.byTooltip('Text size'));
    await settle(tester);
    await tester.tap(find.text('Full screen'));
    await settle(tester);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byTooltip('Next page'), findsNothing);
    await tester.tap(find.byTooltip('Leave full screen'));
    await settle(tester);
    expect(find.byType(AppBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
  });
}
