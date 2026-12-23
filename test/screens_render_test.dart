import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/adhkar_progress.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/dhikr_bookmarks.dart';
import 'package:maanshe_quran/l10n.dart';
import 'package:maanshe_quran/main.dart';
import 'package:maanshe_quran/screens/hisn_screen.dart';
import 'package:maanshe_quran/wird.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Screenshots of the main screens (written to build/render/screen_*.png)
/// for visual review. Uses the real bundled database and fonts.
void main() {
  Future<void> loadFont(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    await (FontLoader(family)
          ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
        .load();
  }

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Its own database: the test files run at the same time.
    final dir = await Directory.systemTemp.createTemp('maanshe_screens_render');
    await databaseFactory.setDatabasesPath(dir.path);
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'C:\src\flutter';
    final mf = '$flutterRoot/bin/cache/artifacts/material_fonts';
    await loadFont(quranFont, 'assets/fonts/doori.9.ttf');
    await loadFont(arabicUiFont, 'assets/fonts/amiri-bold-arabic.ttf');
    await loadFont('MaterialIcons', '$mf/materialicons-regular.otf');
    // test-only stand-in for the phone's UI font (has Latin + Arabic)
    await loadFont('Roboto', r'C:\Windows\Fonts\arial.ttf');
    Directory('build/render').createSync(recursive: true);
  });

  testWidgets('screens', (tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    Future<void> settle() async {
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    final key = GlobalKey();
    Future<void> shot(String name) async {
      await tester.runAsync(() async {
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 1.5);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('build/render/screen_$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    final c = AppController();
    await tester.runAsync(c.load);
    await tester.runAsync(() => c.setLang(AppLang.en));
    if (c.dark.value) await tester.runAsync(c.toggleDark);
    await tester.runAsync(() => c.setMode(ReadingMode.mushaf));

    await tester.pumpWidget(
        RepaintBoundary(key: key, child: MaansheQuranApp(controller: c)));
    await settle();
    await shot('home_new');
    await tester.runAsync(() => c.setLang(AppLang.so));
    await settle();
    await shot('so_new');
    await tester.runAsync(() => c.setLang(AppLang.en));
    await settle();
    await tester.runAsync(() => c.wird.setGoal(WirdUnit.hizb, 1));
    await tester.runAsync(c.wird.complete);
    await settle();
    await shot('home_done');
    await tester.runAsync(c.wird.reset);
    await tester.runAsync(() => c.wird.setGoal(WirdUnit.hizb, 1));
    await settle();
    await shot('home');
    // the city for the prayer times
    await tester.scrollUntilVisible(find.text('Prayer times'), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Prayer times'));
    await tester.pump();
    await tester.tap(find.text('Prayer times'));
    await settle();
    await shot('prayer');
    await tester.enterText(find.byType(TextField), 'muqdisho');
    await settle();
    await shot('prayer_city');
    await tester.tap(find.text('Mogadishu').hitTestable().first);
    await settle();
    expect(find.byKey(const Key('next prayer')), findsOneWidget);
    await shot('home_prayer');
    expect(find.text('Change'), findsNothing);
    await tester.tap(find.text('Settings').last);
    await settle();
    await tester.ensureVisible(find.byKey(const Key('plan')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('plan')));
    await settle();
    await shot('goal');
    await tester.runAsync(() => c.setLang(AppLang.so));
    await settle();
    await shot('so_goal');
    await tester.runAsync(() => c.setLang(AppLang.en));
    await settle();
    await tester.tap(find.text('Save'));
    await settle();
    for (final tab in ['Adhkar', 'Settings', 'Study', 'Quran']) {
      await tester.tap(find.text(tab).last);
      await settle();
      await shot(tab.toLowerCase());
      await tester.runAsync(() => c.setLang(AppLang.so));
      await settle();
      await shot('so_${tab.toLowerCase()}');
      await tester.runAsync(() => c.setLang(AppLang.en));
      await settle();
    }
    await tester.tap(find.text('Adhkar').last);
    await settle();
    // earlier runs on the same day leave it counted
    await tester.runAsync(() => AdhkarProgress.instance.restart('morning'));
    await tester.tap(find.text('Morning'));
    await settle();
    await tester.tap(find.byKey(const Key('count 75')));
    await settle();
    await shot('daily');
    // only the main adhkar, all of them a tap away
    final daily = find.byType(ListView).first;
    await tester.dragUntilVisible(
        find.byKey(const Key('all adhkar')), daily, const Offset(0, -300));
    await settle();
    expect(find.text('Show all 23'), findsOneWidget);
    expect(find.byKey(const Key('count 80')), findsNothing);
    await tester.tap(find.byKey(const Key('all adhkar')));
    await settle();
    await tester.dragUntilVisible(
        find.byKey(const Key('all adhkar')), daily, const Offset(0, -300));
    await settle();
    expect(find.text('Only the main ones'), findsOneWidget);
    await tester.tap(find.byKey(const Key('all adhkar')));
    await settle();
    await tester.dragUntilVisible(
        find.text('Read them one by one'), daily, const Offset(0, 300));
    await settle();
    expect(find.text('1 of 12 done'), findsOneWidget);
    // one by one, at the first not yet said (3 times): counted, or "Done"
    await tester.tap(find.text('Read them one by one'));
    await settle();
    expect(find.text('2 / 12'), findsOneWidget);
    await tester.tap(find.byKey(const Key('count')));
    await settle();
    expect(find.text('2'), findsOneWidget); // two times left
    await tester.tap(find.byKey(const Key('done')));
    await settle();
    expect(find.text('3 / 12'), findsOneWidget);
    expect(find.byKey(const Key('done')), findsNothing); // said once
    await shot('morning');
    await tester.pageBack();
    await settle();
    expect(find.text('2 of 12 done'), findsOneWidget);
    await tester.tap(find.text('Others'));
    await settle();
    await tester.tap(find.text('Tasbih').hitTestable());
    await settle();
    await shot('tasbih');
    await tester.pageBack();
    await settle();
    // the other duas of Hisn al-Muslim are on Others, below the groups
    final others = find.descendant(
        of: find.byType(MoreDuas), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byType(TextField), 300,
        scrollable: others);
    await settle();
    await shot('hisn');
    await tester.enterText(find.byType(TextField), 'المطر');
    await settle();
    await tester.scrollUntilVisible(find.text('الدعاء إذا نزل المطر'), 200,
        scrollable: others);
    expect(find.text('الدعاء إذا نزل المطر'), findsOneWidget);
    await tester.tap(find.text('الدعاء إذا نزل المطر'));
    await settle();
    await shot('hisn_rain');
    // the user database of an earlier run may still have it
    if (!DhikrBookmarks.instance.has('hisn_64', 172)) {
      await tester.tap(find.byTooltip('Bookmark').hitTestable());
    }
    await settle();
    await tester.pageBack();
    await settle();
    await tester.tap(find.text('Bookmarks').last);
    await settle();
    await tester.tap(find.text('Duas'));
    await settle();
    expect(find.text('الدعاء إذا نزل المطر').hitTestable(), findsOneWidget);
    await shot('bookmarks');
    await tester.tap(find.text('الدعاء إذا نزل المطر').hitTestable());
    await settle();
    expect(find.byIcon(Icons.bookmark), findsWidgets);
    await tester.pageBack();
    await settle();
    await tester.tap(find.text('Adhkar').last);
    await settle();
    await tester.enterText(find.byType(TextField), '');
    await tester.scrollUntilVisible(find.text('Waking up'), -300,
        scrollable: others);
    await settle();
    await tester.tap(find.text('Waking up').hitTestable());
    await settle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('count')));
      await settle();
    }
    await shot('adhkar_done');
    await tester.tap(find.text('Finish'));
    await settle();
    await tester.tap(find.text('Quran').last);
    await settle();
    await shot('quran_tab');
    await tester.tap(find.byKey(const Key('dooriSurahs')));
    await settle();

    await tester.runAsync(() => c.setMode(ReadingMode.ayah));
    await settle();
    await tester.tap(find.text('Al-Fatihah'));
    await settle();
    await shot('ayah_fatiha');
    final size = c.ayahFontSize;
    await tester.runAsync(() => c.setAyahFontSize(64));
    await settle();
    await shot('ayah_largest');
    await tester.runAsync(() => c.setAyahFontSize(size));
    await settle();

    await tester.tap(find.byTooltip('Search'));
    await settle();
    await tester.enterText(find.byType(TextField), 'الرحمن الرحيم');
    await tester.pump(const Duration(milliseconds: 300));
    await settle();
    await shot('search');

    await tester.pageBack();
    await settle();
    await tester.pageBack();
    await settle();
    await tester.runAsync(() => c.setMode(ReadingMode.mushaf));
    await tester.tap(find.text('Al-Fatihah'));
    await settle();
    await shot('mushaf_p1');

    await tester.runAsync(c.toggleDark);
    await settle();
    await shot('mushaf_p1_dark');
    await tester.runAsync(c.toggleDark);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await settle();
  });
}
