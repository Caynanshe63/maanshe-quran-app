import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/app_controller.dart';
import 'package:maanshe_quran/ramadan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Ramadan in the plan, Al-Mulk at night, and the speed of reading by itself.
void main() {
  test('Ramadan by the counted calendar', () {
    DateTime start(int year) {
      final d = DateTime(year - 1, 11, 1);
      final n = Ramadan.daysUntil(d);
      return DateTime(d.year, d.month, d.day + n);
    }

    // within a day of the sighting in those years
    expect(start(2025), DateTime(2025, 3, 1));
    expect(start(2026), DateTime(2026, 2, 18));
    expect(start(2027), DateTime(2027, 2, 8));

    final today = DateTime(2026, 12, 19);
    expect(Ramadan.daysUntil(today), 51);
    expect(Ramadan.near(today), isTrue);
    expect(Ramadan.near(DateTime(2026, 11, 1)), isFalse);
    expect(Ramadan.dayOf(today), 0);
    expect(Ramadan.daysLeft(today), 30);
    expect(Ramadan.dayOf(DateTime(2027, 2, 12)), 5);
    expect(Ramadan.daysLeft(DateTime(2027, 2, 12)), 26);
    expect(Ramadan.dayOf(DateTime(2027, 3, 10)), 0);
  });

  test('Al-Mulk once a night, and the speed is kept', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('maanshe_ramadan');
    await databaseFactory.setDatabasesPath(dir.path);
    var now = DateTime(2026, 12, 19, 15);
    final c = AppController(now: () => now);
    await c.load();
    expect(c.isNight, isFalse);
    now = DateTime(2026, 12, 19, 21);
    expect((c.isNight, c.mulkReadTonight), (true, false));
    await c.markMulk();
    expect(c.mulkReadTonight, isTrue);
    now = DateTime(2026, 12, 20, 1); // the same night
    expect(c.mulkReadTonight, isTrue);
    now = DateTime(2026, 12, 20, 20); // the next night
    expect(c.mulkReadTonight, isFalse);

    await c.setAutoSpeed(99);
    expect(c.autoSpeed, AppController.autoSpeeds - 1);
    await c.setAutoSpeed(4);
    final again = AppController(now: () => DateTime(2026, 12, 19, 23));
    await again.load();
    expect((again.autoSpeed, again.mulkReadTonight), (4, true));
  });
}
