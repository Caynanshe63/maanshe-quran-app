import 'package:flutter/material.dart';

import '../l10n.dart';
import '../main.dart';
import '../place.dart';
import '../prayer_notices.dart';
import '../prayer_place.dart';
import '../prayer_times.dart';
import '../salah.dart';
import '../widgets/tile.dart';
import 'reader_common.dart';

Future<void> openSalah(BuildContext context, {int daysAgo = 0}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.salah),
        builder: (_) => SalahScreen(daysAgo: daysAgo)));

/// The time of [p] has come. Without a city every prayer can be marked.
bool hasBegun(DateTime day, Prayer p, DateTime now) {
  final place = PrayerPlace.instance;
  final at = place.city == null ? null : place.times(day)?[p];
  return at == null || !at.isAfter(now);
}

/// The five prayers of a day, and those that are still to be made up.
class SalahScreen extends StatefulWidget {
  const SalahScreen({super.key, this.daysAgo = 0, this.now = DateTime.now});
  final int daysAgo;
  final DateTime Function() now;

  @override
  State<SalahScreen> createState() => _SalahScreenState();
}

class _SalahScreenState extends State<SalahScreen> {
  static const _back = 30; // days that can still be marked
  final _salah = Salah.instance;
  late int _ago = widget.daysAgo;

  @override
  void initState() {
    super.initState();
    _salah.loadOnce();
    if (!PrayerPlace.instance.loaded) PrayerPlace.instance.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('Prayers'))),
        body: ListenableBuilder(
          listenable: Listenable.merge([_salah, PrayerPlace.instance]),
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              Tile(child: _day(context)),
              const SizedBox(height: 12),
              Tile(child: _owed(context)),
            ],
          ),
        ),
      );

  Widget _day(BuildContext context) {
    final now = widget.now();
    final day = DateTime(now.year, now.month, now.day - _ago);
    final muted = TextStyle(
        fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: context.t('Day before'),
                onPressed: _ago < _back ? () => setState(() => _ago++) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                        _ago == 0
                            ? context.t('Today')
                            : _ago == 1
                                ? context.t('Yesterday')
                                : context.lang.date(day),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    Text(
                        [
                          if (_ago < 2) context.lang.date(day),
                          '${_salah.prayedOn(day)} / 5',
                        ].join(' · '),
                        key: const Key('prayed'),
                        style: muted),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.t('Day after'),
                onPressed: _ago > 0 ? () => setState(() => _ago--) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        for (final p in fivePrayers) _prayer(context, day, p, now),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _prayer(BuildContext context, DateTime day, Prayer p, DateTime now) {
    final scheme = Theme.of(context).colorScheme;
    final place = PrayerPlace.instance;
    final at = place.city == null ? null : place.times(day)?[p];
    final begun = hasBegun(day, p, now);
    final mark = _salah.of(day, p);
    void set(SalahMark m) => _salah.mark(day, p, mark == m ? null : m);
    final prayed = mark == SalahMark.prayed, missed = mark == SalahMark.missed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(context.t(prayerName(p)),
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    color: begun ? null : scheme.onSurfaceVariant)),
          ),
          if (at != null)
            Text(prayerClock(at),
                style:
                    TextStyle(fontSize: 15, color: scheme.onSurfaceVariant)),
          const SizedBox(width: 10),
          TextButton(
            key: Key('missed ${p.name}'),
            style: TextButton.styleFrom(
                minimumSize: const Size(64, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                backgroundColor:
                    missed ? scheme.surfaceContainerHighest : null,
                foregroundColor:
                    missed ? scheme.onSurface : scheme.onSurfaceVariant),
            onPressed: begun ? () => set(SalahMark.missed) : null,
            child: Text(context.t('Missed')),
          ),
          const SizedBox(width: 4),
          IconButton(
            key: Key('prayed ${p.name}'),
            tooltip: context.t('Prayed'),
            onPressed: begun ? () => set(SalahMark.prayed) : null,
            iconSize: 34,
            padding: const EdgeInsets.all(5),
            color: prayed ? gold : scheme.onSurfaceVariant,
            icon: Icon(
                prayed ? Icons.check_circle : Icons.radio_button_unchecked),
          ),
        ],
      ),
    );
  }

  Widget _owed(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(
        fontSize: 14, height: 1.4, color: scheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.t('To make up'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text('${_salah.owedTotal}',
                    key: const Key('owed'),
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 2, bottom: 6),
            child: Text(
                context.t(
                    'Tap + for each prayer you missed, or tap the number to write it. When you have prayed one, tap “I made one up”.'),
                style: muted),
          ),
          for (final p in fivePrayers)
            Row(
              children: [
                Expanded(
                  child: Text(context.t(prayerName(p)),
                      style: const TextStyle(fontSize: 16)),
                ),
                if (_salah.owed(p) > 0)
                  FilledButton(
                    key: Key('made up ${p.name}'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 12)),
                    onPressed: () => _salah.setOwed(p, _salah.owed(p) - 1),
                    child: Text(context.t('I made one up')),
                  ),
                TextButton(
                  key: Key('owed ${p.name}'),
                  style: TextButton.styleFrom(
                      minimumSize: const Size(60, 44),
                      foregroundColor: scheme.onSurface),
                  onPressed: () async {
                    final n = await askNumber(context,
                        title: context.t('To make up'),
                        initial: _salah.owed(p),
                        min: 0,
                        max: Salah.most);
                    if (n != null) _salah.setOwed(p, n);
                  },
                  child: Text('${_salah.owed(p)}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  tooltip: context.t('One more'),
                  onPressed: () => _salah.setOwed(p, _salah.owed(p) + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
