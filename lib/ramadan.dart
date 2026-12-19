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

/// A day of the Islamic calendar, counted (not sighted): it may be a day off.
typedef HijriDate = ({int year, int month, int day});

HijriDate hijri(DateTime d) {
  final days = DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(622, 7, 19)) // 1 Muharram of year 1
      .inDays;
  final year = (30 * days + 10646) ~/ 10631;
  var left = days - (354 * (year - 1) + (3 + 11 * year) ~/ 30);
  // Months of 30 and 29 days in turn; the last one has the rest.
  for (var m = 1; m < 12; m++) {
    final length = m.isOdd ? 30 : 29;
    if (left < length) return (year: year, month: m, day: left + 1);
    left -= length;
  }
  return (year: year, month: 12, day: left + 1);
}
