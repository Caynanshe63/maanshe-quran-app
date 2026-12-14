import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/main.dart' show buildTheme, quranFont;
import 'package:maanshe_quran/models/surah.dart';
import 'package:maanshe_quran/widgets/mushaf_page.dart';

/// Renders real mushaf pages (from quran.db fixtures) with the real As-Susi
/// font at a phone size, checks there are no layout errors, and writes PNGs
/// to build/render/ for visual comparison with the printed As-Susi PDF.
void main() {
  final pages = (jsonDecode(File('test/fixtures/pages.json').readAsStringSync())
          as Map<String, dynamic>)
      .map((k, v) => MapEntry(
          int.parse(k),
          (v as List)
              .map((m) => MushafLine.fromMap(Map<String, Object?>.from(m as Map)))
              .toList()));

  setUpAll(() async {
    final font = FontLoader(quranFont)
      ..addFont(Future.value(ByteData.sublistView(
          File('assets/fonts/soosi.9.ttf').readAsBytesSync())));
    await font.load();
    Directory('build/render').createSync(recursive: true);
  });

  for (final dark in [false, true]) {
    for (final entry in pages.entries) {
      if (dark && entry.key != 49) continue;
      testWidgets('page ${entry.key}${dark ? ' dark' : ''}', (tester) async {
        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 2.75; // ~393 x 698 logical
        addTearDown(tester.view.reset);

        final key = GlobalKey();
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(dark ? Brightness.dark : Brightness.light),
          home: Builder(
            builder: (context) => Scaffold(
              body: RepaintBoundary(
                key: key,
                child: Container(
                  color: Theme.of(context).colorScheme.surface,
                  padding: const EdgeInsets.fromLTRB(14, 24, 14, 24),
                  child: MushafPage(pageNumber: entry.key, lines: entry.value),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/render/p${entry.key.toString().padLeft(3, '0')}'
                  '${dark ? '_dark' : ''}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
