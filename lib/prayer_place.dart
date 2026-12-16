import 'package:flutter/foundation.dart';

import 'cities.dart';
import 'db/app_database.dart';
import 'prayer_times.dart';

/// Where the prayer times are for and how they are worked out, kept in the
/// settings table. Nothing is sent anywhere.
class PrayerPlace extends ChangeNotifier {
  static final PrayerPlace instance = PrayerPlace();
  final _db = AppDatabase.instance;

  String? city; // null until chosen
  double lat = 0, lng = 0;
  PrayerMethod method = PrayerMethod.mwl;
  bool hanafi = false;
  bool loaded = false;

  Future<void> load() async {
    final s = await _db.allSettings();
    city = s['prayer_city'];
    lat = double.tryParse(s['prayer_lat'] ?? '') ?? 0;
    lng = double.tryParse(s['prayer_lng'] ?? '') ?? 0;
    method = PrayerMethod.parse(s['prayer_method']);
    hanafi = s['prayer_hanafi'] == '1';
    loaded = true;
    notifyListeners();
  }

  /// [at]: the exact place when the phone gave it, near the city [c].
  Future<void> choose(City c, {(double, double)? at}) {
    city = c.name;
    lat = at?.$1 ?? c.lat;
    lng = at?.$2 ?? c.lng;
    method = PrayerMethod.of(c.country);
    return _save();
  }

  Future<void> change({PrayerMethod? method, bool? hanafi}) {
    this.method = method ?? this.method;
    this.hanafi = hanafi ?? this.hanafi;
    return _save();
  }

  Future<void> _save() {
    notifyListeners();
    return _db.setSettings({
      if (city != null) ...{
        'prayer_city': city!,
        'prayer_lat': '$lat',
        'prayer_lng': '$lng',
      },
      'prayer_method': method.name,
      'prayer_hanafi': hanafi ? '1' : '0',
    });
  }

  Map<Prayer, DateTime>? times(DateTime day) =>
      prayerTimes(day, lat, lng, method: method, hanafi: hanafi);

  /// The next of the five prayers after [now].
  (Prayer, DateTime)? next(DateTime now) {
    for (var d = 0; d < 2; d++) {
      final t = times(DateTime(now.year, now.month, now.day + d));
      for (final p in Prayer.values) {
        if (p != Prayer.sunrise && t != null && t[p]!.isAfter(now)) {
          return (p, t[p]!);
        }
      }
    }
    return null;
  }
}
