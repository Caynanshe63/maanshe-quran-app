import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../data/translation.dart';
import '../hifz.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../widgets/hidden_ayah.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';

/// Learning new ayat, one after the other. Each goes from read to known in
/// four steps: read it, fill in the words left out, say it by heart, say it
/// together with the ones before it. An ayah is kept as known at its end.
class HifzLesson extends StatefulWidget {
  const HifzLesson({super.key, required this.controller, required this.ayat});
  final AppController controller;
  final List<(int, int)> ayat;

  @override
  State<HifzLesson> createState() => _HifzLessonState();
}

enum _Step { read, gaps, heart, join }

class _HifzLessonState extends State<HifzLesson> {
  /// Said together: the ayah and at most so many before it.
  static const _together = 4;

  AppController get c => widget.controller;
  List<Ayah>? _ayat;
  Map<(int, int), String> _meaning = const {};

  /// The one before the first, when it is known already.
  Ayah? _before;

  int _at = 0;
  _Step _step = _Step.read;
  Set<int> _hidden = {};
  final _shown = <int>{}; // of the ayat of this step, by place
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final surahs = <int, List<Ayah>>{};
    final meaning = <(int, int), String>{};
    for (final n in {for (final a in widget.ayat) a.$1}) {
      surahs[n] = await QuranRepository.instance.surahAyahs(n);
      final m = await Translation.instance.surah(Riwaya.doori, n);
      m.forEach((aya, list) =>
          meaning[(n, aya)] = [
            list.map((x) => x.text).join(' '),
            for (final x in list)
              if (x.footnotes.isNotEmpty) x.footnotes,
          ].join('\n\n'));
    }
    if (!mounted) return;
    final (sura, aya) = widget.ayat.first;
    setState(() {
      _meaning = meaning;
      _before = aya > 1 && (Hifz.instance.of(sura, aya - 1)?.level ?? 0) > 0
          ? surahs[sura]![aya - 2]
          : null;
      _ayat = [for (final (s, a) in widget.ayat) surahs[s]![a - 1]];
    });
  }

  /// What is said together at the last step.
  List<Ayah> get _joined => [
        if (_at < _together && _before != null) _before!,
        ..._ayat!.sublist(_at < _together ? 0 : _at - _together, _at + 1),
      ];

  List<_Step> get _steps => [
        _Step.read,
        // of two words there is nothing to leave out
        if (ayahWords(_ayat![_at].text).length > 2) _Step.gaps,
        _Step.heart,
        if (_joined.length > 1) _Step.join,
      ];

  void _go(_Step step) {
    setState(() {
      _step = step;
      _shown.clear();
      final words = ayahWords(_ayat![_at].text).length;
      _hidden = {
        if (step == _Step.gaps)
          for (var w = 1; w < words; w += 2) w,
      };
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() {
    final steps = _steps;
    final i = steps.indexOf(_step);
    if (i < steps.length - 1) return _go(steps[i + 1]);
    final a = _ayat![_at];
    Hifz.instance.learned((a.sura, a.aya), c.wird.dayAgo(0));
    if (_at == _ayat!.length - 1) return setState(() => _at++);
    _at++;
    _go(_Step.read);
  }

  @override
  Widget build(BuildContext context) {
    final ayat = _ayat;
    final done = ayat != null && _at >= ayat.length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
            ayat == null || done
                ? context.t('New lesson')
                : '${c.surah(ayat[_at].sura).nameEn} '
                    '${ayat[_at].sura}:${ayat[_at].aya}',
            overflow: TextOverflow.ellipsis),
        actions: [
          if (ayat != null && !done)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text('${_at + 1} / ${ayat.length}',
                  key: const Key('at'),
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: accent(context))),
            ),
        ],
      ),
      body: SafeArea(
        child: ayat == null
            ? const SizedBox.shrink()
            : done
                ? _end(context)
                : _lesson(context, ayat[_at]),
      ),
    );
  }

  Widget _lesson(BuildContext context, Ayah a) {
    final steps = _steps;
    final byHeart = _step == _Step.heart || _step == _Step.join;
    final covered = switch (_step) {
      _Step.heart => _shown.isEmpty,
      _Step.join => _shown.length < _joined.length,
      _ => false,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Row(
            children: [
              for (final (i, s) in steps.indexed)
                Expanded(child: _stepSign(context, i, s, steps)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                  switch (_step) {
                    _Step.read => context.t(
                        'Read it aloud, at least three times, until it is easy.'),
                    _Step.gaps => context.t(
                        'Read it and say the missing words. Tap a line to see the word.'),
                    _Step.heart =>
                      context.t('Say it by heart, then tap to compare.'),
                    _Step.join => context.t(
                        'Say them together without stopping, then tap to compare.'),
                  },
                  style: TextStyle(
                      fontSize: 15.5,
                      height: 1.4,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 12),
              ..._body(context, a),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              if (byHeart) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 56)),
                    onPressed: () => _go(_Step.read),
                    child: Text(context.t('Read again'),
                        textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  key: const Key('lessonNext'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                  onPressed: covered
                      ? () => setState(() => _shown.addAll(
                          [for (var i = 0; i < _joined.length; i++) i]))
                      : _next,
                  child: Text(
                      context.t(covered
                          ? 'Show'
                          : byHeart
                              ? 'I know it'
                              : 'Next'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// A step in the row above; a tap goes to it.
  Widget _stepSign(BuildContext context, int i, _Step step, List<_Step> all) {
    final scheme = Theme.of(context).colorScheme;
    final on = i <= all.indexOf(_step);
    return InkWell(
      onTap: () => _go(step),
      child: Padding(
        padding: EdgeInsets.only(left: i == 0 ? 0 : 5, top: 4, bottom: 4),
        child: Column(
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: on ? gold : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 6),
            Text(
                switch (step) {
                  _Step.read => context.t('Read'),
                  _Step.gaps => context.t('Fill in'),
                  _Step.heart => context.t('By heart'),
                  _Step.join => context.t('Together'),
                },
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        step == _step ? FontWeight.w800 : FontWeight.w500,
                    color: on ? accent(context) : scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, Ayah a) {
    final scheme = Theme.of(context).colorScheme;
    final size = min(c.ayahFontSize + 6, 44.0);
    final style =
        quranStyle(context, size: size, height: 1.9, color: scheme.onSurface);
    Widget whole(Ayah x) => Text.rich(
        quranSpan(showWasl(x.text), style, scheme.primary),
        key: Key('text ${x.sura}:${x.aya}'),
        textDirection: TextDirection.rtl);
    Widget card(Widget child, {VoidCallback? onTap}) => Tile(
          margin: const EdgeInsets.only(bottom: 10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [child]),
          ),
        );
    switch (_step) {
      case _Step.read:
        final meaning = _meaning[(a.sura, a.aya)];
        return [
          card(whole(a)),
          if (meaning != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Text(meaning,
                  style: TextStyle(
                      fontSize: 16.5,
                      height: 1.5,
                      color: scheme.onSurfaceVariant)),
            ),
        ];
      case _Step.gaps:
        return [
          card(AyahWithGaps(
            key: ValueKey(('gaps', _at)),
            text: showWasl(a.text),
            style: style,
            hidden: _hidden,
            onShow: (w) => setState(() => _hidden = {..._hidden}..remove(w)),
          )),
        ];
      case _Step.heart || _Step.join:
        final list = _step == _Step.heart ? [a] : _joined;
        return [
          for (final (i, x) in list.indexed)
            if (_shown.contains(i))
              card(whole(x))
            else
              card(CoveredLines(length: x.text.length),
                  onTap: () => setState(() => _shown.add(i))),
        ];
    }
  }

  Widget _end(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration:
                    const BoxDecoration(color: gold, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 78, color: onGold),
              ),
              const SizedBox(height: 18),
              Text(context.t('Masha Allah'),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(context.t('New ayat you know: {0}', [_ayat!.length]),
                  key: const Key('learned'),
                  style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 4),
              Text(context.t('They come back tomorrow for review.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 15,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 26),
              SizedBox(
                width: 300,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.t('Finish')),
                ),
              ),
            ],
          ),
        ),
      );
}
