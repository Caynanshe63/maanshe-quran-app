import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/data/arabic.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/models/surah.dart';
import 'package:maanshe_quran/screens/ayah_screen.dart';
import 'package:maanshe_quran/screens/mushaf_screen.dart';
import 'package:maanshe_quran/screens/search_screen.dart';
import 'package:maanshe_quran/widgets/mushaf_page.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// End-to-end checks against the real bundled doori.db (copied from the
/// asset bundle exactly as on a phone) — no network involved.
void main() {
  final repo = QuranRepository.instance;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Its own database: the test files run at the same time.
    final own = await Directory.systemTemp.createTemp('maanshe_app_flow');
    await databaseFactory.setDatabasesPath(own.path);
    // start from a clean install
    final dir = await getDatabasesPath();
    for (final f in ['quran_kfgqpc_doori_v1.db', 'maanshe_user.db']) {
      final file = File(p.join(dir, f));
      if (file.existsSync()) file.deleteSync();
    }
    final font = FontLoader(quranFont)
      ..addFont(Future.value(ByteData.sublistView(
          File('assets/fonts/doori.9.ttf').readAsBytesSync())));
    await font.load();
  });

  group('Quran data (offline, bundled)', () {
    test('114 surahs, 6217 ayat, correct order', () async {
      final surahs = await repo.surahs();
      expect(surahs.length, 114);
      expect(surahs.map((s) => s.number), List.generate(114, (i) => i + 1));
      expect(surahs.fold<int>(0, (a, s) => a + s.ayahCount), 6217);
      expect(surahs[1].nameEn, 'Al-Baqarah');
      expect(surahs[1].ayahCount, 285);
      expect(surahs[1].page, 2);
      for (final s in surahs) {
        final ayat = await repo.surahAyahs(s.number);
        expect(ayat.length, s.ayahCount);
        expect(ayat.map((a) => a.aya), List.generate(ayat.length, (i) => i + 1),
            reason: 'surah ${s.number}');
        expect(ayat.first.page, s.page);
      }
    });

    test('every mushaf page has its ayat, in order', () async {
      var last = (0, 0);
      for (var page = 1; page <= totalPages; page++) {
        final lines = await repo.page(page);
        final ayat = lines.where((l) => l.kind == LineKind.ayah).toList();
        expect(ayat, isNotEmpty, reason: 'page $page');
        for (final l in ayat) {
          final here = (l.sura, l.aya);
          // An ayah going on to the next page has a part on each.
          expect(l.sura > last.$1 || (l.sura == last.$1 && l.aya >= last.$2),
              isTrue,
              reason: 'page $page ${l.sura}:${l.aya}');
          last = here;
        }
      }
    });

    test('Ad-Duri readings are present (not Hafs, not As-Susi)', () async {
      expect(await repo.meta('narration'), contains('Ad-Duri'));
      // 1:3 — Abu 'Amr reads "malik" (no dagger alif); Hafs reads مَٰلِكِ
      final fatiha3 = (await repo.ayah(1, 3))!.text.split(' ').first;
      expect(fatiha3.contains('ٰ'), isFalse);
      expect(fatiha3.replaceAll(RegExp('[ً-ٟ]'), ''), 'ملك');
      // 2:2 — Ad-Duri keeps the hamza (As-Susi: يُومِنُونَ)
      expect((await repo.ayah(2, 2))!.text, contains('ؤ'));
      // 2:1 — no idgham kabir as in As-Susi (فِيهۛ هُّدٗى)
      expect((await repo.ayah(2, 1))!.text, contains('فِيهِۛ هُدٗى'));
    });

    test('a page starting mid-ayah reports that ayah', () async {
      final a = await repo.firstAyahOnPage(35); // 2:218 runs over pages 34-35
      expect('${a.sura}:${a.aya}', '2:218');
    });

    test('search finds ayat using everyday spelling', () async {
      Future<List<String>> find(String q) async =>
          (await repo.search(q)).map((h) => '${h.ayah.sura}:${h.ayah.aya}').toList();

      expect(await find('مالك يوم الدين'), contains('1:3'));
      expect(await find('الرحمن الرحيم'), containsAll(['1:2', '27:30']));
      expect((await find('يؤمنون')).first, '2:2');
      expect(await find('قل هو الله احد'), contains('112:1'));
      expect(await find('zzz'), isEmpty);
    });
  });

  group('App flow', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('open surah → mushaf, switch to ayah mode, search, restore',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2280);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final c = AppController();
      await tester.runAsync(c.load);
      await tester.runAsync(() => c.setLang(AppLang.en));
      expect(c.mode, ReadingMode.mushaf);

      await tester.pumpWidget(MaansheQuranApp(controller: c));
      await settle(tester);
      expect(find.text('Maanshe Quran'), findsOneWidget);

      // open Al-Kahf from the surah list (search it first)
      await tester.tap(find.text('Quran').last);
      await settle(tester);
      await tester.tap(find.byKey(const Key('dooriSurahs')));
      await settle(tester);
      await tester.enterText(find.byType(TextField).first, 'kahf');
      await settle(tester);
      await tester.tap(find.text('Al-Kahf'));
      await settle(tester);
      expect(find.byType(MushafScreen), findsOneWidget);
      expect(find.byType(MushafPage), findsWidgets);
      expect(c.position.sura, 18);
      expect(c.position.page, 293);
      expect(tester.takeException(), isNull);

      // switch to Ayah by Ayah: same position
      await tester.pageBack();
      await settle(tester);
      await tester.runAsync(() => c.setMode(ReadingMode.ayah));
      await tester.tap(find.text('Al-Kahf'));
      await settle(tester);
      expect(find.byType(AyahScreen), findsOneWidget);
      expect(c.mode, ReadingMode.ayah);
      expect(c.position.sura, 18);
      final kahf1 = (await tester.runAsync(() => repo.ayah(18, 1)))!.text;
      expect(find.text(showWasl(kahf1)), findsOneWidget);
      expect(tester.takeException(), isNull);

      // search and open a result
      await tester.tap(find.byTooltip('Search'));
      await settle(tester);
      expect(find.byType(SearchScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'قل هو الله احد');
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      expect(find.textContaining('112:1'), findsOneWidget);
      // the query stays in the field after results arrive
      expect(find.widgetWithText(TextField, 'قل هو الله احد'), findsOneWidget);
      await tester.tap(find.textContaining('112:1'));
      await settle(tester);
      expect(c.position.sura, 112);
      expect(tester.takeException(), isNull);

      // dark mode toggles
      final dark = c.dark.value;
      await tester.runAsync(c.toggleDark);
      expect(c.dark.value, !dark);

      // let the debounced position save run, then reload as a fresh start
      await tester.pump(const Duration(seconds: 1)); // fires the save timer
      await settle(tester);
      final again = AppController();
      await tester.runAsync(again.load);
      expect(again.mode, ReadingMode.ayah);
      expect(again.position.sura, 112);
      expect(again.dark.value, !dark);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
    });
  });
}
