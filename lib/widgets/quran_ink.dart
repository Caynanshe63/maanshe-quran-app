import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../differ.dart' show wordRanges;
import '../main.dart' show arabicUiFont, quranFont;
import '../riwaya.dart';

/// How thick the Quran and adhkar letters are drawn.
enum InkWeight {
  normal(0),
  bold(.011),
  extra(.02);

  const InkWeight(this.spread);

  /// Widening on each side, as a share of the font size.
  final double spread;

  static InkWeight parse(String? name) =>
      values.where((w) => w.name == name).firstOrNull ?? bold;
}

/// The thickness chosen by the user, for every Quran text below.
class QuranInk extends InheritedWidget {
  const QuranInk({super.key, required this.weight, required super.child});
  final InkWeight weight;

  static InkWeight of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<QuranInk>()?.weight ??
      InkWeight.bold;

  @override
  bool updateShouldNotify(QuranInk old) => old.weight != weight;
}

/// Text style of the Quran font. The font exists in one weight only, so a
/// thicker letter is the same letter drawn again a hair's breadth away on
/// four sides: every letter and mark keeps its shape and its place.
TextStyle quranStyle(BuildContext context,
    {required double size, required Color color, double? height}) {
  final d = size * QuranInk.of(context).spread;
  return TextStyle(
    fontFamily: RiwayaScope.of(context).font,
    fontSize: size,
    color: color,
    height: height,
    shadows: d == 0
        ? null
        : [
            for (final o in [
              Offset(d, 0),
              Offset(-d, 0),
              Offset(0, d * .7),
              Offset(0, -d * .7),
            ])
              Shadow(color: color, offset: o),
          ],
  );
}

final _ayahNumber = RegExp('[٠-٩]+');

/// Quran text with its ayah numbers in the colour [accent]. Only the colour
/// differs; the text is passed on as it is. A tap on a word in [marked]
/// calls [onMark] with the word and where on the screen it was tapped.
TextSpan quranSpan(String text, TextStyle style, Color accent,
    {Set<int> marked = const {},
    Color? mark,
    void Function(int word, Offset at)? onMark}) {
  final number = TextStyle(color: accent, shadows: const []);
  final parts = <TextSpan>[];
  void plain(int from, int to) {
    var at = from;
    for (final m in _ayahNumber.allMatches(text.substring(from, to))) {
      final s = from + m.start, e = from + m.end;
      if (s > at) parts.add(TextSpan(text: text.substring(at, s)));
      parts.add(TextSpan(text: m[0], style: number));
      at = e;
    }
    if (at < to) parts.add(TextSpan(text: text.substring(at, to)));
  }

  var at = 0;
  if (marked.isNotEmpty && mark != null) {
    // the words where the two riwayat differ, in another colour (only the
    // colour: another weight would break the joined letters apart)
    final ranges = wordRanges(text);
    for (final w in marked.toList()..sort()) {
      if (w >= ranges.length) continue;
      final (s, e) = ranges[w];
      if (s < at) continue;
      if (s > at) plain(at, s);
      parts.add(TextSpan(
          text: text.substring(s, e),
          style: TextStyle(color: mark),
          recognizer: onMark == null
              ? null
              : (TapGestureRecognizer()
                ..onTapUp = (d) => onMark(w, d.globalPosition))));
      at = e;
    }
  }
  plain(at, text.length);
  return TextSpan(style: style, children: parts);
}

final _punctuation = RegExp(r'[،؛؟!:.,()\[\]–-]+');
final _lamAlif = RegExp('لا([ً-ّ]+)');

/// Adhkar written like the Quran text: the same sukun, and the vowel of
/// lam-alif on the lam. Only the drawing changes, not the words.
String likeQuran(String text) =>
    text.replaceAll('ْ', 'ۡ').replaceAllMapped(_lamAlif, (m) => 'ل${m[1]}ا');

/// The Quran font has recitation signs in the places of the comma and other
/// punctuation, so those come from the interface font.
TextSpan dhikrSpan(String text, TextStyle style) {
  final s = likeQuran(text);
  final mark = TextStyle(
      fontFamily: arabicUiFont,
      fontFamilyFallback: const ['AppSans', quranFont],
      fontSize: style.fontSize! * .8,
      shadows: const []);
  final parts = <TextSpan>[];
  var at = 0;
  for (final m in _punctuation.allMatches(s)) {
    if (m.start > at) parts.add(TextSpan(text: s.substring(at, m.start)));
    parts.add(TextSpan(text: m[0], style: mark));
    at = m.end;
  }
  if (at < s.length) parts.add(TextSpan(text: s.substring(at)));
  return TextSpan(style: style, children: parts);
}
