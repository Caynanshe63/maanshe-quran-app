import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import 'ayah_screen.dart';
import 'mushaf_screen.dart';
import '../l10n.dart';

/// Opens the reader in the user's chosen mode at a given ayah. [wird] marks
/// the reading as today's wird; moving on inside the reader keeps that.
Future<void> openReader(
  BuildContext context,
  AppController c, {
  required int sura,
  int aya = 1,
  bool replace = false,
  bool wird = false,
}) async {
  final ayah = await QuranRepository.instance.ayah(sura, aya);
  if (ayah == null || !context.mounted) return;
  if (!replace) c.wird.reading = wird;
  c.setPosition(sura, aya, ayah.page);
  final route = MaterialPageRoute<void>(
    builder: (_) => c.mode == ReadingMode.mushaf
        ? MushafScreen(controller: c, initialPage: ayah.page)
        : AyahScreen(controller: c, sura: sura, initialAya: aya),
  );
  if (replace) {
    await Navigator.of(context).pushReplacement(route);
  } else {
    await Navigator.of(context).push(route);
  }
}

/// Switches mode and reopens the reader at the current position.
Future<void> switchMode(BuildContext context, AppController c) async {
  await c.setMode(
      c.mode == ReadingMode.mushaf ? ReadingMode.ayah : ReadingMode.mushaf);
  if (!context.mounted) return;
  await openReader(context, c,
      sura: c.position.sura, aya: c.position.aya, replace: true);
}

class ModeToggleButton extends StatelessWidget {
  const ModeToggleButton({super.key, required this.controller, this.onPressed});
  final AppController controller;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final mushaf = controller.mode == ReadingMode.mushaf;
    return IconButton(
      tooltip: context.t(mushaf ? 'Ayah by Ayah' : 'Mushaf'),
      icon: Icon(mushaf ? Icons.view_agenda_outlined : Icons.auto_stories_outlined),
      onPressed: onPressed ?? () => switchMode(context, controller),
    );
  }
}

Future<int?> askNumber(BuildContext context,
    {required String title, required int initial, required int max}) {
  final ctrl = TextEditingController(text: '$initial');
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(helperText: '1 – $max'),
        onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('Cancel'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
            child: Text(ctx.t('Go'))),
      ],
    ),
  );
}
