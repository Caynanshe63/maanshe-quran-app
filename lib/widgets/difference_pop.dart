import 'package:flutter/material.dart';

import '../data/difference_marks.dart';
import '../differ.dart' show wordRanges;
import '../l10n.dart';
import '../main.dart' show diffColor;
import '../riwaya.dart';
import 'quran_ink.dart';

/// The words of [words] (ayah, word counted from 0) in surah [sura] of
/// [r], each whole, as the reader shows them.
Future<String?> _wordsOf(Riwaya r, int sura, List<(int, int)> words) async {
  final out = <String>[];
  for (final (aya, w) in words) {
    final a = await r.quran.ayah(sura, aya);
    if (a == null) return null;
    final shown = r.show(a.text);
    final ranges = wordRanges(shown);
    if (w >= ranges.length) return null;
    out.add(shown.substring(ranges[w].$1, ranges[w].$2));
  }
  return out.isEmpty ? null : out.join(' ');
}

/// A small box by the tapped word, at [at] on the screen: what the other
/// riwaya reads in that place, above what [riwaya] reads.
Future<void> showDifferencePop(BuildContext context,
    {required Offset at,
    required Riwaya riwaya,
    required int sura,
    required int aya,
    required int word}) async {
  final d = await DifferenceMarks.instance.place(riwaya, sura, aya, word);
  if (d == null || !context.mounted) return;
  final other = riwaya == Riwaya.doori ? Riwaya.hafs : Riwaya.doori;
  final mine = riwaya == Riwaya.doori ? d.dooriWords : d.hafsWords;
  final theirs = riwaya == Riwaya.doori ? d.hafsWords : d.dooriWords;
  final otherText = await _wordsOf(other, sura, theirs) ??
      (riwaya == Riwaya.doori ? d.hafs : d.doori);
  final myText = await _wordsOf(riwaya, sura, mine) ??
      (riwaya == Riwaya.doori ? d.doori : d.hafs);
  final otherAya = riwaya == Riwaya.doori ? d.hafsAya : d.dooriAya;
  final myAya = riwaya == Riwaya.doori ? d.dooriAya : d.hafsAya;
  if (!context.mounted) return;

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'close',
    barrierColor: Colors.black.withValues(alpha: .12),
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (context, a, b) => _Pop(
      at: at,
      other: (other, '$sura:$otherAya', otherText),
      mine: (riwaya, '$sura:$myAya', myText),
    ),
    transitionBuilder: (context, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(begin: .85, end: 1.0)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
        alignment: Alignment.topCenter,
        child: child,
      ),
    ),
  );
}

class _Pop extends StatelessWidget {
  const _Pop({required this.at, required this.other, required this.mine});
  final Offset at;
  final (Riwaya, String, String) other, mine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    const width = 290.0;
    final left = (at.dx - width / 2).clamp(10.0, size.width - width - 10);
    // below the word, or above it near the bottom of the screen
    final below = at.dy < size.height * .62;

    Widget side((Riwaya, String, String) s, {required bool main}) {
      final (r, ref, text) = s;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${context.t(r.name)} · $ref',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: main ? FontWeight.w700 : FontWeight.w500,
                  color: main ? diffColor(context) : scheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text(text,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: quranStyle(context,
                      size: main ? 30 : 22,
                      color: main ? diffColor(context) : scheme.onSurface,
                      height: 1.7)
                  .copyWith(fontFamily: r.font)),
        ],
      );
    }

    return Stack(children: [
      Positioned(
        left: left,
        width: width,
        top: below ? at.dy + 22 : null,
        bottom: below ? null : size.height - at.dy + 22,
        child: Material(
          key: const Key('differencePop'),
          color: scheme.surfaceContainerHigh,
          elevation: 8,
          shadowColor: Colors.black54,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: diffColor(context).withValues(alpha: .6), width: 1.2)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              side(other, main: true),
              const Divider(height: 14),
              side(mine, main: false),
            ]),
          ),
        ),
      ),
    ]);
  }
}
