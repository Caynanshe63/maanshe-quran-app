import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/arabic.dart';
import '../main.dart' show quranFont;
import '../models/surah.dart';
import 'quran_ink.dart';

/// Renders one mushaf page from its digital lines (no images / PDF).
///
/// Every page has 15 lines (the two opening pages have 8). The font size is
/// chosen so the widest line fits the width and all lines fit the height;
/// full lines are justified word by word, like a printed mushaf.
///
/// With [zoom] above 1 the text is that much larger: the words of the page
/// flow into as many lines as they need and the page scrolls.
class MushafPage extends StatelessWidget {
  const MushafPage({
    super.key,
    required this.pageNumber,
    required this.lines,
    this.textColor,
    this.zoom = 1,
  });

  final int pageNumber;
  final List<MushafLine> lines;
  final Color? textColor;
  final double zoom;

  static const _base = 20.0;
  static const _rows = 15;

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
      final rows = opening ? math.max(lines.length, 8) : _rows;
      final lineH = box.maxHeight / rows;

      // Measure at a base size, then scale.
      double widest = 1, tallest = 1;
      for (final l in lines) {
        if (l.kind != LineKind.ayah) continue;
        final text = showWasl(l.text).trim();
        final tp = _measure(text, _base);
        // The fullest line sets the size of the page. Its words may stand
        // closer together, so that all lines become larger.
        final gaps = opening ? 0 : ' '.allMatches(text).length;
        widest = math.max(
            widest, tp.width - gaps * (_space - _minSpace) * _base);
        tallest = math.max(tallest, tp.height);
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
      for (final l in lines) {
        children.add(SizedBox(
          height: lineH,
          width: width,
          child: Center(child: _line(l, style, width, accent, opening)),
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

  /// The larger view: the ayah lines between two headers become one text.
  Widget _flowing(TextStyle style, double width, Color accent, bool opening) {
    final children = <Widget>[];
    final words = <String>[];
    void flush() {
      if (words.isEmpty) return;
      children.add(Text(
        words.join(' '),
        style: style.copyWith(height: 1.9),
        textAlign: opening ? TextAlign.center : TextAlign.justify,
      ));
      words.clear();
    }

    for (final l in lines) {
      if (l.kind == LineKind.ayah) {
        words.add(showWasl(l.text).trim());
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  TextPainter _measure(String text, double size) => TextPainter(
        text: TextSpan(
            text: text,
            style: TextStyle(fontFamily: quranFont, fontSize: size, height: 1)),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout();

  Widget _line(MushafLine l, TextStyle style, double width, Color accent,
      bool opening) {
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
        return Text(showWasl(l.text),
            style: style, overflow: TextOverflow.visible, softWrap: false);
      case LineKind.ayah:
        final natural = _measure(showWasl(l.text), style.fontSize!).width;
        // Mushaf lines are full width; only a genuinely short line (rare)
        // is centred instead of being stretched.
        if (opening || natural < width * .55) {
          return Text(showWasl(l.text),
              style: style,
              overflow: TextOverflow.visible,
              softWrap: false,
              textAlign: TextAlign.center);
        }
        final words = showWasl(l.text).split(' ').where((w) => w.isNotEmpty).toList();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final w in words)
              Text(w,
                  style: style,
                  overflow: TextOverflow.visible,
                  softWrap: false),
          ],
        );
    }
  }
}
