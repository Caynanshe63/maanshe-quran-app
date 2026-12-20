import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/data/hadith.dart';
import 'package:maanshe_quran/data/quran_repository.dart';
import 'package:maanshe_quran/data/translation.dart';
import 'package:maanshe_quran/riwaya.dart';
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

  test('hadith: categories, search, one each day', () async {
    final main = await Hadiths.instance.categories();
    expect(main.length, 7);
    final under = await Hadiths.instance.categories(main.first.id);
    expect(under, isNotEmpty);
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

  test('no hadith twice on one category page', () async {
    final h = Hadiths.instance;
    var hidden = 0;
    final shown = <int>{};
    Future<void> walk(int parent) async {
      for (final c in await h.categories(parent)) {
        final own = {for (final x in await h.inCategory(c.id)) x.id};
        shown.addAll(own);
        hidden += c.count - own.length;
        for (final sub in await h.categories(c.id)) {
          final under = {for (final x in await h.inCategory(sub.id)) x.id};
          expect(own.intersection(under), isEmpty, reason: c.title);
        }
        await walk(c.id);
      }
    }

    await walk(0);
    // the site puts these in a category and also below it: shown below
    expect(hidden, 18);
    expect(shown.length, 365); // and every hadith is still on a page
    expect((await h.sameTitle()).length, 6); // three titles, two hadith each
  });
}
