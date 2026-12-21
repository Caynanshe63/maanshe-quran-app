import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/cities.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/prayer_place.dart';
import 'package:maanshe_quran/screens/main_shell.dart';
import 'package:maanshe_quran/screens/welcome_screen.dart';
import 'package:maanshe_quran/widgets/mushaf_page.dart';
import 'package:maanshe_quran/version.dart';
import 'package:maanshe_quran/wird.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The first opening, Home with a city, and a tap on an ayah of the mushaf.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('maanshe_welcome');
    await databaseFactory.setDatabasesPath(dir.path);
    for (final (family, path) in [
      (quranFont, 'assets/fonts/doori.9.ttf'),
      ('Roboto', 'assets/fonts/roboto-regular.ttf'),
    ]) {
      await (FontLoader(family)
            ..addFont(Future.value(
                ByteData.sublistView(File(path).readAsBytesSync()))))
          .load();
    }
  });

  test('the version is that of pubspec.yaml, with the day it was built', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: $appVersion+'));
    expect(versionText(AppLang.so, built: '2026-12-21'),
        'Nooca $appVersion · 21 Diseembar 2026');
    expect(versionText(AppLang.en, built: ''), 'Version $appVersion');
  });

  testWidgets('three questions, Home, and the mushaf', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await settle();
    }

    final c = AppController();
    await tester.runAsync(c.load);
    expect(c.isNew, isTrue);
    await tester
        .pumpWidget(MaansheQuranApp(controller: c, welcome: c.isNew));
    await settle();
    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tap(find.byKey(const Key('lang en')));
    expect(c.lang.value, AppLang.en);
    expect(find.text('Where do you live?'), findsOneWidget);
    // back to the question before
    await tester.binding.handlePopRoute();
    await settle();
    await tap(find.byKey(const Key('lang so')));
    expect(find.text('Xaggee ku nooshahay?'), findsOneWidget);
    await tap(find.byKey(const Key('later')));
    await tap(find.byKey(const Key('pages 2')));
    expect((c.wird.unit, c.wird.count), (WirdUnit.page, 2));
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(tester.takeException(), isNull);

    // it is not asked again
    final again = AppController();
    await tester.runAsync(again.load);
    expect(again.isNew, isFalse);

    // without a city the prayers are in the card of today, else in theirs
    expect(find.byKey(const Key('wayPrayers')), findsOneWidget);
    await tester.runAsync(() => PrayerPlace.instance
        .choose(const City('Mogadishu', 'Somalia', 2.0371, 45.3438)));
    await settle();
    expect(find.byKey(const Key('wayPrayers')), findsOneWidget);
    expect(find.byKey(const Key('next prayer')), findsOneWidget);
    // all of it is seen without scrolling, down to Continue
    expect(find.text('Sii wad').hitTestable(), findsOneWidget);

    // a tap on an ayah of the mushaf: the one under the finger
    await tester.runAsync(() async => c.setPosition(2, 6, 3));
    await settle();
    await tap(find.text('Sii wad'));
    expect(find.byType(MushafPage), findsWidgets);
    final box = tester.getRect(find.byType(MushafPage).first);
    final ayat = (await tester
        .runAsync(() => QuranRepository.instance.ayahsOnPage(3)))!;
    final seen = <int>[];
    for (final y in [.05, .3, .6, .95]) {
      await tester.tapAt(
          Offset(box.center.dx, box.top + box.height * y));
      await settle();
      if (find.byKey(const Key('differencePop')).evaluate().isNotEmpty) {
        await tester.tapAt(const Offset(5, 5)); // a coloured word
        await settle();
        continue;
      }
      final ref = tester
          .widgetList<Text>(find.textContaining('Al-Baqarah 2:'))
          .map((t) => t.data!)
          .firstWhere((t) => t.contains('Ad-Duuri'));
      seen.add(int.parse(RegExp(r'2:(\d+)').firstMatch(ref)![1]!));
      if (y != .95) {
        await tester.tapAt(const Offset(190, 60));
        await settle();
      }
    }
    expect(seen.length, greaterThan(1));
    expect(seen, [...seen]..sort(), reason: 'down the page, further on');
    expect(ayat.map((a) => a.aya), containsAll(seen));
    expect(seen.last, ayat.last.aya);
    await tap(find.byKey(const Key('doBookmark')));
    final marks = (await tester.runAsync(AppDatabase.instance.bookmarks))!;
    expect(marks.map((b) => (b.sura, b.aya)), [(2, seen.last)]);
    expect(tester.takeException(), isNull);

    // Settings: the city, the colours of the phone, what the app is
    await tester.pageBack();
    await settle();
    await tap(find.text('Dejinta').last);
    final list = find.byType(Scrollable).last;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    expect(c.dark.value, isTrue);
    await tap(find.text('Sida taleefanka'));
    expect(c.dark.value, isFalse);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await settle();
    expect(c.dark.value, isTrue);
    await tap(find.text('Iftiin'));
    expect(c.dark.value, isFalse);
    final third = AppController();
    await tester.runAsync(third.load);
    expect(third.look, Look.light);
    await tester.scrollUntilVisible(find.text('Mogadishu'), 200,
        scrollable: list);
    await tester.scrollUntilVisible(find.byKey(const Key('about')), 200,
        scrollable: list);
    await settle();
    await tap(find.byKey(const Key('howTo')));
    expect(find.text('Aayad taabo'), findsOneWidget);
    await tester.pageBack();
    await settle();
    await tap(find.byKey(const Key('about')));
    expect(find.textContaining('Xayeysiis ma leh'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('developer')), 300,
        scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('QuranEnc.com'), findsOneWidget);
    expect(find.textContaining('HadeethEnc.com'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await settle();
  });
}
