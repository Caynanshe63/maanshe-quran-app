import 'dart:convert';

import 'adhkar_progress.dart';
import 'app_controller.dart';
import 'db/app_database.dart';
import 'dhikr_bookmarks.dart';
import 'hifz.dart';
import 'learn_progress.dart';
import 'notes.dart';
import 'prayer_place.dart';
import 'salah.dart';

/// Everything the user has saved, as one line of text to carry to another
/// copy of the app. The iPhone keeps the icon of the day an app was added to
/// the home screen, and gives each added app its own storage: this is the way
/// to a new icon without losing the plan and the bookmarks.
abstract final class Backup {
  static const _mark = 'MAANSHE1:';

  static Future<String> write() async =>
      _mark +
      base64Url
          .encode(utf8.encode(jsonEncode(await AppDatabase.instance.export())));

  /// Puts the data of [text] in place of what is here. False, and nothing
  /// changed, when it is not a whole copy.
  static Future<bool> read(String text, AppController c) async {
    // A message app may have added spaces or line breaks.
    final clean = text.replaceAll(RegExp(r'\s'), '');
    final at = clean.indexOf(_mark);
    if (at < 0) return false;
    try {
      final data = jsonDecode(
          utf8.decode(base64Url.decode(clean.substring(at + _mark.length))));
      await AppDatabase.instance.import(data as Map<String, dynamic>);
    } catch (_) {
      return false;
    }
    await c.reload();
    await AdhkarProgress.instance.reload();
    await DhikrBookmarks.instance.reload();
    await Notes.instance.load();
    await Hifz.instance.load();
    await Salah.instance.load();
    await PrayerPlace.instance.load();
    await LearnProgress.instance.load();
    return true;
  }
}
