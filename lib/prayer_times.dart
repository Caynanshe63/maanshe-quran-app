import 'dart:math';

/// Ways of calculation: how far the sun is below the horizon at Fajr and
/// Isha, as set by each organisation.
enum PrayerMethod {
  mwl('Muslim World League', 18, 17),
  egypt('Egypt', 19.5, 17.5),
  makkah('Umm al-Qura, Makkah', 18.5, null), // Isha: minutes after Maghrib
  northAmerica('North America (ISNA)', 15, 15),
  karachi('Karachi', 18, 18);

  const PrayerMethod(this.label, this.fajr, this.isha);
  final String label;
  final double fajr;
  final double? isha;

  static PrayerMethod parse(String? name) =>
      values.where((m) => m.name == name).firstOrNull ?? mwl;

  /// The usual one in a country, as a start.
  static PrayerMethod of(String country) => switch (country) {
        'Saudi Arabia' => makkah,
        'Egypt' => egypt,
        'United States' || 'Canada' => northAmerica,
        'Pakistan' || 'India' || 'Bangladesh' || 'Afghanistan' => karachi,
        _ => mwl,
      };
}

enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

/// Prayer times of a calendar day at a place, worked out from the position of
/// the sun, so no internet is needed. Null where the sun does not rise or set
/// on that day. test/prayer_times_test.dart compares them with published ones.
Map<Prayer, DateTime>? prayerTimes(DateTime day, double lat, double lng,
    {PrayerMethod method = PrayerMethod.mwl, bool hanafi = false}) {
  final date = DateTime.utc(day.year, day.month, day.day);
  // Days since noon of 1 January 2000, at the middle of the night there.
  final d0 =
      date.difference(DateTime.utc(2000, 1, 1, 12)).inHours / 24 - lng / 360;

  /// Declination of the sun in degrees and noon in hours of local sun time.
  (double, double) sun(double hour) {
    final d = d0 + hour / 24;
    final g = 357.529 + .98560028 * d;
    final q = 280.459 + .98564736 * d;
    final l = q + 1.915 * _sin(g) + .020 * _sin(2 * g);
    final e = 23.439 - .00000036 * d;
    final ascension = atan2(_cos(e) * _sin(l), _cos(l)) * _deg / 15;
    // "equation of time", between -12 and 12 hours
    final eq = (q / 15 - ascension + 12) % 24 - 12;
    return (asin(_sin(e) * _sin(l)) * _deg, 12 - eq);
  }

  /// When the sun is [below] degrees under the horizon, before or after noon.
  double at(double below, double guess, {required bool morning}) {
    final (decl, noon) = sun(guess);
    final c =
        (-_sin(below) - _sin(decl) * _sin(lat)) / (_cos(decl) * _cos(lat));
    if (c.abs() > 1) return double.nan;
    final hours = acos(c) * _deg / 15;
    return morning ? noon - hours : noon + hours;
  }

  final rise = at(.833, 6, morning: true);
  final set = at(.833, 18, morning: false);
  if (rise.isNaN || set.isNaN) return null;

  // Asr: the shadow is as long as the thing itself (Hanafi: twice) and its
  // shadow at noon.
  final (decl, _) = sun(13);
  final asr = at(
      -atan(1 / ((hanafi ? 2 : 1) + tan((lat - decl).abs() / _deg))) * _deg, 13,
      morning: false);

  // Far north the sky may not get dark: then Fajr and Isha lie at a part of
  // the night (angle / 60).
  final night = 24 - set + rise;
  double within(double time, double angle, {required bool morning}) {
    final most = angle / 60 * night;
    if (morning) {
      return time.isNaN || rise - time > most ? rise - most : time;
    }
    return time.isNaN || time - set > most ? set + most : time;
  }

  final isha = method.isha;
  final hours = {
    Prayer.fajr:
        within(at(method.fajr, 5, morning: true), method.fajr, morning: true),
    Prayer.sunrise: rise,
    Prayer.dhuhr: sun(12).$2,
    Prayer.asr: asr,
    Prayer.maghrib: set,
    Prayer.isha: isha == null
        ? set + (isRamadan(day) ? 2 : 1.5)
        : within(at(isha, 18, morning: false), isha, morning: false),
  };
  return {
    for (final MapEntry(:key, :value) in hours.entries)
      key: date
          .add(Duration(minutes: ((value - lng / 15) * 60).round()))
          .toLocal(),
  };
}

/// By the counted Islamic calendar; it may be a day off from the sighting.
bool isRamadan(DateTime day) {
  final days = DateTime.utc(day.year, day.month, day.day)
      .difference(DateTime.utc(622, 7, 19)) // 1 Muharram of year 1
      .inDays;
  final year = (30 * days + 10646) ~/ 10631;
  final start = 354 * (year - 1) + (3 + 11 * year) ~/ 30;
  final left = days - start;
  return left >= 236 && left < 266; // after 8 months of 30 and 29 days
}

const _deg = 180 / pi;
double _sin(double d) => sin(d / _deg);
double _cos(double d) => cos(d / _deg);
