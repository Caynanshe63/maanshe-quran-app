import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/screens/ahkam_screen.dart';
import 'package:maanshe_quran/widgets/tile.dart';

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
    testWidgets('one rule is open at a time, ${lang.name}', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final groups = (await tester.runAsync(loadRulings))!;
      for (final prayer in [false, true]) {
        await tester.pumpWidget(L10n(
            lang: lang,
            child: MaterialApp(
                home: Scaffold(
                    body: RulingList(key: ValueKey(prayer), prayer: prayer)))));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pumpAndSettle();
        expect(find.byType(Tile), findsWidgets);
        String? last;
        for (final g in groups.where((g) => g.prayer == prayer)) {
          for (final r in g.rules) {
            final name = find.text(lang == AppLang.so ? r.name.so : r.name.en);
            await Scrollable.ensureVisible(tester.element(name), alignment: .4);
            await tester.pumpAndSettle();
            final before = tester.getTopLeft(name).dy;
            await tester.tap(name);
            await tester.pumpAndSettle();
            expect(find.text(r.arabic), findsOneWidget, reason: r.id);
            if (last != null) expect(find.text(last), findsNothing);
            // the name stays on the screen, higher if the list was at its top
            expect(tester.getTopLeft(name).dy, inInclusiveRange(0, before + .1),
                reason: r.id);
            last = r.arabic;
          }
        }
        // a second tap closes it
        final end = groups.lastWhere((g) => g.prayer == prayer).rules.last;
        await tester
            .tap(find.text(lang == AppLang.so ? end.name.so : end.name.en));
        await tester.pumpAndSettle();
        expect(find.text(last!), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
