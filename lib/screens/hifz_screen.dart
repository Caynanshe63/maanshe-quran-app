import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../hifz.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../place.dart';
import '../widgets/pill_tabs.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'reader_common.dart';
import 'surah_picker.dart';

Future<void> openHifz(BuildContext context, AppController c) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.hifz),
        builder: (_) => HifzScreen(controller: c)));

// Every answer is saved at once: after a new version the list is shown.
Future<void> _practise(
        BuildContext context, AppController c, List<(int, int)> ayat) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.hifz),
        builder: (_) => HifzPractice(controller: c, ayat: ayat)));

/// What is to be reviewed today, and the surahs that are being memorised.
class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    Hifz.instance.loadOnce();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Memorising'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([Hifz.instance, c.wird]),
        builder: (context, _) {
          final h = Hifz.instance;
          final due = h.dueOn(c.wird.dayAgo(0));
          final surahs = h.surahs;
          return ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              Tile(
                color: strongColor(context),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(context.t('Today’s review'),
                          style:
                              const TextStyle(fontSize: 14, color: onBarSoft)),
                      const SizedBox(height: 4),
                      Text(
                          due.isEmpty
                              ? context.t('Nothing to review today')
                              : _count(context, due.length),
                          key: const Key('due'),
                          style: const TextStyle(
                              fontSize: 26,
                              color: onBar,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                          context.t('You know {0} of {1} ayat',
                              [h.known, totalAyat]),
                          style:
                              const TextStyle(fontSize: 14, color: onBarSoft)),
                      if (due.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: gold, foregroundColor: onGold),
                          onPressed: () => _practise(context, c, due),
                          child: Text(context.t('Start the review')),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _choose(context, c),
                icon: const Icon(Icons.add),
                label: Text(context.t('Memorise a surah or a page')),
              ),
              const SizedBox(height: 12),
              if (surahs.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                      context.t(
                          'Say the ayah by heart, then tap to see it. What you remember comes back less often, and what you miss comes back sooner.'),
                      style: muted.copyWith(height: 1.45)),
                ),
              for (final MapEntry(key: n, value: s) in surahs.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Tile(
                    onTap: () => _choose(context, c, sura: n),
                    child: _SurahLine(
                        surah: c.surah(n), known: s.known, weak: s.weak),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

String _count(BuildContext context, int n) =>
    context.t(n == 1 ? '{0} ayah' : '{0} ayat', [n]);

class _SurahLine extends StatelessWidget {
  const _SurahLine(
      {required this.surah, required this.known, required this.weak});
  final Surah surah;
  final int known, weak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${surah.number}. ${surah.nameEn}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500)),
              ),
              Text(surah.nameAr,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 19)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
              [
                '$known / ${surah.ayahCount}',
                if (weak > 0) context.t('{0} with mistakes', [weak]),
              ].join(' · '),
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: known / surah.ayahCount,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ],
      ),
    );
  }
}

/// Which ayat: a part of a surah, or a page of the mushaf.
Future<void> _choose(BuildContext context, AppController c,
    {int? sura}) async {
  final ayat = await showModalBottomSheet<List<(int, int)>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _ChooseSheet(controller: c, sura: sura),
  );
  if (ayat != null && context.mounted) await _practise(context, c, ayat);
}

class _ChooseSheet extends StatefulWidget {
  const _ChooseSheet({required this.controller, this.sura});
  final AppController controller;
  final int? sura;

  @override
  State<_ChooseSheet> createState() => _ChooseSheetState();
}

class _ChooseSheetState extends State<_ChooseSheet> {
  static const _portion = 10; // ayat offered of a long surah

  AppController get c => widget.controller;
  bool _byPage = false;
  late int _sura, _from, _to;
  late int _page = c.position.page;
  List<(int, int)> _ayat = const []; // the chosen ones

  @override
  void initState() {
    super.initState();
    _setSura(widget.sura ?? c.position.sura);
  }

  /// Goes on after what is known already.
  void _setSura(int n) {
    final count = c.surah(n).ayahCount;
    var first = 1;
    while (first <= count && (Hifz.instance.of(n, first)?.level ?? 0) > 0) {
      first++;
    }
    _sura = n;
    _from = first > count ? 1 : first;
    _to = first > count || count - _from < _portion + 5
        ? count
        : _from + _portion - 1;
    _fill();
  }

  Future<void> _fill() async {
    if (!_byPage) {
      setState(() => _ayat = [for (var a = _from; a <= _to; a++) (_sura, a)]);
      return;
    }
    final page = _page;
    final all = await QuranRepository.instance.ayahsOnPage(page);
    if (!mounted || !_byPage || page != _page) return;
    // An ayah belongs to the page on which it begins.
    final own = all.where((a) => a.page == page).toList();
    setState(() =>
        _ayat = [for (final a in own.isEmpty ? all : own) (a.sura, a.aya)]);
  }

  Future<void> _ask(String title, int initial, int low, int high,
      void Function(int) set) async {
    final n = await askNumber(context,
        title: title, initial: initial, min: low, max: high);
    if (n == null || n < low || n > high || !mounted) return;
    set(n);
    _fill();
  }

  Future<void> _known() async {
    final messenger = ScaffoldMessenger.of(context);
    final said = context.t('Added to what you know');
    final undo = context.t('Undo');
    final fresh = await Hifz.instance.addKnown(_ayat, c.wird.dayAgo(0));
    if (!mounted) return;
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(said),
        persist: false,
        action: SnackBarAction(
            label: undo,
            onPressed: () =>
                Hifz.instance.put({for (final a in fresh) a: null})),
      ));
  }

  Future<void> _remove(List<(int, int)> listed) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('Take off the list?')),
        content: Text(
            context.t('What you marked in {0} is removed.',
                [_count(context, listed.length)])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.t('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.t('Delete'))),
        ],
      ),
    );
    if (sure != true) return;
    await Hifz.instance.put({for (final a in listed) a: null});
    if (mounted) Navigator.pop(context);
  }

  Widget _row(String name, String value, VoidCallback onTap) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(name),
        trailing: Text(value,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary)),
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final count = c.surah(_sura).ayahCount;
    final listed = [
      for (final a in _ayat)
        if (Hifz.instance.of(a.$1, a.$2) != null) a,
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 16 + MediaQuery.viewPaddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PillTabs(
            names: [context.t('Surah'), context.t('Page')],
            selected: _byPage ? 1 : 0,
            onSelected: (i) {
              setState(() => _byPage = i == 1);
              _fill();
            },
          ),
          const SizedBox(height: 8),
          if (_byPage)
            _row(
                context.t('Page'),
                '$_page',
                () => _ask(context.t('Go to page'), _page, 1, totalPages,
                    (n) => _page = n))
          else ...[
            _row(context.t('Surah'), '${c.surah(_sura).nameEn} ›', () async {
              final n = await pickSurah(context, c);
              if (n != null && mounted) _setSura(n);
            }),
            _row(
                context.t('From ayah'),
                '$_from',
                () => _ask(context.t('From ayah'), _from, 1, count, (n) {
                      _from = n;
                      if (_to < n) _to = min(count, n + _portion - 1);
                    })),
            _row(
                context.t('To ayah'),
                '$_to',
                () => _ask(context.t('To ayah'), _to, _from, count,
                    (n) => _to = n)),
          ],
          const SizedBox(height: 10),
          FilledButton(
            onPressed:
                _ayat.isEmpty ? null : () => Navigator.pop(context, _ayat),
            child: Text(
                '${context.t('Start')} · ${_count(context, _ayat.length)}'),
          ),
          if (listed.length < _ayat.length)
            TextButton(
              onPressed: _known,
              child: Text(context.t('I know them already')),
            ),
          if (listed.isNotEmpty)
            TextButton(
              onPressed: () => _remove(listed),
              child: Text(context.t('Take off the list')),
            ),
        ],
      ),
    );
  }
}

/// The ayat one after the other, hidden until the screen is touched.
class HifzPractice extends StatefulWidget {
  const HifzPractice({super.key, required this.controller, required this.ayat});
  final AppController controller;
  final List<(int, int)> ayat;

  @override
  State<HifzPractice> createState() => _HifzPracticeState();
}

class _HifzPracticeState extends State<HifzPractice> {
  AppController get c => widget.controller;
  late List<(int, int)> _ayat = widget.ayat;
  int _at = 0;
  bool _open = false; // the ayah is shown
  bool _hint = false; // its first word
  bool _all = false; // reading along: nothing is hidden
  final _missed = <(int, int)>[];

  /// What an ayah was before its answer, to take it back.
  final _before = <HifzAyah?>[];

  Ayah? _ayah, _previous;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final at = _at;
    _ayah = _previous = null;
    if (at >= _ayat.length) return;
    final (sura, aya) = _ayat[at];
    final all = await QuranRepository.instance.surahAyahs(sura);
    if (!mounted || at != _at) return;
    setState(() {
      _ayah = all[aya - 1];
      _previous = aya > 1 ? all[aya - 2] : null;
    });
  }

  void _go(int at) {
    setState(() {
      _at = at;
      _open = _hint = false;
    });
    _load();
  }

  Future<void> _answer(bool remembered) async {
    final ayah = _ayat[_at];
    _before.add(Hifz.instance.of(ayah.$1, ayah.$2));
    if (!remembered) _missed.add(ayah);
    Hifz.instance.answer(ayah, c.wird.dayAgo(0), remembered: remembered);
    _go(_at + 1);
  }

  void _back() {
    final ayah = _ayat[_at - 1];
    _missed.remove(ayah);
    Hifz.instance.put({ayah: _before.removeLast()});
    _go(_at - 1);
  }

  void _again() {
    _ayat = [..._missed];
    _missed.clear();
    _before.clear();
    _go(0);
  }

  @override
  Widget build(BuildContext context) {
    final done = _at >= _ayat.length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
            done || _ayah == null
                ? context.t('Memorising')
                : '${c.surah(_ayah!.sura).nameEn} ${_ayah!.sura}:${_ayah!.aya}',
            overflow: TextOverflow.ellipsis),
        actions: [
          if (_at > 0)
            IconButton(
              tooltip: context.t('Undo'),
              onPressed: _back,
              icon: const Icon(Icons.undo),
            ),
          if (!done)
            IconButton(
              tooltip: context.t(_all ? 'Hide the ayat' : 'Show the ayat'),
              onPressed: () => setState(() {
                _all = !_all;
                _open = false;
              }),
              icon: Icon(_all
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
            ),
        ],
      ),
      body: SafeArea(child: done ? _end(context) : _question(context)),
    );
  }

  Widget _question(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = _ayah;
    if (a == null) return const SizedBox.shrink();
    final open = _open || _all;
    final size = min(c.ayahFontSize + 2, 40.0);
    final style =
        quranStyle(context, size: size, height: 1.9, color: scheme.onSurface);
    final muted = TextStyle(fontSize: 15, color: scheme.onSurfaceVariant);
    final text = showWasl(a.text);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: _at / _ayat.length,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(width: 12),
              Text('${_at + 1} / ${_ayat.length}',
                  key: const Key('at'), style: muted),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: open ? null : () => setState(() => _open = true),
              child: SingleChildScrollView(
                key: ValueKey(_at),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_previous != null) ...[
                      Text.rich(
                        quranSpan(
                            showWasl(_previous!.text),
                            quranStyle(context,
                                size: size - 5,
                                height: 1.8,
                                color: scheme.onSurfaceVariant),
                            scheme.primary),
                        textDirection: TextDirection.rtl,
                      ),
                      const SizedBox(height: 12),
                    ],
                    Tile(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 190),
                        padding: const EdgeInsets.all(16),
                        alignment: open ? Alignment.topRight : null,
                        child: open
                            ? Text.rich(
                                quranSpan(text, style, scheme.primary),
                                key: const Key('ayah'),
                                textDirection: TextDirection.rtl,
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_hint)
                                    Text('${text.split(' ').first} …',
                                        key: const Key('hint'),
                                        textDirection: TextDirection.rtl,
                                        style: style)
                                  else
                                    Icon(Icons.visibility_off_outlined,
                                        size: 34,
                                        color: scheme.onSurfaceVariant),
                                  const SizedBox(height: 12),
                                  Text(
                                      context.t(
                                          'Say ayah {0} by heart, then tap',
                                          [a.aya]),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w500)),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!open)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 54)),
              onPressed: _hint ? null : () => setState(() => _hint = true),
              child: Text(context.t('Show the first word')),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        padding: const EdgeInsets.symmetric(horizontal: 6)),
                    onPressed: () => _answer(false),
                    child: Text(context.t('I made a mistake'),
                        textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        padding: const EdgeInsets.symmetric(horizontal: 6)),
                    onPressed: () => _answer(true),
                    child: Text(context.t('I know it'),
                        textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _end(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final good = _ayat.length - _missed.length;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 84,
              height: 84,
              decoration:
                  const BoxDecoration(color: gold, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, size: 54, color: onGold),
            ),
            const SizedBox(height: 18),
            Text(context.t('Masha Allah'),
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(context.t('You remembered {0} of {1}', [good, _ayat.length]),
                key: const Key('result'),
                style: TextStyle(fontSize: 17, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 26),
            if (_missed.isNotEmpty) ...[
              SizedBox(
                width: 300,
                child: FilledButton(
                  onPressed: _again,
                  child: Text(context.t(
                      'Repeat the mistakes ({0})', [_missed.length])),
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
