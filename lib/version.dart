import 'l10n.dart';

/// The version, as in pubspec.yaml.
const appVersion = '2.11.0';

/// The day it was built, "2026-12-21"; given by .github/workflows/pages.yml,
/// so that a user can see whether an update has come.
const _built = String.fromEnvironment('BUILD_DATE');

/// "Nooca 2.2.0 · 21 Diseembar 2026".
String versionText(AppLang lang, {String built = _built}) {
  final day = DateTime.tryParse(built);
  return [
    lang.t('Version {0}', [appVersion]),
    if (day != null) '${day.day} ${lang.month(day)}',
  ].join(' · ');
}
