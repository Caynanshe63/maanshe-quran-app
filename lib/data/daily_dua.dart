import 'dart:convert';

import 'package:flutter/services.dart';

/// A dua from the Quran (As-Susi text, [sura] and [aya] set) or from Hisn
/// al-Muslim. Built by tool/build_adhkar.py.
class DailyDua {
  DailyDua.fromJson(Map<String, dynamic> j)
      : text = (j['q'] ?? j['t']) as String,
        sura = j['sura'] as int?,
        aya = j['aya'] as int?;
  final String text;
  final int? sura, aya;
}

Future<List<DailyDua>> loadDailyDuas() async => [
      for (final d in jsonDecode(
          await rootBundle.loadString('assets/adhkar/daily.json')) as List)
        DailyDua.fromJson(d as Map<String, dynamic>),
    ];

/// The dua of a calendar day: the next one in the list every day.
DailyDua duaFor(DateTime day, List<DailyDua> all) =>
    all[DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay %
        all.length];
