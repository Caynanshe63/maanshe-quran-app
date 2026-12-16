import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import 'ayah_screen.dart';
import 'mushaf_screen.dart';
import '../l10n.dart';

/// Opens the reader in the user's chosen mode at a given ayah. With [wird] it
/// shows today's wird and nothing outside it.
Future<void> openReader(
  BuildContext context,
  AppController c, {
  required int sura,
  int aya = 1,
  bool replace = false,
  bool wird = false,
}) async {
  var ayah = await QuranRepository.instance.ayah(sura, aya);
  if (ayah != null && wird) ayah = await c.wird.inside(ayah);
  if (ayah == null || !context.mounted) return;
  final at = ayah;
  c.setPosition(at.sura, at.aya, at.page);
  final route = MaterialPageRoute<void>(
    builder: (_) => c.mode == ReadingMode.mushaf
        ? MushafScreen(controller: c, initialPage: at.page, wird: wird)
        : AyahScreen(
            controller: c, sura: at.sura, initialAya: at.aya, wird: wird),
  );
  if (replace) {
    await Navigator.of(context).pushReplacement(route);
  } else {
    await Navigator.of(context).push(route);
  }
}

/// Switches mode and reopens the reader at the current position.
Future<void> switchMode(BuildContext context, AppController c,
    {bool wird = false}) async {
  await c.setMode(
      c.mode == ReadingMode.mushaf ? ReadingMode.ayah : ReadingMode.mushaf);
  if (!context.mounted) return;
  await openReader(context, c,
      sura: c.position.sura, aya: c.position.aya, replace: true, wird: wird);
}

class ModeToggleButton extends StatelessWidget {
  const ModeToggleButton(
      {super.key, required this.controller, this.wird = false});
  final AppController controller;
  final bool wird;

  @override
  Widget build(BuildContext context) {
    final mushaf = controller.mode == ReadingMode.mushaf;
    return IconButton(
      tooltip: context.t(mushaf ? 'Ayah by Ayah' : 'Mushaf'),
      icon: Icon(mushaf ? Icons.view_agenda_outlined : Icons.auto_stories_outlined),
      onPressed: () => switchMode(context, controller, wird: wird),
    );
  }
}

/// Full screen hides the app's bars. On Android the phone's bars go too; an
/// iPhone keeps its clock line.
void hidePhoneBars(bool hide) {
  if (kIsWeb) return;
  SystemChrome.setEnabledSystemUIMode(
      hide ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
}

class ExitFullScreenButton extends StatelessWidget {
  const ExitFullScreenButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: context.t('Leave full screen'),
      style: IconButton.styleFrom(
        backgroundColor: scheme.primaryContainer.withValues(alpha: .85),
        foregroundColor: scheme.primary,
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.fullscreen_exit),
    );
  }
}

/// A−, slider and A+ for the text size of the mushaf pages.
class PageZoomRow extends StatelessWidget {
  const PageZoomRow({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: context.t('Smaller text  A−'),
              onPressed:
                  c.pageZoom > 1 ? () => c.setPageZoom(c.pageZoom - .2) : null,
              icon: const Text('A−', style: TextStyle(fontSize: 15)),
            ),
            Expanded(
              child: Slider(
                value: c.pageZoom,
                min: 1,
                max: AppController.maxPageZoom,
                divisions: 12,
                label: '${(c.pageZoom * 100).round()}%',
                onChanged: c.setPageZoom,
              ),
            ),
            IconButton.filledTonal(
              tooltip: context.t('Larger text  A+'),
              onPressed: c.pageZoom < AppController.maxPageZoom
                  ? () => c.setPageZoom(c.pageZoom + .2)
                  : null,
              icon: const Text('A+', style: TextStyle(fontSize: 19)),
            ),
          ],
        ),
      ),
    );
  }
}

Future<int?> askNumber(BuildContext context,
    {required String title,
    required int initial,
    required int max,
    int min = 1}) {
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
        decoration: InputDecoration(helperText: '$min – $max'),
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
