/// Arabic normalisation used for search only (the displayed Quran text is
/// never changed).
///
/// MUST stay identical to `normalize()` in tool/build_quran_db.py, which
/// builds the `search` column of assets/quran/quran.db.
final _marks = RegExp(
    '[ؐ-ًؚ-ٰٟۖ-ۭـ࣓-ࣿ]');
final _digits = RegExp('[٠-٩۰-۹0-9]');
final _alefs = RegExp('[آأإٱٲٳ]');
final _spaces = RegExp(r'\s+');

String normalizeArabic(String s) {
  s = s.replaceAll(' ', ' ');
  s = s.replaceAll(_digits, '');
  s = s.replaceAll(_marks, '');
  s = s.replaceAll(_alefs, 'ا');
  s = s.replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
  s = s.replaceAll('ى', 'ي').replaceAll('ة', 'ه');
  // Alif and hamza are dropped entirely: Uthmani spelling (dagger alif,
  // As-Susi's dropped hamza) differs from everyday spelling there.
  s = s.replaceAll('ا', '').replaceAll('ء', '');
  return s.replaceAll(_spaces, ' ').trim();
}

/// Eastern Arabic digits for ayah / page numbers.
String arabicDigits(int n) => n
    .toString()
    .split('')
    .map((d) => String.fromCharCode(0x0660 + int.parse(d)))
    .join();
