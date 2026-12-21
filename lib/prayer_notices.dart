import 'dart:convert';

import 'l10n.dart';
import 'platform/phone.dart';
import 'prayer_place.dart';
import 'prayer_times.dart';

/// Address of the small server that wakes the phone at prayer times
/// (server/worker.js). Without it the app does not offer the notices.
const noticeServer = String.fromEnvironment('NOTICE_SERVER');

bool get noticesOffered => canNotify && noticeServer != '';

/// English names of the prayers; keys of the translation.
String prayerName(Prayer p) => switch (p) {
      Prayer.fajr => 'Fajr',
      Prayer.sunrise => 'Sunrise',
      Prayer.dhuhr => 'Dhuhr',
      Prayer.asr => 'Asr',
      Prayer.maghrib => 'Maghrib',
      Prayer.isha => 'Isha',
    };

/// "5:07", on the clock of the phone.
String prayerClock(DateTime t) =>
    '${(t.hour + 11) % 12 + 1}:${'${t.minute}'.padLeft(2, '0')}';

/// "11:57 – 12:11": the adhan and the iqama; the adhan alone without one.
String prayerSpan(PrayerPlace place, Prayer p, DateTime adhan) => [
      prayerClock(adhan),
      if (place.iqama(p, adhan) case final at?) prayerClock(at),
    ].join(' – ');

/// The notices of the coming two months: as long as the app is opened once in
/// that time, they go on.
const _days = 60;

/// The minute of each prayer after [now] and the words to show, as JSON.
String noticeList(PrayerPlace place, AppLang lang, DateTime now) {
  final out = <Map<String, Object>>[];
  for (var d = 0; d < _days; d++) {
    final times = place.times(DateTime(now.year, now.month, now.day + d));
    if (times == null) continue;
    for (final MapEntry(key: p, value: at) in times.entries) {
      if (p == Prayer.sunrise || !at.isAfter(now)) continue;
      out.add({
        'at': at.millisecondsSinceEpoch ~/ 60000,
        'title': lang.t('Time of {0}', [lang.t(prayerName(p))]),
        'body': '${prayerSpan(place, p, at)} · ${place.city}',
      });
    }
  }
  return jsonEncode(out);
}

/// Another mark means that the list has to be made again.
String _mark(PrayerPlace p, AppLang lang, DateTime now) => [
      '${now.year}-${now.month}-${now.day}',
      now.timeZoneOffset.inMinutes,
      p.lat,
      p.lng,
      p.method.name,
      p.hanafi,
      p.wait.values.join(','),
      p.shift.values.join(','),
      lang.name,
    ].join('|');

Future<String> turnNoticesOn(AppLang lang) {
  final place = PrayerPlace.instance, now = DateTime.now();
  return noticesOn(
      noticeServer, noticeList(place, lang, now), _mark(place, lang, now));
}

Future<void> turnNoticesOff() => noticesOff(noticeServer);

/// Called when the app is opened and when the place or the language changes.
Future<void> renewNoticeList(AppLang lang) async {
  final place = PrayerPlace.instance, now = DateTime.now();
  if (!noticesOffered) return;
  if (!place.loaded) await place.load();
  if (place.city == null || await noticeState() != 'on') return;
  await renewNotices(
      noticeServer, noticeList(place, lang, now), _mark(place, lang, now));
}
