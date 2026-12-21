import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../hifz.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../widgets/hidden_ayah.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';

const _wrongColor = Color(0xFFC96A5B);

/// Saying what is known, a page of the mushaf at a time: all its ayat are
/// hidden, then shown to compare, and only those with a mistake are tapped.
class HifzReview extends StatefulWidget {
  const HifzReview({super.key, required this.controller, required this.ayat});
  final AppController controller;
  final List<(int, int)> ayat;

  @override
  State<HifzReview> createState() => _HifzReviewState();
}

class _HifzReviewState extends State<HifzReview> {
  AppController get c => widget.controller;

  /// The ayat of this round by page.
  List<List<Ayah>>? _pages;

  /// The ayah before each one, to know where to begin.
  final _previous = <(int, int), Ayah>{};
  int _at = 0;
  bool _hint = false; // the first words
  final _shown = <(int, int)>{}, _wrong = <(int, int)>{};
  final _missed = <(int, int)>[];

  /// What the ayat of each page were before their answer, to take it back.
  final _before = <Map<(int, int), HifzAyah?>>[];
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load(widget.ayat);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load(List<(int, int)> ayat) async {
    final pages = <int, List<Ayah>>{};
    for (final (sura, aya) in ayat) {
      final all = await QuranRepository.instance.surahAyahs(sura);
      final a = all[aya - 1];
      (pages[a.page] ??= []).add(a);
      if (aya > 1) _previous[(sura, aya)] = all[aya - 2];
    }
    if (!mounted) return;
    setState(() {
      _pages = pages.values.toList();
      _missed.clear();
      _before.clear();
      _open(0);
    });
  }

  void _open(int at) {
    _at = at;
    _hint = false;
    _shown.clear();
    _wrong.clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _answer() {
    final today = c.wird.dayAgo(0);
    final before = <(int, int), HifzAyah?>{};
    for (final a in _pages![_at]) {
      final k = (a.sura, a.aya);
      before[k] = Hifz.instance.of(a.sura, a.aya);
      final wrong = _wrong.contains(k);
      if (wrong) _missed.add(k);
      Hifz.instance.answer(k, today, remembered: !wrong);
    }
    _before.add(before);
    setState(() => _open(_at + 1));
  }

  void _back() {
    final before = _before.removeLast();
    _missed.removeWhere(before.containsKey);
    Hifz.instance.put(before);
    setState(() => _open(_at - 1));
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    final done = pages != null && _at >= pages.length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
            pages == null || done
                ? context.t('Review')
                : context.t('Page {0}', [pages[_at].first.page]),
            overflow: TextOverflow.ellipsis),
        actions: [
          if (_before.isNotEmpty)
            IconButton(
              tooltip: context.t('Undo'),
              onPressed: _back,
              icon: const Icon(Icons.undo),
            ),
        ],
      ),
      body: SafeArea(
        child: pages == null
            ? const SizedBox.shrink()
            : done
                ? _end(context)
                : _page(context, pages[_at]),
      ),
    );
  }

  Widget _page(BuildContext context, List<Ayah> ayat) {
    final scheme = Theme.of(context).colorScheme;
    final all = ayat.every((a) => _shown.contains((a.sura, a.aya)));
    final note = TextStyle(
        fontSize: 15.5, height: 1.4, color: scheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: _at / _pages!.length,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(4),
                  color: gold,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(width: 12),
              Text('${_at + 1} / ${_pages!.length}',
                  key: const Key('at'), style: note),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                  context.t(all
                      ? 'Tap only the ayat you made a mistake in.'
                      : 'Say them all by heart, then show them and compare.'),
                  style: note),
              const SizedBox(height: 12),
              for (final (i, a) in ayat.indexed)
                ..._ayah(context, a, i == 0 ? null : ayat[i - 1]),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: all
              ? FilledButton.icon(
                  key: const Key('reviewNext'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  onPressed: _answer,
                  icon: Icon(_wrong.isEmpty ? Icons.check_rounded : Icons.replay,
                      size: 24),
                  label: Text(
                      _wrong.isEmpty
                          ? context.t('All without a mistake')
                          : context.t('Next · mistakes: {0}', [_wrong.length]),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                )
              : Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 56)),
                        onPressed:
                            _hint ? null : () => setState(() => _hint = true),
                        child: Text(context.t('First words'),
                            textAlign: TextAlign.center),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 56)),
                        onPressed: () => setState(() => _shown.addAll(
                            [for (final a in ayat) (a.sura, a.aya)])),
                        child: Text(context.t('Show all'),
                            textAlign: TextAlign.center),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  List<Widget> _ayah(BuildContext context, Ayah a, Ayah? above) {
    final scheme = Theme.of(context).colorScheme;
    final size = min(c.ayahFontSize + 4, 42.0);
    final style =
        quranStyle(context, size: size, height: 1.85, color: scheme.onSurface);
    final k = (a.sura, a.aya);
    final shown = _shown.contains(k), wrong = _wrong.contains(k);
    final text = showWasl(a.text);
    // the one before it, when that is not itself the one above
    final before = above?.sura == a.sura && above?.aya == a.aya - 1
        ? null
        : _previous[k];
    return [
      if (above?.sura != a.sura)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text(c.surah(a.sura).nameEn,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: accent(context))),
        ),
      if (before != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Text.rich(
            quranSpan(
                showWasl(before.text),
                quranStyle(context,
                    size: size - 9,
                    height: 1.8,
                    color: scheme.onSurfaceVariant),
                scheme.primary),
            textDirection: TextDirection.rtl,
          ),
        ),
      Tile(
        key: Key('ayah ${a.sura}:${a.aya}'),
        margin: const EdgeInsets.only(bottom: 8),
        color: wrong ? _wrongColor.withValues(alpha: .22) : null,
        onTap: () => setState(() {
          if (!shown) {
            _shown.add(k);
          } else if (!_wrong.remove(k)) {
            _wrong.add(k);
          }
        }),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (shown)
                Text.rich(quranSpan(text, style, scheme.primary),
                    textDirection: TextDirection.rtl)
              else ...[
                if (_hint)
                  Text('${text.split(' ').first} …',
                      textDirection: TextDirection.rtl, style: style),
                CoveredLines(length: a.text.length),
              ],
              if (wrong)
                Row(
                  children: [
                    const Icon(Icons.replay, size: 18, color: _wrongColor),
                    const SizedBox(width: 6),
                    Text(context.t('I made a mistake'),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _end(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = _pages!.fold(0, (n, p) => n + p.length);
    final good = total - _missed.length;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            SizedBox.square(
              dimension: 150,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: good / total),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, part, _) => Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: part,
                      strokeWidth: 11,
                      strokeCap: StrokeCap.round,
                      color: gold,
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                    Center(
                      child: _missed.isEmpty
                          ? Icon(Icons.check_rounded,
                              size: 76, color: scheme.primary)
                          : Text('$good / $total',
                              style: const TextStyle(
                                  fontSize: 30, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(context.t('Masha Allah'),
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(context.t('You remembered {0} of {1}', [good, total]),
                key: const Key('result'),
                style: TextStyle(fontSize: 17, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 26),
            if (_missed.isNotEmpty) ...[
              SizedBox(
                width: 300,
                child: FilledButton(
                  onPressed: () => _load([..._missed]),
                  child: Text(context
                      .t('Repeat the mistakes ({0})', [_missed.length])),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: 300,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.t('Finish')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
