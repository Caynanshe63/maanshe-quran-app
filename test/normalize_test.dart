import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/data/arabic.dart';

/// The app normalises the user's query in Dart, while the `search` column of
/// quran.db is normalised in Python (tool/build_quran_db.py). Both must agree,
/// or search silently misses ayat.
void main() {
  final cases = (jsonDecode(
          File('test/fixtures/normalize_cases.json').readAsStringSync())
      as List)
      .cast<Map<String, dynamic>>();

  test('Dart normalizeArabic matches the Python build script', () {
    expect(cases, isNotEmpty);
    for (final c in cases) {
      expect(normalizeArabic(c['in'] as String), c['out'],
          reason: 'input: ${c['in']}');
    }
  });

  test('everyday spelling matches Uthmani text', () {
    String n(String s) => normalizeArabic(s);
    // query (everyday spelling)  vs  As-Susi Uthmani text from quran.db
    expect(n('اَ۬لرَّحۡمَٰنِ اِ۬لرَّحِيم ٢').contains(n('الرحمن الرحيم')), isTrue);
    expect(n('اَ۬لَّذِينَ يُومِنُونَ بِالۡغَيۡبِ').contains(n('يؤمنون')), isTrue);
    expect(n('اُ۪هۡدِنَا  اَ۬لصِّرَٰطَ').contains(n('الصراط')), isTrue);
  });
}
