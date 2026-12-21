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

  /// Minutes from the adhan to the iqama. Each mosque sets its own; these are
  /// only a start.
  static const usualWait = {
    Prayer.fajr: 20,
    Prayer.dhuhr: 14,
    Prayer.asr: 15,
    Prayer.maghrib: 5,
    Prayer.isha: 15,
  };
  static const maxWait = 60;

  /// Minutes the adhan of the user's mosque is after (or before) the time
  /// worked out.
  static const maxShift = 30;
  Map<Prayer, int> shift = const {};
  Map<Prayer, int> wait = usualWait;
  bool loaded = false;

  Future<void> load() async {
    final s = await _db.allSettings();
    city = s['prayer_city'];
    lat = double.tryParse(s['prayer_lat'] ?? '') ?? 0;
    lng = double.tryParse(s['prayer_lng'] ?? '') ?? 0;
    method = PrayerMethod.parse(s['prayer_method']);
    hanafi = s['prayer_hanafi'] == '1';
    List<int?> numbers(String key) =>
        (s[key] ?? '').split(',').map(int.tryParse).toList();
    final off = numbers('prayer_shift');
    shift = {
      for (final (i, p) in usualWait.keys.indexed)
        p: (i < off.length ? off[i] : null)?.clamp(-maxShift, maxShift) ?? 0,
    };
    final w = numbers('prayer_iqama');
    wait = {
      for (final (i, p) in usualWait.keys.indexed)
        p: (i < w.length ? w[i] : null)?.clamp(0, maxWait) ?? usualWait[p]!,
    };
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

  Future<void> setShift(Prayer p, int minutes) {
    shift = {...shift, p: minutes.clamp(-maxShift, maxShift)};
    notifyListeners();
    return _db.setSettings({
      'prayer_shift': [for (final p in usualWait.keys) shift[p] ?? 0].join(','),
    });
  }

  /// 0 minutes: no iqama is shown for [p].
  Future<void> setWait(Prayer p, int minutes) {
    wait = {...wait, p: minutes.clamp(0, maxWait)};
    notifyListeners();
    return _db.setSettings({
      'prayer_iqama': [for (final p in usualWait.keys) wait[p]].join(','),
    });
  }

  /// The iqama of [p], whose adhan is at [adhan]; null where none is shown.
  DateTime? iqama(Prayer p, DateTime adhan) => (wait[p] ?? 0) == 0
      ? null
      : adhan.add(Duration(minutes: wait[p]!));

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
      prayerTimes(day, lat, lng, method: method, hanafi: hanafi)?.map(
          (p, at) => MapEntry(p, at.add(Duration(minutes: shift[p] ?? 0))));

  /// The next of the five prayers after [now], or the one whose adhan was
  /// and whose iqama is still to come.
  (Prayer, DateTime)? next(DateTime now) {
    for (var d = 0; d < 2; d++) {
      final t = times(DateTime(now.year, now.month, now.day + d));
      for (final p in Prayer.values) {
        if (p == Prayer.sunrise || t == null) continue;
        if ((iqama(p, t[p]!) ?? t[p]!).isAfter(now)) return (p, t[p]!);
      }
    }
    return null;
  }
}
