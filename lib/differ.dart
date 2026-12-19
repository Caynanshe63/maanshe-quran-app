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
typedef Cluster = ({String text, String base, String marks});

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
    while (i < runes.length && _isMark(runes[i])) {
      final m = runes[i++];
      if (_ignored(m)) continue;
      marks.add(m == 0x0652 ? 0x06E1 : m); // sukun: one shape in each font
    }
    marks.sort();
    out.add((
      text: String.fromCharCodes(runes.sublist(start, i)),
      base: String.fromCharCode(base),
      marks: String.fromCharCodes(marks),
    ));
  }
  return out;
}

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
  bool same(Cluster p, Cluster q) => p.base == q.base && p.marks == q.marks;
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
      c.map((e) => e.base).where((b) => b != ' ').join();
  bool none(List<Cluster> c, List<bool> d) =>
      ![for (var k = 0; k < c.length; k++) d[k] && c[k].base != ' ']
          .contains(true);
  final apart = none(x, da) && none(y, db);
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
