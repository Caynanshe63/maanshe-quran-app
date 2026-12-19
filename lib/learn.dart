import 'dart:math';

import 'data/arabic.dart';
import 'data/quran_repository.dart';

/// Learning to read Arabic: the letters, the marks, and practice. The
/// examples from the Quran are taken from the Quran text of the app; nothing
/// of the Quran is written here.

class Letter {
  const Letter(this.char, this.name, this.sound,
      {this.joins = true, this.en});

  final String char;

  /// Name and sound in Latin letters as Somali writes them (x for ح, c for
  /// ع). Only an aid: the true sound is learnt from a teacher.
  final String name, sound;

  /// False for the six letters that never join the letter after them.
  final bool joins;

  /// Name and sound in English writing, where it differs.
  final (String, String)? en;

  String nameIn(bool english) => english ? en?.$1 ?? name : name;
  String soundIn(bool english) => english ? en?.$2 ?? sound : sound;

  /// The shape alone, at the start, in the middle and at the end of a word.
  /// A joiner (U+200D) beside the letter makes the font draw that shape.
  String get alone => char;
  String get first => joins ? '$char‍' : char;
  String get middle => joins ? '‍$char‍' : '‍$char';
  String get last => '‍$char';
}

const letters = [
  Letter('ا', 'Alif', '', joins: false),
  Letter('ب', 'Baa', 'b'),
  Letter('ت', 'Taa', 't'),
  Letter('ث', 'Thaa', 'th'),
  Letter('ج', 'Jiim', 'j'),
  Letter('ح', 'Xaa', 'x', en: ('Ḥaa', 'ḥ')),
  Letter('خ', 'Khaa', 'kh'),
  Letter('د', 'Daal', 'd', joins: false),
  Letter('ذ', 'Dhaal', 'dh', joins: false),
  Letter('ر', 'Raa', 'r', joins: false),
  Letter('ز', 'Zaay', 'z', joins: false),
  Letter('س', 'Siin', 's'),
  Letter('ش', 'Shiin', 'sh'),
  Letter('ص', 'Ṣaad', 'ṣ'),
  Letter('ض', 'Ḍaad', 'ḍ'),
  Letter('ط', 'Ṭaa', 'ṭ'),
  Letter('ظ', 'Ẓaa', 'ẓ'),
  Letter('ع', 'Cayn', 'c', en: ('ʿAyn', 'ʿ')),
  Letter('غ', 'Ghayn', 'gh'),
  Letter('ف', 'Faa', 'f'),
  Letter('ق', 'Qaaf', 'q'),
  Letter('ك', 'Kaaf', 'k'),
  Letter('ل', 'Laam', 'l'),
  Letter('م', 'Miim', 'm'),
  Letter('ن', 'Nuun', 'n'),
  Letter('ه', 'Haa', 'h'),
  Letter('و', 'Waaw', 'w', joins: false),
  Letter('ي', 'Yaa', 'y'),
];

/// A letter with a mark, as read: "ba", "bin", "buu".
enum Mark {
  fatha('َ', 'a'),
  kasra('ِ', 'i'),
  damma('ُ', 'u'),
  fathatan('ًا', 'an'),
  kasratan('ٍ', 'in'),
  dammatan('ٌ', 'un'),
  longA('َا', 'aa'),
  longI('ِي', 'ii'),
  longU('ُو', 'uu');

  const Mark(this.after, this.sound);
  final String after, sound;

  static const short = [fatha, kasra, damma];
  static const long = [longA, longI, longU];
  static const tanween = [fathatan, kasratan, dammatan];
}

String syllable(Letter l, Mark m) => '${l.char}${m.after}';
String reading(Letter l, Mark m, {bool english = false}) =>
    '${l.soundIn(english)}${m.sound}';

/// One question: a syllable and four readings, one of them right.
class Question {
  Question(this.letter, this.mark, this.choices, this.answer);
  final Letter letter;
  final Mark mark;
  final List<String> choices;
  final String answer;

  String get text => syllable(letter, mark);
}

/// [count] questions with the [marks] given, on every letter but alif.
List<Question> quiz(List<Mark> marks,
    {int count = 10, Random? random, bool english = false}) {
  final r = random ?? Random();
  final pool = letters.where((l) => l.sound.isNotEmpty).toList();
  final others = Mark.values;
  return [
    for (var i = 0; i < count; i++)
      () {
        final l = pool[r.nextInt(pool.length)];
        final m = marks[r.nextInt(marks.length)];
        // From the marks of the lesson first, then the others.
        final wrong = [
          ...marks.where((o) => o != m).toList()..shuffle(r),
          ...others.where((o) => !marks.contains(o)).toList()..shuffle(r),
        ].take(3)
            .map((o) => reading(l, o, english: english));
        final right = reading(l, m, english: english);
        return Question(l, m, [right, ...wrong]..shuffle(r), right);
      }(),
  ];
}

/// What a lesson points out in the Quran text.
enum Feature { fatha, kasra, damma, sukun, madd, tanween, shadda }

const _marks = 'ًٌٍَُِّْۡ';

bool _has(String written, Feature f) {
  // As shown: the text stores hamzat al-wasl as alif with kasra and a sign.
  final word = showWasl(written);
  bool followedBy(String a, String b) {
    for (var i = word.indexOf(a + b);
        i >= 0;
        i = word.indexOf(a + b, i + 1)) {
      final next = i + 2 < word.length ? word[i + 2] : '';
      if (!_marks.contains(next)) return true; // the letter has no mark
    }
    return false;
  }

  return switch (f) {
    Feature.fatha => word.contains('َ'),
    Feature.kasra => word.contains('ِ'),
    Feature.damma => word.contains('ُ'),
    // The mushaf writes sukun as a small head (U+06E1).
    Feature.sukun => word.contains('ۡ') || word.contains('ْ'),
    Feature.madd => followedBy('َ', 'ا') ||
        followedBy('ِ', 'ي') ||
        followedBy('ُ', 'و'),
    Feature.tanween => word.contains(RegExp('[ًٌٍ]')),
    Feature.shadda => word.contains('ّ'),
  };
}

/// Short surahs, where the examples are looked for.
const _surahs = [1, 112, 113, 114, 108, 103, 110, 111, 106, 105, 109, 97];

typedef Example = ({String word, int sura, int aya});

/// Up to [count] words of the Quran with [f], each from another ayah, and
/// none of the words in [skip].
Future<List<Example>> examples(Feature f,
    {int count = 3, Set<String> skip = const {}}) async {
  final found = <Example>[];
  final repo = QuranRepository.instance;
  for (final sura in _surahs) {
    for (var aya = 1; found.length < count; aya++) {
      final a = await repo.ayah(sura, aya);
      if (a == null) break;
      final word = a.text
          .split(RegExp('[  ]+'))
          .where((w) => !w.contains(RegExp('[٠-٩]')))
          .where((w) => w.runes.length >= 3)
          .where((w) => !skip.contains(w) && _has(w, f))
          .firstOrNull;
      if (word != null) found.add((word: word, sura: sura, aya: aya));
    }
    if (found.length >= count) break;
  }
  return found;
}
