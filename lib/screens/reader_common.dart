import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../widgets/quran_ink.dart';
import 'ayah_screen.dart';
import 'mushaf_screen.dart';
import '../l10n.dart';
import '../place.dart';

/// "Al-Baqarah 2:24–36", or two lines for two surahs.
String ayahRange(AppController c, Ayah from, Ayah to) {
  String place(Ayah a) => '${c.surah(a.sura).nameEn} ${a.sura}:${a.aya}';
  if (from.sura != to.sura) {
    return '${place(from)} –\n${place(to)}';
  }
  return from.aya == to.aya ? place(from) : '${place(from)}–${to.aya}';
}

/// Opens the reader in the user's chosen mode at a given ayah. With [wird] it
/// shows today's wird and nothing outside it.
Future<void> openReader(
  BuildContext context,
  AppController c, {
  required int sura,
  int aya = 1,
  bool replace = false,
  bool wird = false,
  bool full = false,
  Riwaya riwaya = Riwaya.doori,
}) async {
  // The plan is Ad-Duri's.
  if (riwaya != Riwaya.doori) wird = false;
  final q = riwaya.quran;
  if (riwaya == Riwaya.hafs) await c.loadHafs();
  var ayah = await q.ayah(sura, aya);
  if (ayah != null && wird) ayah = await c.wird.inside(ayah);
  if (ayah == null || !context.mounted) return;
  final at = ayah;
  // Read before the screen opens, so that it opens with its text.
  await (c.mode == ReadingMode.mushaf ? q.page(at.page) : q.surahAyahs(at.sura));
  if (!context.mounted) return;
  c.setPositionOf(riwaya, at.sura, at.aya, at.page);
  final route = MaterialPageRoute<void>(
    settings: Place.route(wird ? Place.plan : Place.reader),
    builder: (_) => RiwayaScope(
      riwaya: riwaya,
      child: c.mode == ReadingMode.mushaf
          ? MushafScreen(
              controller: c,
              initialPage: at.page,
              wird: wird,
              full: full,
              riwaya: riwaya)
          : AyahScreen(
              controller: c,
              sura: at.sura,
              initialAya: at.aya,
              wird: wird,
              full: full,
              riwaya: riwaya),
    ),
  );
  if (replace) {
    await Navigator.of(context).pushReplacement(route);
  } else {
    await Navigator.of(context).push(route);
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

/// Normal, thick or very thick Quran letters.
class InkRow extends StatelessWidget {
  const InkRow({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t('Letter thickness'),
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            ValueListenableBuilder<InkWeight>(
              valueListenable: controller.ink,
              builder: (context, ink, _) => SegmentedButton<InkWeight>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: InkWeight.normal,
                      label: Text(context.t('Normal'))),
                  ButtonSegment(
                      value: InkWeight.bold, label: Text(context.t('Thick'))),
                  ButtonSegment(
                      value: InkWeight.extra,
                      label: Text(context.t('Very thick'))),
                ],
                selected: {ink},
                onSelectionChanged: (v) => controller.setInk(v.first),
              ),
            ),
          ],
        ),
      );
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
