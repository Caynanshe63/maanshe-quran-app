import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/data/arabic.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/riwaya.dart';
import 'package:maanshe_quran/screens/mushaf_screen.dart';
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
    expect(counts.values.fold(0, (a, b) => a + b), 1522);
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
    await tester.tap(find.byKey(const Key('hafs')));
    await settle();
    await tester.enterText(find.byType(TextField).first, 'mulk');
    await settle();
    await tester.tap(find.text('Al-Mulk'));
    await settle();
    final screen = tester.widget<MushafScreen>(find.byType(MushafScreen));
    expect(screen.riwaya, Riwaya.hafs);
    expect(tester.widget<MushafPage>(find.byType(MushafPage).first).riwaya,
        Riwaya.hafs);
    expect(find.byTooltip('Bookmark'), findsNothing);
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
    // the whole ayah of مالك: 1:4 in Hafs, 1:3 in Ad-Duri
    expect(find.text('Hafs from ‘Asim · 1:4'), findsOneWidget);
    expect(find.text('Abu ‘Amr · Ad-Duri · 1:3'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await settle();
  });
}
