/// Where two spellings of the same place differ, letter by letter: which
/// letters (with their vowels) are not the same, and whether only the vowels
/// changed. Used to colour the places where Ad-Duri and Hafs differ.
library;

/// What changed at a place.
enum Change {
  vowels, // the same letters, other vowels or signs
  letters, // another letter
  word, // a word only one of the two has
  apart, // the same letters, written as one word or as two
}

/// One letter with the marks written on it.
typedef Cluster = ({
  String text,
  String base,
  String marks,
  bool imala,
  bool tasheel,
});

bool _isMark(int c) =>
    (c >= 0x064B && c <= 0x065F) ||
    c == 0x0670 ||
    (c >= 0x06D6 && c <= 0x06ED) ||
    (c >= 0x08D3 && c <= 0x08FF) ||
    c == 0x0640 || // tatweel carries marks
    c == 0x200D;

/// Signs that only mark pauses, wasl or the shape in one font: the same as
/// the comparison in tool/build_differences.py.
bool _ignored(int c) =>
    (c >= 0x06D6 && c <= 0x06E0) ||
    (c >= 0x06E2 && c <= 0x06ED) ||
    c == 0x0653 ||
    c == 0x0640 ||
    c == 0x200D;

List<Cluster> clusters(String s) {
  final out = <Cluster>[];
  final runes = s.runes.toList();
  var i = 0;
  while (i < runes.length) {
    final start = i;
    final base = runes[i++];
    final marks = <int>[];
    var imala = false, tasheel = false;
    while (i < runes.length && _isMark(runes[i])) {
      final m = runes[i++];
      if (m == 0x06EA || m == 0x06ED) imala = true; // Ad-Duri's signs below
      if (m == 0x06EC) tasheel = true; // a hamza or a vowel read lightly
      if (_ignored(m)) continue;
      marks.add(m == 0x0652 ? 0x06E1 : m); // sukun: one shape in each font
    }
    marks.sort();
    out.add((
      text: String.fromCharCodes(runes.sublist(start, i)),
      base: String.fromCharCode(base),
      marks: String.fromCharCodes(marks),
      imala: imala,
      tasheel: tasheel,
    ));
  }
  return out;
}

/// The letter under Ad-Duri's sign of tasheel, and Hafs' hamza on it.
const _hamza = {
  '\u0627': {'\u0623', '\u0625'},
  '\u0648': {'\u0624'},
  '\u064A': {'\u0626'},
  '\u0649': {'\u0626'},
};

String _sorted(String s) => (s.split('')..sort()).join();

/// The two spellings in clusters, with the ones that differ marked.
typedef Compared = ({
  Change change,
  List<(String, bool)> a, // (text, differs)
  List<(String, bool)> b,
});

Compared compare(String a, String b) {
  if (a.trim().isEmpty || b.trim().isEmpty) {
    return (
      change: Change.word,
      a: [if (a.isNotEmpty) (a, true)],
      b: [if (b.isNotEmpty) (b, true)],
    );
  }
  final x = clusters(a), y = clusters(b);
  // Ad-Duri's signs are not shown as differences, at the owner's request:
  // below a letter in place of a fatha or kasra (imala, taqlil; those words
  // write ي for ى, and ا for إ), and tasheel on the letter that carries
  // Hafs' hamza (اَ۬لَآ for أَلَآ), its vowel read lightly.
  bool same(Cluster p, Cluster q) {
    final bases = {p.base, q.base};
    final ya = bases.containsAll(['ي', 'ى']);
    if ((p.base == q.base || ya) && p.marks == q.marks) return true;
    if (p.tasheel != q.tasheel) {
      final (d, h) = p.tasheel ? (p, q) : (q, p);
      if (d.base != h.base && !(_hamza[d.base]?.contains(h.base) ?? false)) {
        return false;
      }
      return [
        h.marks,
        _sorted('${h.marks}\u0670'),
        for (final v in ['\u064E', '\u064F', '\u0650'])
          h.marks.replaceFirst(v, ''),
      ].contains(d.marks);
    }
    if (p.imala == q.imala) return false;
    final (d, h) = p.imala ? (p, q) : (q, p);
    if (d.base != h.base &&
        !(ya || bases.containsAll(['\u0627', '\u0625']))) {
      return false;
    }
    return [
      h.marks,
      for (final v in ['\u064E', '\u0650']) h.marks.replaceFirst(v, ''),
    ].contains(d.marks);
  }
  // longest common subsequence of clusters
  final n = x.length, m = y.length;
  final t = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      t[i][j] = same(x[i], y[j])
          ? t[i + 1][j + 1] + 1
          : (t[i + 1][j] > t[i][j + 1] ? t[i + 1][j] : t[i][j + 1]);
    }
  }
  final da = List.filled(n, true), db = List.filled(m, true);
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (same(x[i], y[j])) {
      da[i++] = false;
      db[j++] = false;
    } else if (t[i + 1][j] >= t[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  String letters(List<Cluster> c) =>
      c.map((e) => e.base == '\u0649' ? '\u064A' : e.base)
          .where((b) => b != ' ')
          .join(); // ى and ي: one letter here
  bool none(List<Cluster> c, List<bool> d) =>
      ![for (var k = 0; k < c.length; k++) d[k] && c[k].base != ' ']
          .contains(true);
  // A space only one of them has; with nothing else different: apart.
  bool space(List<Cluster> c, List<bool> d) =>
      [for (var k = 0; k < c.length; k++) d[k] && c[k].base == ' ']
          .contains(true);
  final apart = none(x, da) &&
      none(y, db) &&
      (space(x, da) || space(y, db));
  final change = apart
      ? Change.apart
      : letters(x) == letters(y)
          ? Change.vowels
          : Change.letters;
  // Only a space differs: both are coloured whole.
  if (apart) {
    da.fillRange(0, n, true);
    db.fillRange(0, m, true);
  }
  List<(String, bool)> merge(List<Cluster> c, List<bool> d) {
    final out = <(String, bool)>[];
    for (var k = 0; k < c.length; k++) {
      final diff = d[k] && c[k].base != ' ';
      if (out.isNotEmpty && out.last.$2 == diff) {
        out.last = (out.last.$1 + c[k].text, diff);
      } else {
        out.add((c[k].text, diff));
      }
    }
    return out;
  }

  return (change: change, a: merge(x, da), b: merge(y, db));
}


// ---- words of an ayah, counted as tool/build_differences.py counts them ----

final _word = RegExp('[^ \u00A0]+');
final _number = RegExp('[\u0660-\u0669]');

/// Where each word of [shown] (an ayah as shown) begins and ends: the n-th
/// is word n. Ayah numbers and the signs ۞ ۩ are not words.
List<(int, int)> wordRanges(String shown) => [
      for (final m in _word.allMatches(shown))
        if (!_number.hasMatch(m[0]!) && m[0] != '\u06DE' && m[0] != '\u06E9')
          (m.start, m.end),
    ];
