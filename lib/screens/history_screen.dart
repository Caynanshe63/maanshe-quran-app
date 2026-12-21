import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../place.dart';
import '../widgets/tile.dart';
import 'reader_common.dart';

Future<void> openHistory(BuildContext context, AppController c) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.history),
        builder: (_) => HistoryScreen(controller: c)));

/// A month as in a calendar, with the days on which the plan was finished, and
/// what was read on the chosen day.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  AppController get c => widget.controller;
  late final _today = c.wird.dayAgo(0);
  late DateTime _month = DateTime(_today.year, _today.month);
  late DateTime _day = _today;

  void _go(int months) => setState(() {
        _month = DateTime(_month.year, _month.month + months);
        _day = _isThisMonth ? _today : _month;
      });

  bool get _isThisMonth =>
      _month.year == _today.year && _month.month == _today.month;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Reading history'))),
      body: ListenableBuilder(
        listenable: c.wird,
        builder: (context, _) => ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Tile(child: _JuzMap(controller: c)),
            const SizedBox(height: 12),
            Tile(child: _calendar(context)),
            const SizedBox(height: 12),
            Tile(child: _DayParts(controller: c, day: _day)),
            const SizedBox(height: 12),
            Tile(
              child: ListTile(
                key: const Key('best'),
                title: Text(
                    context.t('Best streak: {0}', [c.wird.bestStreak]),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(context.t('Days completed: {0} · Khatmas: {1}',
                    [c.wird.daysTotal, c.wird.khatmas])),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final w = c.wird;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final first = w.firstDay ?? _today;
    final before = DateTime(first.year, first.month).isBefore(_month);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final blank = (_month.weekday + 1) % 7; // the week begins on Saturday
    var read = 0, ayat = 0;
    for (var d = 1; d <= days; d++) {
      final day = DateTime(_month.year, _month.month, d);
      if (w.doneOn(day)) read++;
      for (final (from, to) in w.partsOn(day)) {
        ayat += to - from + 1;
      }
    }
    final cells = (blank + days + 6) ~/ 7 * 7;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: context.t('Previous month'),
                onPressed: before ? () => _go(-1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(context.lang.month(_month),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: context.t('Next month'),
                onPressed: _isThisMonth ? null : () => _go(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Text(
              [
                context.lang.days(read),
                if (ayat > 0) context.t('{0} ayat', [ayat]),
              ].join(' · '),
              key: const Key('month'),
              style: muted),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final d in const [5, 6, 0, 1, 2, 3, 4])
                Expanded(
                    child: Text(context.lang.weekdays[d],
                        textAlign: TextAlign.center, style: muted)),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < cells; i += 7)
            Row(
              children: [
                for (var j = i; j < i + 7; j++)
                  Expanded(
                    child: j < blank || j >= blank + days
                        ? const SizedBox(height: 46)
                        : _cell(context,
                            DateTime(_month.year, _month.month, j - blank + 1)),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, DateTime day) {
    final scheme = Theme.of(context).colorScheme;
    final done = c.wird.doneOn(day);
    final chosen = day == _day;
    final future = day.isAfter(_today);
    return Semantics(
      button: !future,
      selected: chosen,
      child: InkResponse(
        key: Key('day ${day.day}'),
        radius: 24,
        onTap: future ? null : () => setState(() => _day = day),
        child: SizedBox(
          height: 46,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? gold : null,
                border: chosen
                    ? Border.all(color: scheme.onSurface, width: 2.5)
                    : null,
              ),
              child: Text('${day.day}',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: done || day == _today
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: done
                          ? onGold
                          : future
                              ? scheme.onSurfaceVariant.withValues(alpha: .5)
                              : scheme.onSurface)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 30 juz of this reading of the whole Quran: gold when read.
class _JuzMap extends StatelessWidget {
  const _JuzMap({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final w = controller.wird;
    final read = w.juzRead();
    final done = read.where((r) => r >= 1).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.t('Khatma {0}', [w.khatmas + 1]),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              Text(context.t('{0} / 30 juz', [done]),
                  key: const Key('juzDone'),
                  style: TextStyle(
                      fontSize: 14, color: scheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 6,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (var j = 0; j < 30; j++)
                Stack(
                  fit: StackFit.expand,
                  children: [
                    if (read[j] >= 1)
                      const DecoratedBox(
                          decoration: BoxDecoration(
                              color: gold, shape: BoxShape.circle))
                    else
                      CircularProgressIndicator(
                        value: read[j],
                        strokeWidth: 3,
                        color: accent(context),
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    Center(
                      child: Text('${j + 1}',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: read[j] >= 1
                                  ? onGold
                                  : read[j] > 0
                                      ? scheme.onSurface
                                      : scheme.onSurfaceVariant)),
                    ),
                  ],
                ),
            ],
          ),
          if (!w.isSet) ...[
            const SizedBox(height: 10),
            Text(context.t('Set a daily plan and the juz fill up as you read.'),
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

typedef _Part = ({Ayah from, Ayah to, int lastPage, int ayat});

/// What was finished on one day; a tap opens it.
class _DayParts extends StatefulWidget {
  const _DayParts({required this.controller, required this.day});
  final AppController controller;
  final DateTime day;

  @override
  State<_DayParts> createState() => _DayPartsState();
}

class _DayPartsState extends State<_DayParts> {
  List<_Part> _parts = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_DayParts old) {
    super.didUpdateWidget(old);
    _load();
  }

  Future<void> _load() async {
    final day = widget.day, q = QuranRepository.instance;
    final parts = <_Part>[
      for (final (from, to) in widget.controller.wird.partsOn(day))
        (
          from: await q.ayahById(from),
          to: await q.ayahById(to),
          lastPage: await q.pageEnd(to),
          ayat: to - from + 1,
        ),
    ];
    if (mounted && widget.day == day) setState(() => _parts = parts);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final done = c.wird.doneOn(widget.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Text(context.lang.date(widget.day),
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        if (!done || _parts.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text(
                context.t(done
                    ? 'The plan was finished'
                    : 'The plan was not finished on this day'),
                style: muted),
          )
        else
          for (final p in _parts)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(ayahRange(c, p.from, p.to),
                  style: const TextStyle(fontWeight: FontWeight.w500)),
              subtitle: Text(
                  '${p.from.page == p.lastPage ? context.t('page {0}', [p.lastPage]) : context.t('pages {0}–{1}', [p.from.page, p.lastPage])}'
                  ' · ${context.t(p.ayat == 1 ? '{0} ayah' : '{0} ayat', [p.ayat])}',
                  style: muted),
              trailing: Icon(Icons.chevron_right, color: scheme.primary),
              onTap: () =>
                  openReader(context, c, sura: p.from.sura, aya: p.from.aya),
            ),
        const SizedBox(height: 14),
      ],
    );
  }
}
