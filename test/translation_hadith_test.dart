import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/data/hadith.dart';
import 'package:maanshe_quran/data/hadith_topics.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/data/translation.dart';
import 'package:maanshe_quran/riwaya.dart';
import 'package:maanshe_quran/screens/hadith_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The Somali translation (QuranEnc) and the Somali hadith (HadeethEnc), as
/// they come with the app.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Hafs: one meaning for each ayah, unchanged', () async {
    final fatiha = await Translation.instance.surah(Riwaya.hafs, 1);
    expect(fatiha.length, 7);
    expect(fatiha[1]!.single.text, startsWith('Waxaan Ku billaabi Magaca Alle'));
    expect(fatiha[3]!.single.footnotes, startsWith('[1] Ar-Raxmaan'));
  });

  test('Ad-Duri: every ayah has the Hafs ayat that are in it', () async {
    final surahs = await QuranRepository.instance.surahs();
    for (final s in surahs) {
      final m = await Translation.instance.surah(Riwaya.doori, s.number);
      for (var aya = 1; aya <= s.ayahCount; aya++) {
        expect(m[aya], isNotEmpty, reason: '${s.number}:$aya');
      }
    }
    // Al-Fatihah: Ad-Duri's first ayah is Hafs' second (the basmala is not
    // an ayah); Al-Baqarah 1 holds Hafs 1 and 2.
    final fatiha = await Translation.instance.surah(Riwaya.doori, 1);
    expect(fatiha[1]!.map((m) => m.aya), [2]);
    final baqarah = await Translation.instance.surah(Riwaya.doori, 2);
    expect(baqarah[1]!.map((m) => m.aya), [1, 2]);
  });

  test('hadith: parts, search, one each day', () async {
    expect(hadithParts.length, 7);
    expect(await Hadiths.instance.search('Xaj'), isNotEmpty);
    final a = await Hadiths.instance.ofDay(DateTime(2026, 12, 20));
    final b = await Hadiths.instance.ofDay(DateTime(2026, 12, 21));
    expect(a.id, isNot(b.id));
    expect(a.arabic, isNotEmpty);
    expect(a.text, isNotEmpty);
  });

  test('Arabic in a Somali hadith text keeps its order', () {
    expect(
        Hadith.isolateArabic('aayada {بسم الله الرحمن الرحيم} ayuu'),
        'aayada {\u2067بسم الله الرحمن الرحيم\u2069} ayuu');
    expect(Hadith.isolateArabic('Somali only'), 'Somali only');
  });

  test('every hadith is under one heading, and only one', () async {
    final placed = [
      for (final p in hadithParts)
        for (final t in p.topics) ...t.ids,
    ];
    expect(placed.toSet().length, placed.length); // none twice
    // with the three the source has a second time: all it has
    final db = await databaseFactory.openDatabase(
        File('assets/hadith/hadeethenc_so.db').absolute.path,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false));
    final all = {
      for (final r in await db.rawQuery('SELECT id FROM hadeeths')) r['id'],
    };
    await db.close();
    expect({...placed, ...repeatedHadith.keys}, all);
    expect(placed, containsAll(repeatedHadith.values));
    expect(placed.toSet().intersection(repeatedHadith.keys.toSet()), isEmpty);

    for (final p in hadithParts) {
      final topics = await Hadiths.instance.inPart(p);
      expect([for (final t in topics) t.title],
          [for (final t in p.topics) t.title]);
      expect([for (final t in topics) ...t.hadiths.map((h) => h.id)],
          [for (final t in p.topics) ...t.ids]);
    }
    // a search does not show them a second time either
    final found = await Hadiths.instance.search('Xalaashu way cadahay');
    expect(found.map((h) => h.id), contains(4314));
    expect(found.map((h) => h.id), isNot(contains(66515)));
  });

  testWidgets('from one hadith to the next', (tester) async {
    Hadith h(int id) => Hadith.fromMap(
        {'id': id, 'title': 't$id', 'hadeeth': 'text $id', 'hadeeth_ar': ''});
    final list = [h(1), h(2)];
    await tester.pumpWidget(
        MaterialApp(home: HadithReader(hadith: list.first, among: list)));
    expect(find.text('text 1'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('hadithNext')));
    await tester.pump();
    expect(find.text('text 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('hadithNext'))); // the last one
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('hadithBefore')));
    await tester.pump();
    expect(find.text('text 1'), findsOneWidget);
  });
}
