import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data/quran_repository.dart';
import 'db/app_database.dart';
import 'l10n.dart';
import 'models/surah.dart';
import 'platform/startup_language.dart';
import 'riwaya.dart';
import 'widgets/quran_ink.dart';
import 'wird.dart';

enum ReadingMode { mushaf, ayah }

/// Reading position shared by both modes, so switching modes never loses it.
class ReadingPosition {
  final int sura;
  final int aya;
  final int page;
  const ReadingPosition(this.sura, this.aya, this.page);
}

/// The colours of the app. The dark ones are the usual, until the user
/// chooses others.
enum Look {
  light('0'),
  dark('1'),
  phone('phone');

  const Look(this.saved);
  final String saved;

  static Look parse(String? s) =>
      values.where((l) => l.saved == s).firstOrNull ?? dark;
}

/// App-wide state, loaded from SQLite at start-up and written back on change.
class AppController extends ChangeNotifier {
  AppController({DateTime Function()? now}) : wird = WirdController(now: now);

  /// Daily reading goal and streak.
  final WirdController wird;

  final _db = AppDatabase.instance;
  final _quran = QuranRepository.instance;

  /// Only the theme rebuilds MaterialApp.
  final ValueNotifier<bool> dark = ValueNotifier(true);

  /// Interface language; Somali until the user chooses.
  final ValueNotifier<AppLang> lang = ValueNotifier(AppLang.so);

  /// Thickness of the Quran letters.
  final ValueNotifier<InkWeight> ink = ValueNotifier(InkWeight.bold);

  List<Surah> surahs = const [];
  String basmala = '';
  ReadingMode mode = ReadingMode.mushaf;
  ReadingPosition position = const ReadingPosition(1, 1, 1);
  double ayahFontSize = 26;
  static const maxAyahFontSize = 64.0;

  /// Text size of the mushaf pages: 1 is the printed page (15 lines on the
  /// screen), more wraps the same page into larger, scrolling text.
  double pageZoom = 1;
  static const maxPageZoom = 2.2;

  Timer? _saveTimer;

  /// Speed of the Quran moving by itself, 0 (slowest) to [autoSpeeds]-1.
  int autoSpeed = 2;
  static const autoSpeeds = 7;

  /// Nothing was ever saved: the app is opened for the first time.
  bool isNew = false;

  /// The Somali meaning under each ayah (QuranEnc).
  bool showMeaning = true;

  Future<void> toggleMeaning() async {
    showMeaning = !showMeaning;
    notifyListeners();
    await _db.setSettings({'show_meaning': showMeaning ? '1' : '0'});
  }

  /// The words where Ad-Duri and Hafs differ, in another colour.
  bool showDiffs = true;

  Future<void> toggleDiffs() async {
    showDiffs = !showDiffs;
    notifyListeners();
    await _db.setSettings({'show_diffs': showDiffs ? '1' : '0'});
  }

  /// Reading in the dark: a page nearly black, and soft letters.
  bool nightReading = false;

  Future<void> toggleNightReading() async {
    nightReading = !nightReading;
    notifyListeners();
    await _db.setSettings({'night_reading': nightReading ? '1' : '0'});
  }

  /// The night on which Al-Mulk was opened from Home.
  String _mulkNight = '';

  /// Late evening and night, until the end of the night: time for Al-Mulk.
  bool get isNight {
    final h = wird.now.hour;
    return h >= 19 || h < 4;
  }

  /// The day the night belongs to: after midnight it is still yesterday's.
  String get _night {
    final t = wird.now;
    final d = DateTime(t.year, t.month, t.day - (t.hour < 4 ? 1 : 0));
    return '${d.year}-${d.month}-${d.day}';
  }

  bool get mulkReadTonight => _mulkNight == _night;

  Future<void> markMulk() async {
    _mulkNight = _night;
    notifyListeners();
    await _db.setSettings({'mulk_night': _mulkNight});
  }

  /// The day the data was last copied.
  DateTime? backupDay;

  /// Time to copy the data again: something is saved, and the last copy is
  /// a month old or there was none.
  bool backupDue({bool memorising = false}) {
    if (wird.daysTotal < 3 && !memorising) return false;
    final last = backupDay;
    return last == null || wird.dayAgo(0).difference(last).inDays >= 30;
  }

  Future<void> markBackup() async {
    backupDay = wird.dayAgo(0);
    notifyListeners();
    final d = backupDay!;
    await _db.setSettings({
      'backup_day':
          '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}'
    });
  }

  Future<void> setAutoSpeed(int speed) async {
    autoSpeed = speed.clamp(0, autoSpeeds - 1);
    notifyListeners();
    await _db.setSettings({'auto_speed': '$autoSpeed'});
  }

  Future<void> load() async {
    surahs = await _quran.surahs();
    basmala = await _quran.meta('basmala');
    final s = await _db.allSettings();
    isNew = s.isEmpty;
    look = Look.parse(s['dark']);
    _applyLook();
    lang.value = AppLang.parse(s['lang']);
    ink.value = InkWeight.parse(s['ink']);
    mode = s['reading_mode'] == 'ayah' ? ReadingMode.ayah : ReadingMode.mushaf;
    ayahFontSize = double.tryParse(s['ayah_font_size'] ?? '') ?? 26;
    pageZoom = (double.tryParse(s['page_zoom'] ?? '') ?? 1)
        .clamp(1, maxPageZoom)
        .toDouble();
    autoSpeed =
        (int.tryParse(s['auto_speed'] ?? '') ?? 2).clamp(0, autoSpeeds - 1);
    _mulkNight = s['mulk_night'] ?? '';
    showMeaning = s['show_meaning'] != '0';
    showDiffs = s['show_diffs'] != '0';
    nightReading = s['night_reading'] == '1';
    backupDay = DateTime.tryParse(s['backup_day'] ?? '');
    final sura = int.tryParse(s['last_sura'] ?? '') ?? 1;
    final aya = int.tryParse(s['last_aya'] ?? '') ?? 1;
    final page = int.tryParse(s['last_page'] ?? '') ?? 1;
    position = ReadingPosition(
        sura.clamp(1, 114), aya < 1 ? 1 : aya, page.clamp(1, totalPages));
    hafsPosition = ReadingPosition(
        (int.tryParse(s['hafs_sura'] ?? '') ?? 1).clamp(1, 114),
        (int.tryParse(s['hafs_aya'] ?? '') ?? 1).clamp(1, 286),
        (int.tryParse(s['hafs_page'] ?? '') ?? 1).clamp(1, totalPages));
    await wird.load(surahs, s);
    notifyListeners();
  }

  /// After other data was put in the database.
  Future<void> reload() async {
    _saveTimer?.cancel();
    _hafsTimer?.cancel();
    wird.forget();
    await load();
    saveStartupLanguage(lang.value.name);
  }

  Surah surah(int number) => surahs[number - 1];

  // ---- Hafs: its own surahs (other ayah counts) and its own last place ----

  List<Surah> hafsSurahs = const [];
  String hafsBasmala = '';
  ReadingPosition hafsPosition = const ReadingPosition(1, 1, 1);

  /// Opens the Hafs data once.
  Future<void> loadHafs() async {
    if (hafsSurahs.isNotEmpty) return;
    final q = Riwaya.hafs.quran;
    hafsSurahs = await q.surahs();
    hafsBasmala = await q.meta('basmala');
  }

  List<Surah> surahsOf(Riwaya r) => r == Riwaya.hafs ? hafsSurahs : surahs;
  Surah surahOf(Riwaya r, int number) => surahsOf(r)[number - 1];
  String basmalaOf(Riwaya r) => r == Riwaya.hafs ? hafsBasmala : basmala;
  ReadingPosition positionOf(Riwaya r) =>
      r == Riwaya.hafs ? hafsPosition : position;

  /// The place read now, in the riwaya [r]. Only Ad-Duri's is the "last
  /// read" of Home and the plan.
  void setPositionOf(Riwaya r, int sura, int aya, int page) {
    if (r == Riwaya.doori) return setPosition(sura, aya, page);
    if (hafsPosition.sura == sura &&
        hafsPosition.aya == aya &&
        hafsPosition.page == page) {
      return;
    }
    hafsPosition = ReadingPosition(sura, aya, page);
    notifyListeners();
    _hafsTimer?.cancel();
    _hafsTimer = Timer(const Duration(milliseconds: 600), () {
      _db.setSettings(
          {'hafs_sura': '$sura', 'hafs_aya': '$aya', 'hafs_page': '$page'});
    });
  }

  Timer? _hafsTimer;

  Surah surahForPage(int page) =>
      surahs.lastWhere((s) => s.page <= page, orElse: () => surahs.first);

  void setPosition(int sura, int aya, int page) {
    if (position.sura == sura && position.aya == aya && position.page == page) {
      return;
    }
    position = ReadingPosition(sura, aya, page);
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), () {
      _db.setSettings({
        'last_sura': '$sura',
        'last_aya': '$aya',
        'last_page': '$page',
      });
    });
  }

  Future<void> setMode(ReadingMode m) async {
    mode = m;
    notifyListeners();
    await _db.setSettings({'reading_mode': m.name});
  }

  Future<void> setLang(AppLang l) async {
    lang.value = l;
    saveStartupLanguage(l.name);
    await _db.setSettings({'lang': l.name});
  }

  Future<void> setInk(InkWeight w) async {
    ink.value = w;
    await _db.setSettings({'ink': w.name});
  }

  Future<void> toggleDark() async {
    await setLook(dark.value ? Look.light : Look.dark);
  }

  /// Light, dark, or as the phone has it at the time.
  Look look = Look.dark;

  Future<void> setLook(Look l) async {
    look = l;
    _applyLook();
    notifyListeners();
    await _db.setSettings({'dark': l.saved});
  }

  void _applyLook() {
    dark.value = switch (look) {
      Look.light => false,
      Look.dark => true,
      Look.phone =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    saveStartupDark(dark.value);
  }

  /// The phone went from light to dark or back.
  void phoneLookChanged() {
    if (look == Look.phone) _applyLook();
  }

  Future<void> setAyahFontSize(double size) async {
    ayahFontSize = size.clamp(18, maxAyahFontSize);
    notifyListeners();
    await _db.setSettings({'ayah_font_size': '$ayahFontSize'});
  }

  Future<void> setPageZoom(double zoom) async {
    // steps of 0.1, without rounding noise
    pageZoom = (zoom * 10).round().clamp(10, (maxPageZoom * 10).round()) / 10;
    notifyListeners();
    await _db.setSettings({'page_zoom': '$pageZoom'});
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _hafsTimer?.cancel();
    dark.dispose();
    lang.dispose();
    ink.dispose();
    wird.dispose();
    super.dispose();
  }
}
