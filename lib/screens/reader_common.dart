import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../data/translation.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../widgets/quran_ink.dart';
import 'ayah_screen.dart';
import 'mushaf_screen.dart';
import '../l10n.dart';
import '../main.dart' show nightReadingTheme, onBarSoft;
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
    builder: (_) => NightReading(
      controller: c,
      child: RiwayaScope(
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
    ),
  );
  if (replace) {
    await Navigator.of(context).pushReplacement(route);
  } else {
    await Navigator.of(context).push(route);
  }
}

/// The riwaya beside [r].
Riwaya otherRiwaya(Riwaya r) => r == Riwaya.doori ? Riwaya.hafs : Riwaya.doori;

/// From the reader of [from]: the same ayah in the other riwaya, in its place.
Future<void> openInOther(BuildContext context, AppController c,
    {required Riwaya from, required int sura, required int aya}) async {
  final to = otherRiwaya(from);
  final there = await Translation.instance.ayahIn(to, sura, aya);
  if (!context.mounted) return;
  await openReader(context, c,
      sura: sura, aya: there, replace: true, riwaya: to);
}

/// From the reader: the same place in the other reading mode.
Future<void> openInOtherMode(BuildContext context, AppController c,
    {required Riwaya riwaya,
    required int sura,
    required int aya,
    required bool wird}) async {
  c.setMode(
      c.mode == ReadingMode.mushaf ? ReadingMode.ayah : ReadingMode.mushaf);
  await openReader(context, c,
      sura: sura, aya: aya, replace: true, wird: wird, riwaya: riwaya);
}

/// The reader in the colours of night reading, while it is on.
class NightReading extends StatelessWidget {
  const NightReading({super.key, required this.controller, required this.child});
  final AppController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, child) => controller.nightReading
            ? Theme(data: nightReadingTheme(), child: child!)
            : child!,
        child: child,
      );
}

/// The title of the reader: the surah, and the riwaya under it. A tap
/// chooses another surah.
class ReaderTitle extends StatelessWidget {
  const ReaderTitle(
      {super.key, required this.surah, required this.riwaya, this.onTap});
  final String surah;
  final Riwaya riwaya;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        key: const Key('readerTitle'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(surah,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 18, height: 1.25)),
                    Text(context.t(riwaya.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w500,
                            color: onBarSoft(context))),
                  ],
                ),
              ),
              if (onTap != null) const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      );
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

/// Normal, bold or very bold Quran letters.
class InkRow extends StatelessWidget {
  const InkRow({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t('How bold the letters are'),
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
                      value: InkWeight.bold, label: Text(context.t('Bold'))),
                  ButtonSegment(
                      value: InkWeight.extra,
                      label: Text(context.t('Very bold'))),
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
