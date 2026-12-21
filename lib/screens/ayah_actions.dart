import 'dart:math' show min, sqrt;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../data/translation.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../platform/phone.dart';
import '../riwaya.dart';
import '../widgets/meaning_text.dart';
import '../widgets/quran_ink.dart';

/// What can be done with an ayah: mark it, write about it, copy its meaning,
/// share it. The Arabic is shared as a picture and is not copied: its signs
/// are those of the mushaf's font, and other fonts draw some of them as other
/// vowels.
Future<void> showAyahActions(BuildContext context, AppController c,
        {required Ayah ayah,
        required Riwaya riwaya,
        required List<Meaning> meanings,
        required bool bookmarked,
        VoidCallback? onBookmark,
        VoidCallback? onNote}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => RiwayaScope(
        riwaya: riwaya,
        child: _Actions(
            controller: c,
            ayah: ayah,
            riwaya: riwaya,
            meanings: meanings,
            bookmarked: bookmarked,
            onBookmark: onBookmark,
            onNote: onNote),
      ),
    );

class _Actions extends StatefulWidget {
  const _Actions(
      {required this.controller,
      required this.ayah,
      required this.riwaya,
      required this.meanings,
      required this.bookmarked,
      required this.onBookmark,
      required this.onNote});
  final AppController controller;
  final Ayah ayah;
  final Riwaya riwaya;
  final List<Meaning> meanings;
  final bool bookmarked;
  final VoidCallback? onBookmark, onNote;

  @override
  State<_Actions> createState() => _ActionsState();
}

class _ActionsState extends State<_Actions> {
  // QuranEnc asks to be named wherever its text goes.
  static const _source = 'QuranEnc.com · ${Translation.version}';
  final _card = GlobalKey();
  Uint8List? _picture;
  bool _copied = false;

  String _ref(int aya) =>
      '${widget.controller.surah(widget.ayah.sura).nameEn} '
      '${widget.ayah.sura}:$aya';

  /// Said beside the meaning where the numbers of the riwayat differ.
  bool get _otherNumbers => widget.meanings.any((m) => m.aya != widget.ayah.aya);

  @override
  void initState() {
    super.initState();
    // Made before it is asked for: the phone lets the app share only right
    // after a touch.
    if (canShare) Future.delayed(const Duration(milliseconds: 350), _draw);
  }

  Future<void> _draw() async {
    if (!mounted) return;
    final box = _card.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary) return;
    // Sharp, but not larger than an iPhone can draw.
    final ratio = min(3.0, sqrt(9e6 / (box.size.width * box.size.height)));
    final image = await box.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (mounted) setState(() => _picture = data?.buffer.asUint8List());
  }

  Future<void> _copy() async {
    final text = [
      for (final m in widget.meanings) ...[
        m.text,
        if (m.footnotes.isNotEmpty) m.footnotes.trim(),
      ],
      '(${_ref(widget.ayah.aya)} · $_source)',
    ].join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) setState(() => _copied = true);
    } catch (_) {/* the browser does not allow it */}
  }

  Widget _action(
          String key, IconData icon, String name, VoidCallback? onTap) =>
      Expanded(
        child: InkWell(
          key: Key(key),
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? .4 : 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(children: [
                Icon(icon, size: 26, color: accent(context)),
                const SizedBox(height: 6),
                Text(context.t(name),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, height: 1.25)),
              ]),
            ),
          ),
        ),
      );

  void _close(VoidCallback then) {
    Navigator.pop(context);
    then();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final picture = _picture;
    final a = widget.ayah;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // the picture as it will be shared
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .45),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: RepaintBoundary(
                key: _card,
                child: Container(
                  width: double.infinity,
                  color: scheme.surfaceContainerHigh,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text.rich(
                        quranSpan(
                            widget.riwaya.show(a.text),
                            quranStyle(context,
                                size: 26, color: scheme.onSurface, height: 1.9),
                            scheme.primary),
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                      ),
                      if (widget.meanings.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        MeaningText(widget.meanings,
                            sura: _otherNumbers ? a.sura : null),
                      ],
                      const SizedBox(height: 14),
                      Text('${_ref(a.aya)} · ${context.t(widget.riwaya.name)}',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: accent(context))),
                      if (widget.meanings.isNotEmpty)
                        Text(_source,
                            style: TextStyle(
                                fontSize: 11, color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.onBookmark case final mark?)
                  _action(
                      'doBookmark',
                      widget.bookmarked ? Icons.bookmark : Icons.bookmark_border,
                      widget.bookmarked ? 'Remove bookmark' : 'Bookmark',
                      () => _close(mark)),
                if (widget.onNote case final note?)
                  _action('doNote', Icons.edit_outlined, 'Note',
                      () => _close(note)),
                if (widget.meanings.isNotEmpty)
                  _action('doCopy', _copied ? Icons.check : Icons.copy,
                      _copied ? 'Copied' : 'Copy the meaning', _copy),
                if (canShare)
                  _action(
                      'doShare',
                      Icons.ios_share,
                      'Share',
                      picture == null
                          ? null
                          : () => sharePicture(
                              picture, 'quran-${a.sura}-${a.aya}.png')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
