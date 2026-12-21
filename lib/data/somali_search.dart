import '../models/surah.dart';
import '../riwaya.dart';
import 'translation.dart';

/// A word as it is compared: Somali is written in more than one way, so a
/// doubled letter counts as one ("janada", "jannada") and the hamza sign not
/// at all ("Qur'aan", "quraan").
String foldSomali(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[\'’‘`ʼ-]'), '')
    .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);

/// The same word in other spellings, one of which the translation has.
const _same = [
  ['sabar', 'samir'],
  ['denbi', 'danbi', 'dembi', 'dambi'],
  ['tawbad', 'tobad', 'towbad'],
  ['zako', 'zakada', 'zaka', 'sako', 'sakada', 'seko'],
  ['son', 'somo', 'soma', 'somi'],
  ['agon', 'agom'],
];

List<String> _spellings(String word) {
  if (word == 'ebe') return const ['ale']; // the translation says Alle
  for (final g in _same) {
    if (g.contains(word)) return g;
  }
  return [word];
}

final _word = RegExp('[\\p{L}\'’‘-]+', unicode: true);

/// An ayah whose meaning has the words looked for, and where they are in it.
typedef MeaningHit = ({
  int sura,
  int aya, // of Ad-Duri
  int hafsAya,
  String text,
  List<(int, int)> found,
});

typedef _Entry = ({MeaningRow row, List<(String, int, int)> words});

class SomaliSearch {
  SomaliSearch._();
  static final instance = SomaliSearch._();

  List<_Entry>? _entries;

  Future<List<_Entry>> _load() async => _entries ??= [
        for (final r in await Translation.instance.all())
          (
            row: r,
            words: [
              for (final m in _word.allMatches(r.text))
                (foldSomali(m[0]!), m.start, m.end)
            ],
          ),
      ];

  /// The ayat whose Somali meaning has every word of [query], or words that
  /// begin so ("samir" finds "samirka").
  Future<List<MeaningHit>> search(String query, {int limit = 300}) async {
    final asked = [
      for (final m in _word.allMatches(query))
        if (foldSomali(m[0]!) case final w when w.isNotEmpty) _spellings(w)
    ];
    if (!asked.any((forms) => forms.first.length > 2)) return const [];
    final out = <MeaningHit>[];
    for (final e in await _load()) {
      final found = <(int, int)>[];
      final all = asked.every((forms) {
        var any = false;
        for (final (w, from, to) in e.words) {
          if (forms.any(w.startsWith)) {
            any = true;
            found.add((from, to));
          }
        }
        return any;
      });
      if (!all) continue;
      found.sort((a, b) => a.$1.compareTo(b.$1));
      out.add((
        sura: e.row.sura,
        aya: e.row.doori,
        hafsAya: e.row.aya,
        text: e.row.text,
        found: found,
      ));
      if (out.length == limit) break;
    }
    return out;
  }
}

// ---- surahs and places ----

String _simpleAr(String s) => s
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[آأإٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه');

/// A name in Latin letters, English or Somali: "Yaasiin" is Ya-Sin, "Raxmaan"
/// Ar-Rahman, "Cimraan" 'Imran.
String _latin(String s) => foldSomali(s
    .toLowerCase()
    .replaceAll('x', 'h')
    .replaceAll('c', '')
    .replaceAll(RegExp('[^a-z0-9]'), ''));

/// The surahs with [query] in their name, or with that number.
List<Surah> matchSurahs(List<Surah> surahs, String query) {
  final q = query.trim();
  final ar = _simpleAr(q), en = _latin(q);
  final arabic = RegExp('[\u0600-\u06FF]').hasMatch(q);
  return [
    for (final s in surahs)
      if (arabic
          ? _simpleAr(s.nameAr).contains(ar)
          : '${s.number}' == q ||
              (en.isNotEmpty && _latin(s.nameEn).contains(en)))
        s
  ];
}

/// "٢:٢٥٥" as "2:255".
String latinDigits(String s) => s.replaceAllMapped(
    RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0660}');

enum PlaceKind { surah, page, juz, ayah }

/// A place in the Quran that the words name: a surah, "2:255", "bogga 50",
/// "juz 30". [number] is that of the surah, page, juz or ayah.
typedef FoundPlace = ({
  PlaceKind kind,
  int number,
  int sura,
  int aya,
  Riwaya riwaya
});

/// Surahs, pages and juz are those of [riwaya].
Future<List<FoundPlace>> findPlaces(List<Surah> surahs, String query,
    {Riwaya riwaya = Riwaya.doori}) async {
  final q = latinDigits(query.trim());
  final quran = riwaya.quran;
  final out = <FoundPlace>[];
  void add(PlaceKind kind, int number, int sura, int aya,
          [Riwaya? of]) =>
      out.add((
        kind: kind,
        number: number,
        sura: sura,
        aya: aya,
        riwaya: of ?? riwaya
      ));

  Future<void> page(int n) async {
    if (n < 1 || n > 604) return;
    // one that begins on the page, so that the page itself opens
    final a = (await quran.pageAyahs(n)).firstOrNull ??
        await quran.firstAyahOnPage(n);
    add(PlaceKind.page, n, a.sura, a.aya);
  }

  Future<void> juz(int n) async {
    if (n < 1 || n > 30) return;
    final a = await quran.firstOfJuz(n);
    add(PlaceKind.juz, n, a.sura, a.aya);
  }

  // The two riwayat number the ayat each in its own way: both are offered.
  Future<void> ayah(int sura, int aya) async {
    for (final r in [
      riwaya,
      ...Riwaya.values.where((o) => o != riwaya),
    ]) {
      if (await r.quran.ayah(sura, aya) != null) {
        add(PlaceKind.ayah, aya, sura, aya, r);
      }
    }
  }

  if (int.tryParse(q) case final n?) {
    if (n >= 1 && n <= 114) add(PlaceKind.surah, n, n, 1);
    await page(n);
    await juz(n);
    return out;
  }
  if (RegExp(r'^(\d{1,3})\s*[:.,/ ]\s*(\d{1,3})$').firstMatch(q)
      case final m?) {
    await ayah(int.parse(m[1]!), int.parse(m[2]!));
    return out;
  }
  if (RegExp(r'^(\D+?)\s*(\d{1,3})$').firstMatch(q) case final m?) {
    final name = m[1]!.toLowerCase().trim(), n = int.parse(m[2]!);
    if (const {'bog', 'bogga', 'page', 'صفحة'}.contains(name)) {
      await page(n);
    } else if (const {'juz', 'juzka', 'jus', 'juska', 'جزء'}.contains(name)) {
      await juz(n);
    } else if (name.length > 1) {
      // "baqara 255"
      final s = matchSurahs(surahs, name).firstOrNull;
      if (s != null) await ayah(s.number, n);
    }
    return out;
  }
  if (q.length > 1) {
    for (final s in matchSurahs(surahs, q).take(5)) {
      add(PlaceKind.surah, s.number, s.number, 1);
    }
  }
  return out;
}
