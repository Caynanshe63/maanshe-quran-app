import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/screens/ahkam_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final (family, path) in [
      (arabicUiFont, 'assets/fonts/amiri-bold-arabic.ttf'),
      ('Roboto', r'C:\Windows\Fonts\arial.ttf'),
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
          .load();
    }
  });

  test('as many points as the books count', () async {
    final rules = {
      for (final g in await loadRulings())
        for (final r in g.rules) r.id: r
    };
    expect(rules.length, 24);
    const counts = {
      'istinja_stones': 8,
      'wudu_fard': 6,
      'wudu_sunan': 10,
      'wudu_conditions': 10,
      'wudu_breaks': 4,
      'ghusl_causes': 6,
      'ghusl_fard': 2,
      'ghusl_sunan': 5,
      'tayammum': 3,
      'tayammum_fard': 5,
      'tayammum_breaks': 3,
      'conditions': 8,
      'pillars': 17,
      'breaks': 14,
      'abad': 7,
      'sahw': 4,
      'times': 5,
    };
    counts.forEach((id, n) => expect(rules[id]!.points.length, n, reason: id));
    for (final r in rules.values) {
      expect(r.arabic, matches(RegExp('[\u0621-\u064A]')));
      for (final w in [r.name, ...r.points]) {
        expect(w.so.trim(), isNotEmpty);
        expect(w.en.trim(), isNotEmpty);
        expect(w.so.startsWith('# '), w.en.startsWith('# '));
      }
    }
  });

  for (final lang in AppLang.values) {
    testWidgets('every rule opens on a small phone, ${lang.name}',
        (tester) async {
      tester.view.physicalSize = const Size(320, 12000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final groups = (await tester.runAsync(loadRulings))!;
      await tester.pumpWidget(L10n(
          lang: lang, child: const MaterialApp(home: AhkamScreen())));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      for (final prayer in [false, true]) {
        if (prayer) {
          await tester.tap(find
              .text(lang == AppLang.so ? 'Salaad' : 'Prayer')
              .first);
          await tester.pumpAndSettle();
        }
        for (final g in groups.where((g) => g.prayer == prayer)) {
          for (final r in g.rules) {
            expect(find.text(r.arabic), findsNothing);
            await tester
                .tap(find.text(lang == AppLang.so ? r.name.so : r.name.en));
            await tester.pumpAndSettle();
            expect(find.text(r.arabic), findsOneWidget, reason: r.id);
          }
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}
