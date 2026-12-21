import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../main.dart' show gold;
import 'quran_ink.dart';

final _word = RegExp(r'\S+');
final _number = RegExp(r'^[٠-٩]+$');

/// Where the words of an ayah are, without the number at its end.
List<(int, int)> ayahWords(String text) => [
      for (final m in _word.allMatches(text))
        if (!_number.hasMatch(m[0]!)) (m.start, m.end),
    ];

/// An ayah with some of its words left out: only a line where they are. The
/// text itself is passed on as it is; a hidden word is written in no colour.
/// A tap on the line shows the word.
class AyahWithGaps extends StatefulWidget {
  const AyahWithGaps(
      {super.key,
      required this.text,
      required this.style,
      required this.hidden,
      required this.onShow});
  final String text;
  final TextStyle style;
  final Set<int> hidden;
  final void Function(int word) onShow;

  @override
  State<AyahWithGaps> createState() => _AyahWithGapsState();
}

class _AyahWithGapsState extends State<AyahWithGaps> {
  late final _taps = [
    for (var w = 0; w < ayahWords(widget.text).length; w++)
      TapGestureRecognizer()..onTap = () => widget.onShow(w),
  ];

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    const gap = TextStyle(
        color: Colors.transparent,
        shadows: [],
        decoration: TextDecoration.underline,
        decorationColor: gold,
        decorationThickness: 1.6);
    final parts = <TextSpan>[];
    var at = 0;
    for (final (w, (from, to)) in ayahWords(text).indexed) {
      if (!widget.hidden.contains(w)) continue;
      if (from > at) parts.add(TextSpan(text: text.substring(at, from)));
      parts.add(TextSpan(
          text: text.substring(from, to), style: gap, recognizer: _taps[w]));
      at = to;
    }
    // the end, with the number of the ayah in its colour
    parts.add(quranSpan(text.substring(at), widget.style,
        Theme.of(context).colorScheme.primary));
    return Text.rich(TextSpan(style: widget.style, children: parts),
        textDirection: TextDirection.rtl);
  }
}

/// Bars in place of the lines of a hidden ayah: longer ayat have more.
class CoveredLines extends StatelessWidget {
  const CoveredLines({super.key, required this.length});
  final int length;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    final lines = (length / 55).ceil().clamp(1, 6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: FractionallySizedBox(
              alignment: Alignment.centerRight,
              widthFactor: i == lines - 1 ? .6 : 1,
              child: Container(
                height: 16,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
      ],
    );
  }
}
