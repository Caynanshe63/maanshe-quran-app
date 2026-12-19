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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('Memorising'))),
        body: ListenableBuilder(
          listenable: Listenable.merge([Hifz.instance, c.wird]),
          builder: (context, _) {
            final today = c.wird.dayAgo(0);
            final due = Hifz.instance.dueOn(today);
            final surahs = Hifz.instance.surahs;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                if (surahs.isEmpty)
                  _Welcome(onStart: () => _choose(context, c))
                else ...[
                  _review(context, due),
                  const SizedBox(height: 12),
                  _numbers(context, surahs),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 0, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(context.t('My surahs'),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                        ),
                        TextButton.icon(
                          onPressed: () => _choose(context, c),
                          icon: const Icon(Icons.add, size: 22),
                          label: Text(context.t('Add')),
                        ),
                      ],
                    ),
                  ),
                  for (final MapEntry(key: n, value: s) in surahs.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Tile(
                        key: Key('surah $n'),
                        onTap: () => _choose(context, c, sura: n),
                        child: _SurahLine(
                            surah: c.surah(n),
                            known: s.known,
                            weak: s.weak,
                            inDays: _daysTo(s.next, today)),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      );

  static int _daysTo(String day, DateTime today) {
    final d = DateTime.parse(day);
    return DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
  }

  /// What is to be said today, or that it is done.
  Widget _review(BuildContext context, List<(int, int)> due) {
    final names = {for (final a in due) a.$1}.map((n) => c.surah(n).nameEn);
    return Tile(
      color: strongColor(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: due.isEmpty
            ? Row(
                children: [
                  const _Medal(size: 52),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('Nothing to review today'),
                            style: TextStyle(
                                fontSize: 19,
                                color: onBar(context),
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(context.t('You can memorise something new'),
                            style: TextStyle(
                                fontSize: 14, color: onBarSoft(context))),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.t('Today’s review'),
                      style: TextStyle(fontSize: 15, color: onBarSoft(context))),
                  const SizedBox(height: 2),
                  Text(_count(context, due.length),
                      key: const Key('due'),
                      style: TextStyle(
                          fontSize: 36,
                          height: 1.2,
                          color: onBar(context),
                          fontWeight: FontWeight.w700)),
                  Text(names.join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, color: accent(context))),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        backgroundColor: gold,
                        foregroundColor: onGold),
                    onPressed: () => _practise(context, c, due),
                    icon: const Icon(Icons.play_arrow_rounded, size: 28),
                    label: Text(context.t('Start the review'),
                        style: const TextStyle(fontSize: 16)),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _numbers(BuildContext context,
      Map<int, ({int known, int weak, String next})> surahs) {
    final scheme = Theme.of(context).colorScheme;
    final whole = surahs.entries
        .where((s) => s.value.known == c.surah(s.key).ayahCount)
        .length;
    final weak = surahs.values.fold(0, (n, s) => n + s.weak);
    Widget number(String key, int n, String name) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              children: [
                Text('$n',
                    key: Key(key),
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13,
                        height: 1.2,
                        color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        );
    final line = VerticalDivider(width: 1, color: scheme.outlineVariant);
    return Tile(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: IntrinsicHeight(
          child: Row(
            children: [
              number('known', Hifz.instance.known, context.t('ayat known')),
              line,
              number('whole', whole, context.t('whole surahs')),
              line,
              number('weak', weak, context.t('mistakes left')),
            ],
          ),
        ),
      ),
    );
  }
}

String _count(BuildContext context, int n) =>
    context.t(n == 1 ? '{0} ayah' : '{0} ayat', [n]);

/// A gold circle with a check mark.
class _Medal extends StatelessWidget {
  const _Medal({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: gold, shape: BoxShape.circle),
        child: Icon(Icons.check_rounded, size: size * .66, color: onGold),
      );
}

/// Before anything is memorised: how it goes, in three steps.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    Widget step(int n, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accent(context), width: 2)),
                child: Text('$n',
                    style: TextStyle(
                        fontSize: 17,
                        color: accent(context),
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 17,
                            color: onBar(context),
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(text,
                        style: TextStyle(
                            fontSize: 14, height: 1.4, color: onBarSoft(context))),
                  ],
                ),
              ),
            ],
          ),
        );
    return Tile(
      color: strongColor(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            step(1, context.t('Choose'),
                context.t('A surah, some ayat of it, or a page.')),
            step(2, context.t('Say it by heart'),
                context.t('The ayah is hidden. Tap to see it and compare.')),
            step(
                3,
                context.t('Come back'),
                context.t(
                    'What you know returns less often, a mistake returns the same day.')),
            const SizedBox(height: 2),
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 54),
                  backgroundColor: gold,
                  foregroundColor: onGold),
              onPressed: onStart,
              child: Text(context.t('Memorise a surah or a page'),
                  style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahLine extends StatelessWidget {
  const _SurahLine(
      {required this.surah,
      required this.known,
      required this.weak,
      required this.inDays});
  final Surah surah;
  final int known, weak, inDays;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final part = known / surah.ayahCount;
    final when = inDays <= 0
        ? context.t('Today')
        : inDays == 1
            ? context.t('Tomorrow')
            : context.t('in {0} days', [inDays]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 54,
            child: part >= 1
                ? const _Medal(size: 54)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: part,
                        strokeWidth: 5,
                        color: scheme.primary,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                      Center(
                        child: Text('${(part * 100).floor()}%',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(surah.nameEn,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                    [
                      context.t('{0} of {1} ayat', [known, surah.ayahCount]),
                      if (weak > 0) context.t('{0} with mistakes', [weak]),
                    ].join(' · '),
                    style: muted),
                Text(context.t('Review: {0}', [when]),
                    style: inDays <= 0
                        ? muted.copyWith(
                            color: scheme.primary, fontWeight: FontWeight.w700)
                        : muted),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(surah.nameAr,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 23, color: scheme.primary)),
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

  /// A field with its name above the chosen value.
  Widget _field(String name, String value, VoidCallback onTap,
      {String? arabic}) {
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: TextStyle(
                          fontSize: 14, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (arabic != null)
              Text(arabic,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 23, color: scheme.primary)),
            const SizedBox(width: 8),
            Icon(Icons.expand_more, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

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
          const SizedBox(height: 12),
          if (_byPage)
            _field(
                context.t('Page'),
                '$_page',
                () => _ask(context.t('Go to page'), _page, 1, totalPages,
                    (n) => _page = n))
          else ...[
            _field(context.t('Surah'), c.surah(_sura).nameEn, () async {
              final n = await pickSurah(context, c);
              if (n != null && mounted) _setSura(n);
            }, arabic: c.surah(_sura).nameAr),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _field(
                      context.t('From ayah'),
                      '$_from',
                      () =>
                          _ask(context.t('From ayah'), _from, 1, count, (n) {
                            _from = n;
                            if (_to < n) _to = min(count, n + _portion - 1);
                          })),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                      context.t('To ayah'),
                      '$_to',
                      () => _ask(context.t('To ayah'), _to, _from, count,
                          (n) => _to = n)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
            onPressed:
                _ayat.isEmpty ? null : () => Navigator.pop(context, _ayat),
            child: Text(
                '${context.t('Start')} · ${_count(context, _ayat.length)}',
                style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(height: 4),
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
    final size = min(c.ayahFontSize + 6, 44.0);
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
              Expanded(child: _Progress(total: _ayat.length, at: _at, missed: {
                for (final a in _missed) _ayat.indexOf(a),
              })),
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
                                size: size - 9,
                                height: 1.8,
                                color: scheme.onSurfaceVariant),
                            scheme.primary),
                        textDirection: TextDirection.rtl,
                      ),
                      const SizedBox(height: 12),
                    ],
                    Tile(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 230),
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                        child: open
                            ? Text.rich(
                                quranSpan(text, style, scheme.primary),
                                key: const Key('ayah'),
                                textDirection: TextDirection.rtl,
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_hint)
                                    Text('${text.split(' ').first} …',
                                        key: const Key('hint'),
                                        textDirection: TextDirection.rtl,
                                        style: style),
                                  _Covered(length: a.text.length),
                                  const SizedBox(height: 18),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.touch_app_outlined,
                                          size: 22, color: scheme.primary),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                            context.t(
                                                'Say ayah {0} by heart, then tap',
                                                [a.aya]),
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500)),
                                      ),
                                    ],
                                  ),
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
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
              onPressed: _hint ? null : () => setState(() => _hint = true),
              icon: const Icon(Icons.lightbulb_outline),
              label: Text(context.t('Show the first word')),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.replay, size: 22),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 56),
                        padding: const EdgeInsets.symmetric(horizontal: 6)),
                    onPressed: () => _answer(false),
                    label: Text(context.t('I made a mistake'),
                        textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 24),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 56),
                        padding: const EdgeInsets.symmetric(horizontal: 6)),
                    onPressed: () => _answer(true),
                    label: Text(context.t('I know it'),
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
            SizedBox.square(
              dimension: 150,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: good / _ayat.length),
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
                          : Text('$good / ${_ayat.length}',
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

/// One small field for each ayah of the round, or a line when they are many.
class _Progress extends StatelessWidget {
  const _Progress(
      {required this.total, required this.at, required this.missed});
  final int total, at;
  final Set<int> missed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (total > 20) {
      return LinearProgressIndicator(
        value: at / total,
        minHeight: 7,
        borderRadius: BorderRadius.circular(4),
        backgroundColor: scheme.surfaceContainerHighest,
      );
    }
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Container(
              height: 7,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
              decoration: BoxDecoration(
                color: i >= at
                    ? scheme.surfaceContainerHighest
                    : missed.contains(i)
                        ? const Color(0xFFC96A5B)
                        : gold,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}

/// Bars in place of the lines of a hidden ayah: longer ayat have more.
class _Covered extends StatelessWidget {
  const _Covered({required this.length});
  final int length;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    final lines = (length / 55).ceil().clamp(1, 6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: FractionallySizedBox(
              alignment: Alignment.centerRight,
              widthFactor: i == lines - 1 ? .6 : 1,
              child: Container(
                height: 18,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(9)),
              ),
            ),
          ),
      ],
    );
  }
}
