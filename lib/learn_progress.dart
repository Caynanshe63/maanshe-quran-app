import 'package:flutter/foundation.dart';

import 'db/app_database.dart';

/// Which lessons of "Learn to read Arabic" are done, kept in the settings
/// table (so it is in the copy of the data too).
class LearnProgress extends ChangeNotifier {
  static final LearnProgress instance = LearnProgress();
  static const _key = 'learn_done';

  Set<int> done = const {};

  Future<void> load() async {
    final s = (await AppDatabase.instance.allSettings())[_key] ?? '';
    done = s.split(',').map(int.tryParse).nonNulls.toSet();
    notifyListeners();
  }

  Future<void> finish(int lesson) async {
    if (done.contains(lesson)) return;
    done = {...done, lesson};
    notifyListeners();
    await AppDatabase.instance.setSettings({_key: done.join(',')});
  }

  /// The first of [count] lessons that is not done; null when all are.
  int? at(int count) {
    for (var i = 0; i < count; i++) {
      if (!done.contains(i)) return i;
    }
    return null;
  }
}
