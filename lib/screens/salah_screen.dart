import 'package:flutter/material.dart';

import '../l10n.dart';
import '../main.dart';
import '../place.dart';
import '../prayer_notices.dart';
import '../prayer_place.dart';
import '../prayer_times.dart';
import '../salah.dart';
import '../widgets/tile.dart';

Future<void> openSalah(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.salah),
        builder: (_) => const SalahScreen()));

/// The time of [p] has come. Without a city every prayer can be marked.
bool hasBegun(DateTime day, Prayer p, DateTime now) {
  final place = PrayerPlace.instance;
  final at = place.city == null ? null : place.times(day)?[p];
  return at == null || !at.isAfter(now);
}

/// The five prayers of a day, to be marked when they are prayed.
class SalahScreen extends StatefulWidget {
  const SalahScreen({super.key, this.now = DateTime.now});
  final DateTime Function() now;

  @override
  State<SalahScreen> createState() => _SalahScreenState();
}

class _SalahScreenState extends State<SalahScreen> {
  static const _back = 30; // days that can still be marked
  final _salah = Salah.instance;
  int _ago = 0;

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

  /// The whole line is the button.
  Widget _prayer(BuildContext context, DateTime day, Prayer p, DateTime now) {
    final scheme = Theme.of(context).colorScheme;
    final place = PrayerPlace.instance;
    final at = place.city == null ? null : place.times(day)?[p];
    final begun = hasBegun(day, p, now);
    final prayed = _salah.prayed(day, p);
    return Semantics(
      button: true,
      checked: prayed,
      child: InkWell(
        key: Key('prayed ${p.name}'),
        onTap: begun ? () => _salah.toggle(day, p) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(context.t(prayerName(p)),
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: begun ? null : scheme.onSurfaceVariant)),
              ),
              if (at != null)
                Text(prayerSpan(place, p, at),
                    style: TextStyle(
                        fontSize: 16, color: scheme.onSurfaceVariant)),
              const SizedBox(width: 18),
              Icon(prayed ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 34,
                  color: prayed
                      ? accent(context)
                      : scheme.onSurfaceVariant
                          .withValues(alpha: begun ? 1 : .35)),
            ],
          ),
        ),
      ),
    );
  }
}
