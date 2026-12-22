import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/main.dart';

/// Every style the theme gives has the Arabic font to fall back on: without
/// it an Arabic word, such as the surah's name in the title of the reader,
/// is looked for on the internet, and offline shows empty boxes.
void main() {
  for (final b in Brightness.values) {
    test('the theme\'s styles fall back on the Arabic font, ${b.name}', () {
      final t = buildTheme(b);
      for (final (name, style) in [
        ('app bar title', t.appBarTheme.titleTextStyle),
        ('list title', t.listTileTheme.titleTextStyle),
        ('list subtitle', t.listTileTheme.subtitleTextStyle),
      ]) {
        expect(style?.fontFamilyFallback, contains(arabicUiFont),
            reason: name);
      }
    });
  }
}
