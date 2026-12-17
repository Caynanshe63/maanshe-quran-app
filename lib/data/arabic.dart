/// Arabic normalisation used for search only (never for display; see
/// [showWasl] for the one difference on the screen).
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

// An alif of wasl in the KFGQPC As-Susi text: the vowel comes first and the
// starting dot after it (a dot before the vowel is an eased hamza and stays).
final _waslDotted = RegExp('ا[َُِ][۪۬۟]');
// Inside a word it has no dot: after fatha a second fatha, after kasra a
// second kasra or nothing. (No look-behind: older iPhones lack it.)
final _waslInner = RegExp(
    'َاَ|ِا(?:ِ|(?=[ء-ي]))');

/// Quran text as shown on the screen: the alif of wasl is drawn as in the
/// printed As-Susi PDF (alif with a small sad) instead of with strokes and
/// dots, and the line over the words of prostration is left out (the sign of
/// prostration stays). Nothing else is touched, and quran.db keeps the original text.
/// Checked page by page against data_source/as-susi.pdf.
String showWasl(String quran) => quran
    .replaceAll('ۤ', '')
    .replaceAll(_waslDotted, 'ٱ')
    .replaceAllMapped(_waslInner, (m) => '${m[0]![0]}ٱ');

/// A Quran passage among the adhkar: the alif of wasl without its sign, as in
/// the rest of the adhkar. The pages of the Quran keep the sign.
String showInDhikr(String quran) => showWasl(quran).replaceAll('ٱ', 'ا');
