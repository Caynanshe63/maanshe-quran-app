import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models/surah.dart';
import '../riwaya.dart';
import 'quran_ink.dart';

/// Renders one mushaf page from its digital lines (no images / PDF).
///
/// Every page has 15 lines (the two opening pages have 8). The font size is
/// chosen so the widest line fits the width and all lines fit the height;
/// full lines are justified word by word, like a printed mushaf.
///
/// With [zoom] above 1 the text is that much larger: the words of the page
/// flow into as many lines as they need and the page scrolls.
///
/// A Hafs page has no printed lines in its data (see [Riwaya.printedLines]):
/// its words flow, in the size that fills the page.
class MushafPage extends StatelessWidget {
  const MushafPage({
    super.key,
    required this.pageNumber,
    required this.lines,
    this.textColor,
    this.zoom = 1,
    this.riwaya = Riwaya.doori,
    this.marks = const {},
    this.mark,
    this.onMark,
    this.onAyah,
    this.stopped,
    this.tint,
  });

  final int pageNumber;
  final List<MushafLine> lines;
  final Color? textColor;
  final double zoom;
  final Riwaya riwaya;

  /// The words to colour where the riwayat differ, by (surah, ayah), in
  /// [mark].
  final Map<(int, int), Set<int>> marks;
  final Color? mark;

  /// Called with the place of a coloured word that was tapped.
  final void Function(int sura, int aya, int word, Offset at)? onMark;

  /// Called with the ayah that was tapped, beside the coloured words.
  final void Function(int sura, int aya)? onAyah;

  /// The ayah the reader stopped at, behind it the colour [tint].
  final (int, int)? stopped;
  final Color? tint;

  /// Ad-Duri ayat split over two pages: their words are not counted from the
  /// start of the line, so they are not coloured.
  static const _split = {(2, 218), (4, 44), (14, 27), (24, 36), (24, 42)};

  Set<int> _marked(MushafLine l) =>
      riwaya == Riwaya.doori && _split.contains((l.sura, l.aya))
          ? const {}
          : marks[(l.sura, l.aya)] ?? const {};

  static const _base = 20.0;
  static const _rows = 15;

  /// Width and height of each line at the size [_base], by page. Measuring is
  /// the slow part, and a page is laid out again whenever it is opened.
  static final _sizes = <int, List<Size>>{};

  List<Size> get _lineSizes => _sizes[pageNumber] ??= [
        for (final l in lines)
          l.kind == LineKind.ayah
              ? _measure(_words(l), riwaya.font)
              : Size.zero,
      ];

  String _words(MushafLine l) =>
      riwaya.show(l.text).split(' ').where((w) => w.isNotEmpty).join(' ');

  /// Font size that makes a flowing page fill its box, by page and box.
  static final _fitted = <String, double>{};

  /// Word space of the font, and the smallest one used (shares of the size).
  static const _space = .22, _minSpace = .12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = textColor ?? theme.colorScheme.onSurface;
    final accent = theme.colorScheme.primary;
    final opening = pageNumber <= 2;

    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth;
      if (!riwaya.printedLines) {
        final fs = zoom > 1
            ? width / 16 * zoom
            : _fit(context, width, box.maxHeight, accent, opening);
        return _flowing(quranStyle(context, size: fs, color: color, height: 1),
            width, accent, opening,
            scroll: zoom > 1, height: box.maxHeight);
      }
      final rows = opening ? math.max(lines.length, 8) : _rows;
      final lineH = box.maxHeight / rows;

      // Measure at a base size, then scale.
      double widest = 1, tallest = 1;
      final sizes = _lineSizes;
      for (final (i, l) in lines.indexed) {
        if (l.kind != LineKind.ayah) continue;
        // The fullest line sets the size of the page. Its words may stand
        // closer together, so that all lines become larger.
        final gaps = opening ? 0 : ' '.allMatches(_words(l)).length;
        widest = math.max(
            widest, sizes[i].width - gaps * (_space - _minSpace) * _base);
        tallest = math.max(tallest, sizes[i].height);
      }
      var fs = _base * (width / widest);
      final highest = _base * (lineH / tallest) * 1.12;
      fs = math.min(fs, highest);
      if (opening) fs = math.min(fs, width / 14);
      // Printed lines differ in length, so the fitted size differs from page
      // to page. Enlarged text has one size on all pages.
      if (zoom > 1) fs = math.min(width / 16, highest) * zoom;

      final style = quranStyle(context, size: fs, color: color, height: 1);
      if (zoom > 1) return _flowing(style, width, accent, opening);

      final children = <Widget>[];
      if (opening) {
        // the two opening pages are centred vertically
        final pad = (rows - lines.length) / 2;
        if (pad > 0) children.add(SizedBox(height: lineH * pad));
      }
      for (final (i, l) in lines.indexed) {
        children.add(SizedBox(
          height: lineH,
          width: width,
          child: Center(
              child: _line(l, style, width, accent, opening,
                  natural: sizes[i].width * fs / _base)),
        ));
      }

      return Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        ),
      );
    });
  }

  /// The words of the page at size [fs], as [_flowing] lays them out: their
  /// height.
  double _height(BuildContext context, double fs, double width, Color accent,
      bool opening) {
    final style = quranStyle(context, size: fs, color: Colors.black, height: 1);
    var h = 0.0;
    for (final (text, header) in _blocks()) {
      if (header) {
        // the title box or basmala, with the space around it in [_flowing]
        h += fs * 2.6;
        continue;
      }
      final tp = TextPainter(
        text: quranSpan(text, style.copyWith(height: _flowHeight), accent),
        textDirection: TextDirection.rtl,
        textAlign: opening ? TextAlign.center : TextAlign.justify,
      )..layout(maxWidth: width);
      h += tp.height;
      tp.dispose();
    }
    return h;
  }

  /// The largest size at which the page fits its box, found by halving.
  double _fit(BuildContext context, double width, double height, Color accent,
      bool opening) {
    final key = '${riwaya.name}/$pageNumber/${width.round()}x${height.round()}'
        '/${QuranInk.of(context).name}';
    final known = _fitted[key];
    if (known != null) return known;
    var lo = 8.0, hi = width / (opening ? 9 : 11);
    for (var i = 0; i < 9; i++) {
      final mid = (lo + hi) / 2;
      if (_height(context, mid, width, accent, opening) <= height) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return _fitted[key] = lo;
  }

  static const _flowHeight = 1.9;

  /// The text between two headers as one block, and each header: (text, is
  /// it a header).
  List<(String, bool)> _blocks() {
    final out = <(String, bool)>[];
    final words = <String>[];
    void flush() {
      if (words.isEmpty) return;
      out.add((words.join(' '), false));
      words.clear();
    }

    for (final l in lines) {
      if (l.kind == LineKind.ayah) {
        words.add(riwaya.show(l.text).trim());
        continue;
      }
      flush();
      out.add((l.text, true));
    }
    flush();
    return out;
  }

  /// The larger view: the ayah lines between two headers become one text.
  /// Hafs pages are always shown so; at size 1 without scrolling.
  Widget _flowing(TextStyle style, double width, Color accent, bool opening,
      {bool scroll = true, double height = 0}) {
    final children = <Widget>[];
    final words = <MushafLine>[];
    void flush() {
      if (words.isEmpty) return;
      // the same text as [_blocks] gives, one ayah after the other
      final text = Text.rich(
        TextSpan(style: style.copyWith(height: _flowHeight), children: [
          for (final (i, l) in words.indexed) ...[
            if (i > 0) const TextSpan(text: ' '),
            quranSpan(
                riwaya.show(l.text).trim(),
                (l.sura, l.aya) == stopped && tint != null
                    ? TextStyle(backgroundColor: tint)
                    : const TextStyle(),
                accent,
                marked: _marked(l),
                mark: mark,
                onMark: onMark == null
                    ? null
                    : (w, at) => onMark!(l.sura, l.aya, w, at)),
          ],
        ]),
        textAlign: opening ? TextAlign.center : TextAlign.justify,
      );
      children.add(onAyah == null ? text : _touched(text, [...words]));
      words.clear();
    }

    for (final l in lines) {
      if (l.kind == LineKind.ayah) {
        words.add(l);
        continue;
      }
      flush();
      children.add(Padding(
        padding: EdgeInsets.symmetric(vertical: style.fontSize! * .35),
        child: Center(
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _line(l, style, width, accent, opening)),
        ),
      ));
    }
    flush();
    final column = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    // At size 1 the page was sized to fit; should a phone draw it a little
    // taller, it can still be moved rather than be cut.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        physics: scroll ? null : const ClampingScrollPhysics(),
        child: scroll
            ? column
            : ConstrainedBox(
                constraints: BoxConstraints(minHeight: height), child: column),
      ),
    );
  }

  /// [text], where a tap finds the ayah of [ayat] at that place.
  Widget _touched(Widget text, List<MushafLine> ayat) => Builder(
        builder: (context) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            RenderParagraph? drawn;
            void look(RenderObject o) {
              if (o is RenderParagraph) {
                drawn = o;
              } else {
                o.visitChildren(look);
              }
            }

            look(context.findRenderObject()!);
            final p = drawn;
            if (p == null) return;
            final at = p
                .getPositionForOffset(p.globalToLocal(d.globalPosition))
                .offset;
            var end = 0;
            for (final l in ayat) {
              end += riwaya.show(l.text).trim().length + 1; // and the space
              if (at < end) return onAyah!(l.sura, l.aya);
            }
            onAyah!(ayat.last.sura, ayat.last.aya);
          },
          child: text,
        ),
      );

  static Size _measure(String text, String family) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(fontFamily: family, fontSize: _base, height: 1)),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    final size = tp.size;
    tp.dispose();
    return size;
  }

  Widget _line(
      MushafLine l, TextStyle style, double width, Color accent, bool opening,
      {double natural = 0}) {
    switch (l.kind) {
      case LineKind.title:
        return Container(
          width: width * .92,
          padding: EdgeInsets.symmetric(vertical: style.fontSize! * .12),
          decoration: BoxDecoration(
            border: Border.all(color: accent.withValues(alpha: .7), width: 1.2),
            borderRadius: BorderRadius.circular(style.fontSize! * .5),
            color: accent.withValues(alpha: .06),
          ),
          alignment: Alignment.center,
          child: Text(
            'سُورَةُ ${l.text}',
            style: style.copyWith(
                color: accent,
                fontSize: style.fontSize! * .95,
                shadows: const []),
            overflow: TextOverflow.visible,
            softWrap: false,
          ),
        );
      case LineKind.basmala:
        return Text(riwaya.show(l.text),
            style: style, overflow: TextOverflow.visible, softWrap: false);
      case LineKind.ayah:
        // Mushaf lines are full width; only a genuinely short line (rare)
        // is centred instead of being stretched.
        if (opening || natural < width * .55) {
          return Text.rich(quranSpan(riwaya.show(l.text), style, accent),
              overflow: TextOverflow.visible,
              softWrap: false,
              textAlign: TextAlign.center);
        }
        final words = _words(l);
        final gaps = ' '.allMatches(words).length;
        return Text.rich(
            quranSpan(
                words,
                style.copyWith(
                    wordSpacing: gaps == 0 ? 0 : (width - natural) / gaps),
                accent),
            overflow: TextOverflow.visible,
            softWrap: false);
    }
  }
}
