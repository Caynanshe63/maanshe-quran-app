import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/cities.dart';
import 'package:maanshe_quran/prayer_times.dart';

void main() {
  test('the times agree with published ones (api.aladhan.com)', () {
    const methods = {
      1: PrayerMethod.karachi,
      2: PrayerMethod.northAmerica,
      3: PrayerMethod.mwl,
      4: PrayerMethod.makkah,
      5: PrayerMethod.egypt,
    };
    final all =
        jsonDecode(File('test/fixtures/prayer_times.json').readAsStringSync())
            as List;
    expect(all.length, 36);
    for (final f in all.cast<Map<String, dynamic>>()) {
      final t = prayerTimes(DateTime.parse(f['date'] as String),
          (f['lat'] as num).toDouble(), (f['lng'] as num).toDouble(),
          method: methods[f['method']]!, hanafi: f['hanafi'] as bool)!;
      for (final p in Prayer.values) {
        final [h, m] = (f['utc'][p.index] as String).split(':');
        final at = t[p]!.toUtc();
        var off = at.hour * 60 + at.minute - int.parse(h) * 60 - int.parse(m);
        if (off.abs() > 720) off -= off.sign * 1440;
        // Their Asr is some minutes off where the sun stays low: see below.
        expect(off.abs(), lessThanOrEqualTo(p == Prayer.asr ? 6 : 1),
            reason: '${f['place']} ${f['date']} ${p.name}: $at, not $h:$m');
      }
    }
  });

  test('Asr: when the shadow has grown by the length of the thing', () {
    // Found from the height of the sun with the formulas of Meeus, apart
    // from the code of the app.
    for (final (lat, lng, date, h, m) in [
      (59.3293, 18.0686, '2026-01-15', 12, 10),
      (59.3293, 18.0686, '2026-03-21', 14, 4),
      (59.3293, 18.0686, '2026-10-10', 13, 10),
      (51.5074, -.1278, '2026-01-15', 14, 1),
      (51.5074, -.1278, '2026-10-10', 14, 41),
      (-33.8688, 151.2093, '2026-03-21', 5, 29),
    ]) {
      final asr = prayerTimes(DateTime.parse(date), lat, lng)![Prayer.asr]!;
      expect((asr.toUtc().hour, asr.toUtc().minute), (h, m));
    }
  });

  test('the times follow each other, all year and far north', () {
    for (final lat in [-35.0, 2.0, 25.0, 51.5, 59.3, 64.0]) {
      for (var i = 0; i < 365; i++) {
        final t = prayerTimes(DateTime(2026, 1, 1 + i), lat, 18)!;
        final list = [for (final p in Prayer.values) t[p]!];
        for (var k = 1; k < list.length; k++) {
          expect(list[k].isAfter(list[k - 1]), isTrue, reason: '$lat $list');
        }
      }
    }
    expect(prayerTimes(DateTime(2026, 6, 21), 78, 15), isNull); // no night
  });

  test('Ramadan', () {
    // 18 February – 19 March 2026, 8 February – 8 or 9 March 2027
    for (final (day, yes) in [
      (DateTime(2026, 2, 15), false),
      (DateTime(2026, 2, 20), true),
      (DateTime(2026, 3, 17), true),
      (DateTime(2026, 3, 22), false),
      (DateTime(2027, 2, 5), false),
      (DateTime(2027, 2, 10), true),
      (DateTime(2027, 3, 7), true),
      (DateTime(2027, 3, 11), false),
    ]) {
      expect(isRamadan(day), yes, reason: '$day');
    }
  });

  test('cities are found by any of their names', () {
    final all =
        parseCities(File('assets/prayer/cities.txt').readAsStringSync());
    expect(all.length, greaterThan(5000));
    String first(String q) => findCities(all, q).first.name;
    expect(first('muqdisho'), 'Mogadishu');
    expect(first('hargeisa'), 'Hargeysa');
    expect(first('burco'), 'Burao');
    expect(first('malmo'), 'Malmö');
    expect(first('london'), 'London');
    expect(findCities(all, 'xxxxxx'), isEmpty);
    expect(nearestCity(all, 2.05, 45.32).name, 'Mogadishu');
  });
}
