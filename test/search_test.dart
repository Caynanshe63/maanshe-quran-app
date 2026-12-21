import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/data/somali_search.dart';
import 'package:maanshe_quran/db/app_database.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/riwaya.dart';
import 'package:maanshe_quran/screens/ayah_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Searching by a Somali word, a surah as Somalis write it, an ayah, a page;
/// and what a tap on an ayah offers.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('maanshe_search');
    await databaseFactory.setDatabasesPath(dir.path);
    for (final (family, path) in [
      (quranFont, 'assets/fonts/doori.9.ttf'),
      ('AppSans', 'assets/fonts/roboto-regular.ttf'),
    ]) {
      await (FontLoader(family)
            ..addFont(Future.value(
                ByteData.sublistView(File(path).readAsBytesSync()))))
          .load();
    }
  });

  final somali = SomaliSearch.instance;

  test('a Somali word, in the spellings people use', () async {
    final samir = await somali.search('samir');
    expect(samir.length, greaterThan(50));
    // "Seek help in patience and prayer": the translation writes it both ways
    expect(samir.any((h) => h.sura == 2 && h.hafsAya == 153), isTrue);
    expect(samir.any((h) => h.sura == 2 && h.hafsAya == 45), isTrue);
    Set<(int, int)> places(List<MeaningHit> l) =>
        {for (final h in l) (h.sura, h.hafsAya)};
    expect(places(await somali.search('Sabar')), places(samir));
    expect(places(await somali.search('janada')),
        places(await somali.search('jannada')));
    expect((await somali.search('quraan')), isNotEmpty);
    expect((await somali.search('dembi')).length, greaterThan(100));
    // every word has to be there
    final both = await somali.search('samir salaad');
    expect(both, isNotEmpty);
    expect(both.length, lessThan(samir.length));
    // what is marked are whole words, in their place in the text as it is
    for (final h in samir) {
      for (final (from, to) in h.found) {
        expect(foldSomali(h.text.substring(from, to)),
            anyOf(startsWith('samir'), startsWith('sabar')));
      }
    }
    expect(await somali.search('sa'), isEmpty);
    expect(await somali.search("'''"), isEmpty);
    expect(await somali.search('zzzz'), isEmpty);
  });

  test('a surah, an ayah, a page, a juz', () async {
    final surahs = await QuranRepository.instance.surahs();
    int? surah(String q) => matchSurahs(surahs, q).firstOrNull?.number;
    expect(surah('Yaasiin'), 36);
    expect(surah('raxmaan'), 55);
    expect(surah('baqara'), 2);
    expect(surah('aal cimraan'), 3);
    expect(surah('kahf'), 18);
    expect(surah('الكهف'), 18);
    expect(surah('18'), 18);
    expect(matchSurahs(surahs, 'c'), isEmpty);

    Future<List<(PlaceKind, int, int, Riwaya)>> find(String q) async => [
          for (final f in await findPlaces(surahs, q))
            (f.kind, f.sura, f.aya, f.riwaya)
        ];
    const both = [
      (PlaceKind.ayah, 2, 255, Riwaya.doori),
      (PlaceKind.ayah, 2, 255, Riwaya.hafs),
    ];
    expect(await find('2:255'), both);
    expect(await find('٢:٢٥٥'), both);
    expect(await find('baqara 255'), both);
    // only Hafs counts 286 ayat
    expect(await find('2:286'), [(PlaceKind.ayah, 2, 286, Riwaya.hafs)]);
    expect(await find('2:300'), isEmpty);
    expect(await find('115:1'), isEmpty);
    final page = (await findPlaces(surahs, 'bogga 50')).single;
    expect((page.kind, page.number), (PlaceKind.page, 50));
    expect((await QuranRepository.instance.ayah(page.sura, page.aya))!.page, 50);
    expect((await find('juz 30')).single, (PlaceKind.juz, 78, 1, Riwaya.doori));
    expect((await findPlaces(surahs, '18')).map((f) => f.kind),
        [PlaceKind.surah, PlaceKind.page, PlaceKind.juz]);
    // every page opens on itself
    for (var n = 1; n <= 604; n++) {
      final f = (await findPlaces(surahs, 'page $n')).single;
      final a = (await QuranRepository.instance.ayah(f.sura, f.aya))!;
      expect(a.page, lessThanOrEqualTo(n));
    }
  });

  testWidgets('from a Somali word to the ayah, and a tap on it',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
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
    await tester.runAsync(() => c.setLang(AppLang.so));
    await tester.runAsync(() => c.setMode(ReadingMode.ayah));
    await tester.pumpWidget(MaansheQuranApp(controller: c));
    await settle();

    await tap(find.byTooltip('Ka raadi Quraanka'));
    await tap(find.text('samir')); // an example
    expect(find.textContaining('Al-Baqarah 2:'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'yaasiin');
    await tester.pump(const Duration(milliseconds: 300));
    await settle();
    await tap(find.text('Ya-Sin'));
    expect(tester.widget<AyahScreen>(find.byType(AyahScreen)).sura, 36);

    // the badge with the number of the ayah is part of its card
    await tap(find.text('36:1'));
    expect(find.byKey(const Key('doShare')), findsNothing); // not in a test
    await tap(find.byKey(const Key('doCopy')));
    expect(copied, contains('Ya-Sin 36:1'));
    expect(copied, contains('QuranEnc.com'));
    expect(RegExp('[\u0600-\u06FF]').hasMatch(copied!), isFalse,
        reason: 'the Arabic is not copied');
    await tap(find.byKey(const Key('doBookmark')));
    final marks = (await tester.runAsync(AppDatabase.instance.bookmarks))!;
    expect(marks.map((b) => (b.sura, b.aya)), contains((36, 1)));
    await tap(find.text('36:1'));
    expect(find.text('Ka saar calaamadda'), findsOneWidget);
    await tap(find.byKey(const Key('doNote')));
    expect(find.text('Ya-Sin 36:1'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await settle();
  });
}
