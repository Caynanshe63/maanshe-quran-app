import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/data/arabic.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/data/translation.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/riwaya.dart';
import 'package:maanshe_quran/screens/ayah_screen.dart';
import 'package:maanshe_quran/screens/mushaf_screen.dart';
import 'package:maanshe_quran/screens/riwaya_screens.dart';
import 'package:maanshe_quran/widgets/mushaf_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Hafs beside Ad-Duri: its own bundled data, its own reader place, and the
/// places where the two differ.
void main() {
  final hafs = QuranRepository.hafs;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Its own database: the test files run at the same time.
    final dir = await Directory.systemTemp.createTemp('maanshe_hafs');
    await databaseFactory.setDatabasesPath(dir.path);
    for (final (family, path) in [
      (quranFont, 'assets/fonts/doori.9.ttf'),
      ('Hafs', 'assets/fonts/hafs.18.ttf'),
    ]) {
      await (FontLoader(family)
            ..addFont(Future.value(
                ByteData.sublistView(File(path).readAsBytesSync()))))
          .load();
    }
  });

  test('a juz is known by the words it begins with', () async {
    for (final r in Riwaya.values) {
      Future<String> opening(int juz) async => normalizeArabic(
          juzOpening(r.show((await r.quran.firstOfJuz(juz)).text)));
      for (var juz = 1; juz <= 30; juz++) {
        // one word where the ayah is one, as Ha Mim
        expect((await opening(juz)).split(' ').length, inInclusiveRange(1, 2),
            reason: '$juz');
        expect(await opening(juz), isNot(contains('۞')));
      }
      expect(await opening(2), startsWith('سيقول'), reason: r.name);
      expect(await opening(3), startsWith('تلك'), reason: r.name);
      expect(await opening(30), startsWith('عم '), reason: r.name);
    }
  });

  test('Hafs: 114 surahs, 6236 ayat, every page has its ayat', () async {
    final surahs = await hafs.surahs();
    expect(surahs.length, 114);
    expect(surahs.fold<int>(0, (a, s) => a + s.ayahCount), 6236);
    expect(surahs[0].ayahCount, 7);
    expect(surahs[1].ayahCount, 286);
    expect(await hafs.meta('narration'), contains('Hafs'));
    var seen = 0;
    for (var page = 1; page <= totalPages; page++) {
      final ayat = await hafs.ayahsOnPage(page);
      expect(ayat, isNotEmpty, reason: 'page $page');
      expect(ayat.every((a) => a.page == page), isTrue);
      seen += ayat.length;
    }
    expect(seen, 6236);
    // Hafs counts the basmala of Al-Fatihah as its first ayah.
    expect((await hafs.ayah(1, 1))!.text, startsWith('بِسۡمِ'));
    expect((await hafs.ayah(2, 286))!.page, 49);
  });

  test('Ad-Duri: 6217 ayat as numbered for Abu ‘Amr', () async {
    final surahs = await QuranRepository.instance.surahs();
    expect(surahs.fold<int>(0, (a, s) => a + s.ayahCount), 6217);
  });

  test('the differences are there, and show leaves Hafs untouched', () async {
    final counts = await hafs.differenceCounts();
    // the number on the list is the number of cards behind it
    for (final MapEntry(key: sura, value: n) in counts.entries) {
      final ayat = {
        for (final d in await hafs.differences(sura)) (d.dooriAya, d.hafsAya)
      };
      expect(n, ayat.length, reason: 'surah $sura');
    }
    // Al-Fatihah: only ملك (the basmala is not counted); Al-'Alaq: its
    // differences are only the sign of taqlil, left out
    expect(counts[1], 1);
    expect(counts[96], isNull);
    final fatiha = await hafs.differences(1);
    // مَلِك / مَٰلِك: ayah 3 in Ad-Duri, ayah 4 in Hafs.
    expect((fatiha[0].dooriAya, fatiha[0].hafsAya), (3, 4));
    expect(fatiha[0].hafs, contains('\u0670'));
    final text = (await hafs.ayah(1, 2))!.text;
    expect(Riwaya.hafs.show(text), text);
    expect(Riwaya.doori.show('ٱ'), showWasl('ٱ'));
  });

  test('every ayah has its place in the other riwaya', () async {
    final t = Translation.instance;
    expect(await t.ayahIn(Riwaya.hafs, 1, 3), 4); // مالك
    expect(await t.ayahIn(Riwaya.doori, 1, 4), 3);
    expect(await t.ayahIn(Riwaya.doori, 1, 1), 1); // the basmala
    for (final s in await hafs.surahs()) {
      final inHafs = await t.surah(Riwaya.doori, s.number);
      final covered = {
        for (final m in inHafs.values.expand((v) => v)) m.aya
      };
      final doori = await QuranRepository.instance.surahAyahs(s.number);
      expect(doori.every((a) => inHafs[a.aya]?.isNotEmpty ?? false), isTrue,
          reason: 'Ad-Duri, surah ${s.number}');
      for (var a = s.number == 1 ? 2 : 1; a <= s.ayahCount; a++) {
        expect(covered.contains(a), isTrue, reason: 'Hafs ${s.number}:$a');
      }
    }
  });

  testWidgets('the reader: goes on from the card, to the other riwaya, to '
      'ayah by ayah, to another surah', (tester) async {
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
    await tester.runAsync(() => c.setLang(AppLang.en));
    await tester.runAsync(() => c.setMode(ReadingMode.mushaf));
    await tester.runAsync(() async => c.setPosition(2, 254, 42));
    await tester.pumpWidget(MaansheQuranApp(controller: c));
    await settle();
    await tap(find.text('Quran').last);
    expect(find.text('Al-Baqarah · page 42'), findsOneWidget);

    // one tap on the card: where it was left
    await tap(find.byKey(const Key('doori')));
    expect(c.position.aya, 254);
    final there = await tester
        .runAsync(() => Translation.instance.ayahIn(Riwaya.hafs, 2, 254));

    await tap(find.byKey(const Key('readerMenu')));
    await tap(find.text('Read in Hafs from ‘Asim'));
    expect(tester.widget<MushafScreen>(find.byType(MushafScreen)).riwaya,
        Riwaya.hafs);
    expect((c.hafsPosition.sura, c.hafsPosition.aya), (2, there));
    expect(c.position.aya, 254, reason: 'Ad-Duri keeps its place');

    await tap(find.byTooltip('Text size'));
    await tap(find.text('Read ayah by ayah'));
    final ayah = tester.widget<AyahScreen>(find.byType(AyahScreen));
    expect((ayah.riwaya, ayah.sura, ayah.initialAya), (Riwaya.hafs, 2, there));
    expect(c.mode, ReadingMode.ayah);

    await tap(find.byType(PopupMenuButton<String>));
    await tap(find.text('Read page by page'));
    expect(find.byType(MushafScreen), findsOneWidget);

    // Hud begins below the end of Yunus: the title says what was chosen
    await tap(find.byKey(const Key('readerTitle')));
    await tester.enterText(find.byType(TextField).first, 'hud');
    await settle();
    await tap(find.text('Hud'));
    expect(c.hafsPosition.sura, 11);
    expect(find.textContaining('Hud · '), findsOneWidget);
    expect(tester.takeException(), isNull);

    // the reader was replaced each time: one step back is the tab
    await tester.pageBack();
    await settle();
    expect(find.byKey(const Key('hafs')), findsOneWidget);
    expect(find.textContaining('Hud · page'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await settle();
  });

  testWidgets('Quran tab: Hafs opens its own mushaf and keeps its own place',
      (tester) async {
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

    final c = AppController();
    await tester.runAsync(c.load);
    await tester.runAsync(() => c.setLang(AppLang.en));
    await tester.runAsync(() => c.setMode(ReadingMode.mushaf));
    await tester.runAsync(() async => c.setPosition(2, 255, 42));
    await tester.pumpWidget(MaansheQuranApp(controller: c));
    await settle();

    await tester.tap(find.text('Quran').last);
    await settle();
    expect(find.byKey(const Key('doori')), findsOneWidget);
    expect(find.byKey(const Key('learn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hafsSurahs')));
    await settle();
    await tester.enterText(find.byType(TextField).first, 'mulk');
    await settle();
    await tester.tap(find.text('Al-Mulk'));
    await settle();
    final screen = tester.widget<MushafScreen>(find.byType(MushafScreen));
    expect(screen.riwaya, Riwaya.hafs);
    expect(tester.widget<MushafPage>(find.byType(MushafPage).first).riwaya,
        Riwaya.hafs);
    // Hafs has its own bookmarks and its own search
    await tester.tap(find.byTooltip('Bookmark'));
    await settle();
    final marks = (await tester.runAsync(
        () => AppDatabase.instance.bookmarks(Riwaya.hafs)))!;
    expect(marks.map((b) => (b.sura, b.aya)), [(67, 1)]);
    expect(await tester.runAsync(AppDatabase.instance.bookmarks), isEmpty);
    await tester.tap(find.byKey(const Key('readerMenu')));
    await settle();
    await tester.tap(find.text('Search'));
    await settle();
    await tester.enterText(find.byType(TextField), 'ملك يوم');
    await tester.pump(const Duration(milliseconds: 300));
    await settle();
    // 1:4 in Hafs, 1:3 in Ad-Duri
    expect(find.textContaining('1:4 '), findsOneWidget);
    expect(find.textContaining('1:3 '), findsNothing);
    await tester.pageBack();
    await settle();
    expect(c.hafsPosition.sura, 67);
    expect(c.position.sura, 2, reason: 'Ad-Duri keeps its place');
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await settle();
    await tester.pageBack();
    await settle();

    await tester.tap(find.byKey(const Key('differences')));
    await settle();
    await tester.tap(find.byKey(const Key('diff1')));
    await settle();
    // مالك side by side: 1:4 in Hafs, 1:3 in Ad-Duri
    expect(find.text('Hafs from ‘Asim · 1:4'), findsOneWidget);
    expect(find.text('Abu ‘Amr · Ad-Duri · 1:3'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // the next surah in its place: one step back is the list, without the
    // surahs in which nothing differs
    await tester.tap(find.byKey(const Key('nextSurah')));
    await settle();
    expect(find.textContaining('Al-Baqarah'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await settle();
    expect(find.byKey(const Key('diff1')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('diff101')), 600,
        scrollable: find.byType(Scrollable).last, maxScrolls: 100);
    expect(find.byKey(const Key('diff96')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await settle();
  });
}
