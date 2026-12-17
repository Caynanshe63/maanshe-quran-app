import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/backup.dart';
import 'package:maanshe_quran/cities.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/prayer_place.dart';
import 'package:maanshe_quran/prayer_times.dart';
import 'package:maanshe_quran/salah.dart';
import 'package:maanshe_quran/screens/salah_screen.dart';
import 'package:maanshe_quran/widgets/prayer_card.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Marking the prayers and counting those to make up.
void main() {
  late AppController c;
  final s = Salah.instance;
  final day = DateTime(2026, 12, 17), before = DateTime(2026, 12, 16);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(
              File('assets/fonts/roboto-regular.ttf').readAsBytesSync()))))
        .load();
    final dir = await Directory.systemTemp.createTemp('maanshe_salah');
    await databaseFactory.setDatabasesPath(dir.path);
    c = AppController();
    await c.load();
    await c.setLang(AppLang.en);
    await s.load();
  });

  test('marks, missed prayers and what is to be made up', () async {
    expect(s.openOn(before), 0); // not begun: nothing is asked
    await s.mark(day, Prayer.fajr, SalahMark.prayed);
    expect(s.openOn(before), 0); // begun only today
    await s.mark(before, Prayer.fajr, SalahMark.prayed);
    await s.mark(before, Prayer.asr, SalahMark.missed);
    expect(s.prayedOn(before), 1);
    expect(s.openOn(before), 3);
    expect((s.owed(Prayer.asr), s.owedTotal), (1, 1));
    await s.mark(before, Prayer.asr, SalahMark.missed); // the same again
    expect(s.owedTotal, 1);
    await s.mark(before, Prayer.asr, SalahMark.prayed);
    expect((s.owedTotal, s.prayedOn(before)), (0, 2));
    await s.mark(before, Prayer.asr, SalahMark.missed);
    await s.setOwed(Prayer.asr, 0); // made up
    await s.mark(before, Prayer.asr, null);
    expect(s.owed(Prayer.asr), 0); // never below nothing
    await s.setOwed(Prayer.isha, 40);

    final copy = await Backup.write();
    await AppDatabase.instance
        .import({'bookmarks': [], 'settings': [], 'wird_days': []});
    await s.load();
    expect((s.owedTotal, s.prayedOn(day)), (0, 0));
    expect(await Backup.read(copy, c), isTrue);
    expect((s.owedTotal, s.prayedOn(day), s.openOn(before)), (40, 1, 4));
  });

  testWidgets('the card and the screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await settle();
    }

    final place = PrayerPlace.instance;
    await tester.runAsync(
        () => place.choose(const City('Mogadishu', 'Somalia', 2.0371, 45.3438)));
    // between Asr and Maghrib there, whatever the clock of this computer
    final now = place.times(day)![Prayer.asr]!.add(const Duration(minutes: 30));
    Widget app(Widget child) => MaterialApp(
        theme: buildTheme(Brightness.dark),
        builder: (_, child) => L10n(lang: AppLang.en, child: child!),
        home: child);

    await tester.pumpWidget(app(Scaffold(
        body: Align(
            alignment: Alignment.topCenter,
            child: PrayerCard(now: () => now)))));
    await settle();
    final salah = DateTime(now.year, now.month, now.day);
    final was = s.prayedOn(salah);
    await tap(find.text('Dhuhr'));
    expect(s.prayedOn(salah), was + 1);
    await tap(find.text('Dhuhr'));
    expect(s.prayedOn(salah), was);
    await tap(find.text('Isha')); // not yet
    expect(s.prayedOn(salah), was);
    expect(find.text('The time of Isha has not come yet'), findsOneWidget);
    await tap(find.text('Yesterday: 4 not marked'));
    expect(find.text('Yesterday'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));

    await tester.pumpWidget(app(SalahScreen(now: () => now)));
    await settle();
    await tap(find.byKey(const Key('prayed dhuhr')));
    await tap(find.byKey(const Key('prayed isha'))); // not yet
    expect(tester.widget<Text>(find.byKey(const Key('prayed'))).data,
        endsWith(' · 2 / 5'));
    await tap(find.byTooltip('Day before'));
    await tap(find.byKey(const Key('missed isha')));
    String owed() => tester.widget<Text>(find.byKey(const Key('owed'))).data!;
    expect(owed(), '41');
    await tap(find.byKey(const Key('made up isha')));
    expect(owed(), '40');
    await tap(find.byKey(const Key('owed asr')));
    await tester.enterText(find.byType(TextField), '12');
    await tap(find.text('Go'));
    expect(owed(), '52');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
