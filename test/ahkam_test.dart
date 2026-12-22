import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/screens/ahkam_screen.dart';
import 'package:maanshe_quran/widgets/topics.dart';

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
    expect(rules.length, 51);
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
      'jamaa': 7,
      'qudwa': 11,
      'imam_intention': 4,
      'jamaa_breaks': 2,
      'jumua': 6,
      'khutba_pillars': 5,
      'khutba_conditions': 10,
      'qasr': 7,
      'jam_first': 4,
      'jam_later': 2,
      'ramadan_start': 5,
      'fast_obligation': 5,
      'fast_validity': 4,
      'fast_pillars': 3,
      'fast_breaks': 10,
      'fast_not_break': 7,
      'fast_sunan': 3,
      'zakat_what': 5,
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
    testWidgets('every matter is written out on its page, ${lang.name}',
        (tester) async {
      tester.view.physicalSize = const Size(320, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String of(Words w) => lang == AppLang.so ? w.so : w.en;
      final groups = (await tester.runAsync(loadRulings))!;
      expect(groups.map((g) => g.part).toSet(), rulingParts.toSet());
      await tester.pumpWidget(L10n(
          lang: lang,
          child: MaterialApp(
              builder: (_, child) => L10n(lang: lang, child: child!),
              home: const Scaffold(body: RulingList()))));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      {
        for (final g in groups) {
          await tester.ensureVisible(find.text(of(g.name)));
          await tester.pumpAndSettle();
          await tester.tap(find.text(of(g.name)));
          await tester.pumpAndSettle();
          for (final r in g.rules) {
            expect(find.text(r.arabic), findsOneWidget, reason: r.id);
          }
          // a button leaves its rule alone; one rule alone has none
          final chip = find.widgetWithText(TopicChip, of(g.rules.last.name));
          if (g.rules.length == 1) {
            expect(find.byType(TopicChip), findsNothing);
          } else {
            await tester.ensureVisible(chip);
            await tester.tap(chip);
            await tester.pumpAndSettle();
            expect(find.text(g.rules.last.arabic), findsOneWidget);
            expect(find.text(g.rules.first.arabic), findsNothing);
          }
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}
