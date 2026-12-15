import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/l10n.dart';

void main() {
  final slots = RegExp(r'\{\d\}');

  test('every interface text has a Somali translation', () {
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final code = f.readAsStringSync();
      // the literals inside t( … ), up to the arguments
      for (final call in RegExp(r'\bt\(([^\[;]*)').allMatches(code)) {
        for (final s in RegExp(r"'([^'\n]*)'").allMatches(call[1]!)) {
          used.add(s[1]!.replaceAll(r'\n', '\n'));
        }
        if (call[1]!.contains("')")) continue;
      }
    }
    final known = used.where(somali.containsKey);
    expect(known.length, greaterThan(60));
    final missing = used.where((s) =>
        !somali.containsKey(s) && RegExp('^[A-Z{].*[a-z]').hasMatch(s));
    expect(missing, isEmpty);
  });

  test('translations keep their placeholders', () {
    somali.forEach((en, so) {
      Set<String> of(String s) => {for (final m in slots.allMatches(s)) m[0]!};
      expect(of(so), of(en), reason: en);
    });
  });

  test('every adhkar group has a Somali name', () {
    final groups = jsonDecode(
        File('assets/adhkar/adhkar.json').readAsStringSync()) as List;
    for (final g in groups) {
      expect(somaliAdhkar, contains(g['id']));
    }
  });
}
