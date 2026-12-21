import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/backup.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/notes.dart';
import 'package:maanshe_quran/riwaya.dart';
import 'package:maanshe_quran/prayer_notices.dart';
import 'package:maanshe_quran/prayer_place.dart';
import 'package:maanshe_quran/cities.dart';
import 'package:maanshe_quran/qibla.dart';
import 'package:maanshe_quran/wird.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Reading history, notes to an ayah, the Qibla and the list of notices.
void main() {
  var now = DateTime(2026, 12, 17, 9);
  late AppController c;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Letters as wide as on a phone.
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(
              File('assets/fonts/roboto-regular.ttf').readAsBytesSync()))))
        .load();
    final dir = await Directory.systemTemp.createTemp('maanshe_history');
    await databaseFactory.setDatabasesPath(dir.path);
    // A phone with the version before: one row for each day.
    final old = await openDatabase(p.join(dir.path, 'maanshe_user.db'),
        version: 2, onCreate: (db, _) async {
      await db.execute('CREATE TABLE bookmarks(id INTEGER PRIMARY KEY '
          'AUTOINCREMENT, sura INTEGER NOT NULL, aya INTEGER NOT NULL, page '
          'INTEGER NOT NULL, created_at INTEGER NOT NULL, UNIQUE(sura, aya))');
      await db.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      await db.execute('CREATE TABLE wird_days(day TEXT PRIMARY KEY, '
          'from_id INTEGER NOT NULL, to_id INTEGER NOT NULL)');
      for (final (day, from, to) in [
        ('2026-11-30', 1, 7),
        ('2026-12-01', 8, 20),
        ('2026-12-02', 21, 5), // two plans on one day
      ]) {
        await db.insert(
            'wird_days', {'day': day, 'from_id': from, 'to_id': to});
      }
    });
    await old.close();
    c = AppController(now: () => now);
    await c.load();
    await c.setLang(AppLang.en);
  });

  test('days of an older version are in the history', () {
    final w = c.wird;
    expect(w.daysTotal, 3);
    expect(w.firstDay, DateTime(2026, 11, 30));
    expect(w.partsOn(DateTime(2026, 12, 1)), [(8, 20)]);
    expect(w.doneOn(DateTime(2026, 12, 2)), isTrue);
    expect(w.partsOn(DateTime(2026, 12, 2)), isEmpty);
  });

  test('every finished part is kept, also two on one day, and taken back',
      () async {
    final w = c.wird, today = DateTime(2026, 12, 17);
    await w.setGoal(WirdUnit.ayah, 10, startId: 100);
    await w.complete();
    await w.reset();
    await w.setGoal(WirdUnit.ayah, 5, startId: 1);
    final undo = await w.complete();
    expect(w.partsOn(today), [(100, 109), (1, 5)]);
    await undo();
    expect(w.partsOn(today), [(100, 109)]);
    final again = AppController(now: () => now);
    await again.load();
    expect(again.wird.partsOn(today), [(100, 109)]);
  });

  test('notes are kept, changed, removed and carried to another app', () async {
    final notes = Notes.instance;
    await notes.load();
    await notes.save(2, 255, '  Halkan waan ku khaldamaa \n');
    await notes.save(1, 2, 'First');
    await notes.save(1, 2, 'Second');
    await notes.save(3, 1, 'x');
    await notes.save(3, 1, ' ');
    // the same number in Hafs is another ayah, with its own note
    await notes.save(1, 2, 'Xafs', Riwaya.hafs);
    await AppDatabase.instance.toggleBookmark(1, 2, 1, Riwaya.hafs);
    const kept = [
      (riwaya: Riwaya.doori, sura: 1, aya: 2, text: 'Second'),
      (riwaya: Riwaya.hafs, sura: 1, aya: 2, text: 'Xafs'),
      (
        riwaya: Riwaya.doori,
        sura: 2,
        aya: 255,
        text: 'Halkan waan ku khaldamaa'
      ),
    ];
    expect(notes.all, kept);
    final copy = await Backup.write();
    await AppDatabase.instance
        .import({'bookmarks': [], 'settings': [], 'wird_days': []});
    await notes.load();
    expect(notes.all, isEmpty);
    expect(await AppDatabase.instance.allBookmarks(), isEmpty);
    expect(await Backup.read(copy, c), isTrue);
    expect(notes.all, kept);
    expect(notes.of(1, 2), 'Second');
    expect(notes.of(1, 2, Riwaya.hafs), 'Xafs');
    final marks = await AppDatabase.instance.bookmarks(Riwaya.hafs);
    expect(marks.map((b) => (b.riwaya, b.sura, b.aya)), [(Riwaya.hafs, 1, 2)]);
    expect(await AppDatabase.instance.isBookmarked(1, 2), isFalse);
    await AppDatabase.instance.toggleBookmark(1, 2, 1, Riwaya.hafs);
    expect(c.wird.partsOn(DateTime(2026, 12, 17)), [(100, 109)]);

    // a copy made by the version before this one
    final old = {
      'bookmarks': <Object>[],
      'settings': <Object>[],
      'wird_days': [
        ['2026-12-01', 8, 20],
      ],
    };
    final text = 'MAANSHE1:${base64Url.encode(utf8.encode(jsonEncode(old)))}';
    expect(await Backup.read(text, c), isTrue);
    expect(c.wird.partsOn(DateTime(2026, 12, 1)), [(8, 20)]);
    expect(await Backup.read(copy, c), isTrue);
  });

  test('the Qibla agrees with published directions (api.aladhan.com)', () {
    for (final (lat, lng, degrees) in [
      (2.0371, 45.3438, 344.91), // Mogadishu
      (51.5085, -.1257, 118.99), // London
      (40.7143, -74.006, 58.48), // New York
      (-6.2146, 106.8451, 295.15), // Jakarta
      (-33.8688, 151.2093, 277.50), // Sydney
      (24.4686, 39.6142, 176.29), // Madinah
    ]) {
      expect(qiblaFrom(lat, lng), closeTo(degrees, .2));
    }
    expect(turnTo(10, 350), 20);
    expect(turnTo(350, 10), -20);
  });

  test('notices: the five prayers of two months, none in the past', () async {
    final place = PrayerPlace();
    await place
        .choose(const City('Mogadishu', 'Somalia', 2.0371, 45.3438));
    final from = DateTime.utc(2026, 12, 17, 9, 30).toLocal();
    final list = [
      for (final x in jsonDecode(noticeList(place, AppLang.so, from)) as List)
        x as Map<String, dynamic>,
    ];
    expect(list.length, inInclusiveRange(295, 300));
    final minutes = [for (final x in list) x['at'] as int];
    expect(minutes.first, greaterThan(from.millisecondsSinceEpoch ~/ 60000));
    for (var i = 1; i < minutes.length; i++) {
      expect(minutes[i], greaterThan(minutes[i - 1]));
    }
    expect(list.first['title'], startsWith('Waqtiga salaadda '));
    expect(list.first['body'], endsWith(' · Mogadishu'));
    expect(list.map((x) => x['title']).toSet().length, 5);
  });

  testWidgets('history, qibla and notes on the screen', (tester) async {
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

    await tester.runAsync(PrayerPlace.instance.load);
    await tester.pumpWidget(MaansheQuranApp(controller: c));
    await settle();

    // the week is further down Home
    await tester.scrollUntilVisible(find.text('Day streak'), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Day streak'));
    await tester.pump();
    await tester.tap(find.text('Day streak'));
    await settle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('month'))).data,
        '3 days · 23 ayat');
    expect(find.textContaining('10 ayat'), findsOneWidget);
    await tester.tap(find.byKey(const Key('day 3')));
    await settle();
    expect(find.text('The plan was not finished on this day'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await settle();
    expect(find.text('November 2026'), findsOneWidget);
    await tester.tap(find.byKey(const Key('day 30')));
    await settle();
    expect(find.textContaining('7 ayat'), findsWidgets);
    await tester.pageBack();
    await settle();

    // with the prayer times, at the top of Home
    await tester.scrollUntilVisible(find.text('Qibla'), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Qibla'));
    await tester.pump();
    await tester.tap(find.text('Qibla'));
    await settle();
    expect(tester.widget<Text>(find.byKey(const Key('qibla'))).data,
        '345° · North');
    await tester.pageBack();
    await settle();

    // a note written in the mushaf is under the ayah and in the list
    await tester.tap(find.text('Quran').last);
    await settle();
    await tester.tap(find.byKey(const Key('dooriSurahs')));
    await settle();
    await tester.tap(find.text('Al-Fatihah'));
    await settle();
    await tester.tap(find.byKey(const Key('readerMenu')));
    await settle();
    await tester.tap(find.text('Notes').last);
    await settle();
    await tester.tap(find.byKey(const Key('note 1:3')));
    await settle();
    await tester.enterText(find.byType(TextField), 'Read slowly');
    await tester.tap(find.text('Save'));
    await settle();
    expect(find.text('Read slowly'), findsOneWidget);
    await tester.tapAt(const Offset(190, 40));
    await settle();
    expect(find.byIcon(Icons.edit_note), findsOneWidget);
    await tester.pageBack();
    await settle();
    await tester.runAsync(() => c.setMode(ReadingMode.ayah));
    await tester.tap(find.text('Al-Fatihah'));
    await settle();
    // the Somali meanings make the ayat taller
    for (var i = 0; i < 10 && find.text('Read slowly').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
      await settle();
    }
    expect(find.text('Read slowly'), findsOneWidget);
    await tester.pageBack();
    await settle();
    await tester.pageBack(); // the surah list, then the Quran tab
    await settle();
    await tester.tap(find.text('Bookmarks').last);
    await settle();
    await tester.tap(find.text('Notes'));
    await settle();
    expect(find.text('Al-Fatihah 1:3'), findsOneWidget);
    await tester.drag(find.text('Read slowly'), const Offset(-380, 0));
    await settle();
    expect(find.text('Read slowly'), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle();
    expect(find.text('Read slowly'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
