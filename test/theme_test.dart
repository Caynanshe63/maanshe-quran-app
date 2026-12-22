import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maanshe_quran/main.dart';

/// Every style the theme gives has the Arabic font to fall back on: without
/// it an Arabic word, such as the surah's name in the title of the reader,
/// is looked for on the internet, and offline shows empty boxes.
void main() {
  test('night reading: a darker page and softer letters than night', () {
    final night = buildTheme(Brightness.dark).colorScheme;
    final reading = nightReadingTheme().colorScheme;
    expect(reading.surface.computeLuminance(),
        lessThan(night.surface.computeLuminance()));
    expect(reading.onSurface.computeLuminance(),
        lessThan(night.onSurface.computeLuminance()));
    // still easy to read: more than 7 to 1
    final l1 = reading.onSurface.computeLuminance() + .05;
    final l2 = reading.surface.computeLuminance() + .05;
    expect(l1 / l2, greaterThan(7));
    expect(nightReadingTheme().appBarTheme.titleTextStyle?.fontFamilyFallback,
        contains(arabicUiFont));
  });

  for (final b in Brightness.values) {
    test('the theme\'s styles fall back on the Arabic font, ${b.name}', () {
      final t = buildTheme(b);
      for (final (name, style) in [
        ('app bar title', t.appBarTheme.titleTextStyle),
        ('list title', t.listTileTheme.titleTextStyle),
        ('list subtitle', t.listTileTheme.subtitleTextStyle),
      ]) {
        expect(style?.fontFamilyFallback, contains(arabicUiFont), reason: name);
      }
    });
  }
}
