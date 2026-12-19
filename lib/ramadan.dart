import 'prayer_times.dart' show isRamadan;

/// Ramadan by the counted Islamic calendar: it may be a day off from the
/// sighting of the moon, so the app speaks of "about".
abstract final class Ramadan {
  static DateTime _add(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  /// The day of Ramadan (1–30) on [day]; 0 outside it.
  static int dayOf(DateTime day) {
    if (!isRamadan(day)) return 0;
    var n = 1;
    while (isRamadan(_add(day, -n))) {
      n++;
    }
    return n;
  }

  /// Days until the next Ramadan begins; 0 during it.
  static int daysUntil(DateTime day) {
    var n = 0;
    while (!isRamadan(_add(day, n)) && n < 400) {
      n++;
    }
    return n;
  }

  /// Days of Ramadan still to read, today included; all 30 before it begins.
  static int daysLeft(DateTime day) {
    if (!isRamadan(day)) return 30;
    var n = 1;
    while (isRamadan(_add(day, n))) {
      n++;
    }
    return n;
  }

  /// Shown from 60 days before it, and during it.
  static bool near(DateTime day) => daysUntil(day) <= 60;
}
