import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../l10n.dart';
import '../screens/reader_common.dart';
import 'celebration.dart';

bool _saving = false;

/// Marks today's wird as read, celebrates it and asks what comes next.
/// Stop goes back home. Continue opens the Quran at the ayah after the wird
/// as free reading, which leaves the plan alone.
Future<void> completeWird(BuildContext context, AppController c,
    {bool inReader = false}) async {
  if (_saving) return; // a double tap must not finish two parts
  final w = c.wird;
  final goal = context.lang.amount(w.unit!, w.count);
  final navigator = Navigator.of(context, rootNavigator: true);
  final khatmas = w.khatmas;
  _saving = true;
  final Future<void> Function() undo;
  try {
    undo = await w.complete();
  } finally {
    _saving = false;
  }
  if (!navigator.mounted) return;
  final next = await celebrate(
    navigator.context,
    goal: goal,
    streak: w.streak,
    khatma: w.khatmas > khatmas,
  );
  switch (next) {
    case AfterWird.undo:
      await undo();
    case AfterWird.stop:
      if (inReader && navigator.mounted) {
        navigator.popUntil((route) => route.isFirst);
      }
    case AfterWird.carryOn:
      if (!navigator.mounted) return;
      final from = w.from!;
      await openReader(navigator.context, c,
          sura: from.sura, aya: from.aya, replace: inReader);
  }
}

/// The button at the end of the wird. [upTo] names the last ayah when the
/// page goes on after it.
class FinishWirdButton extends StatelessWidget {
  const FinishWirdButton({super.key, required this.controller, this.upTo});
  final AppController controller;
  final String? upTo;

  @override
  Widget build(BuildContext context) {
    final finish = context.t('Finish');
    return FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
      icon: const Icon(Icons.check, size: 20),
      label: Text(upTo == null ? finish : '$finish · $upTo',
          maxLines: 1, overflow: TextOverflow.ellipsis),
      onPressed: () => completeWird(context, controller, inReader: true),
    );
  }
}
