import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../cities.dart';
import '../l10n.dart';
import '../main.dart';
import '../platform/my_place.dart';
import '../prayer_notices.dart';
import '../prayer_place.dart';
import '../prayer_times.dart';
import '../salah.dart';
import '../screens/qibla_screen.dart';
import '../screens/salah_screen.dart';

String _name(BuildContext context, Prayer p) => context.t(prayerName(p));

/// The next prayer and the times of today, on the colour of the top bar.
class PrayerCard extends StatefulWidget {
  const PrayerCard({super.key, this.now = DateTime.now});
  final DateTime Function() now;

  @override
  State<PrayerCard> createState() => _PrayerCardState();
}

class _PrayerCardState extends State<PrayerCard> {
  final _place = PrayerPlace.instance;
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    if (!_place.loaded) _place.load();
    Salah.instance.loadOnce();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => showPrayerPlace(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: ListenableBuilder(
              listenable: Listenable.merge([_place, Salah.instance]),
              builder: (context, _) => _content(context)),
        ),
      );

  Widget _content(BuildContext context) {
    final muted = TextStyle(fontSize: 14, color: onBarSoft(context));
    final now = widget.now();
    final times = _place.city == null ? null : _place.times(now);
    final next = _place.city == null ? null : _place.next(now);
    final title = Row(
      children: [
        Text(context.t('Prayer times'), style: muted),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_place.city != null) ...[
                Icon(Icons.place_outlined, size: 17, color: accent(context)),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(_place.city!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: accent(context))),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    if (times == null || next == null) {
      return Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: tileColor(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.schedule_rounded,
                size: 24, color: accent(context)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 2),
                Text(
                    context.t(_place.city == null
                        ? 'Choose your city'
                        : 'No times for this place today'),
                    style: TextStyle(
                        fontSize: 18,
                        color: onBar(context),
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: accent(context)),
        ],
      );
    }
    final (prayer, at) = next;
    // Between the adhan and the iqama: how long until the iqama.
    final called = !at.isAfter(now);
    final until = called ? _place.iqama(prayer, at)! : at;
    final left = (until.difference(now).inSeconds / 60).ceil();
    final today = at.day == now.day;
    final wait = left < 60
        ? context.t('in {0} min', [left])
        : context.t('in {0} h {1} min', [left ~/ 60, left % 60]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        const SizedBox(height: 4),
        // the adhan and the iqama: "Dhuhr 11:57 – 12:11"
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
              '${_name(context, prayer)} ${prayerSpan(_place, prayer, at)}',
              key: const Key('next prayer'),
              maxLines: 1,
              style: TextStyle(
                  fontSize: 30,
                  color: onBar(context),
                  fontWeight: FontWeight.w700)),
        ),
        Text(context.t(called ? 'Iqama {0}' : 'Adhan {0}', [wait]),
            key: const Key('until'), style: muted),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final p in Prayer.values)
              Expanded(
                  child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: p == Prayer.sunrise
                          ? null
                          : () => _mark(context, p, now),
                      child: _time(
                          context, p, times[p]!, p == prayer && today, now))),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(
                      color: onBarSoft(context).withValues(alpha: .3)))),
          child: Row(
            children: [
              _way(context, Icons.explore_outlined, context.t('Qibla'), '',
                  () => openQibla(context)),
              const SizedBox(width: 16),
              _way(
                  context,
                  Icons.check_circle_outline,
                  context.t('Prayers'),
                  '${Salah.instance.prayedOn(DateTime(now.year, now.month, now.day))} / 5',
                  () => openSalah(context),
                  key: const Key('wayPrayers')),
            ],
          ),
        ),
      ],
    );
  }

  /// Half of the last line: a way to another screen.
  Widget _way(BuildContext context, IconData icon, String name, String note,
          VoidCallback onTap, {Key? key}) =>
      Expanded(
        child: InkWell(
          key: key,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Icon(icon, size: 20, color: accent(context)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: onBar(context))),
                ),
                Text(note,
                    style:
                        TextStyle(fontSize: 14, color: onBarSoft(context))),
                Icon(Icons.chevron_right, color: accent(context)),
              ],
            ),
          ),
        ),
      );

  /// A touch on a time marks the prayer; another takes the mark away.
  void _mark(BuildContext context, Prayer p, DateTime now) {
    if (!hasBegun(now, p, now)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(context.t(
                'The time of {0} has not come yet', [_name(context, p)])),
            duration: const Duration(seconds: 2)));
      return;
    }
    Salah.instance.toggle(now, p);
  }

  /// Below a time: a ring to be touched, or the mark that it was prayed.
  /// Nothing before the time has come.
  Widget _sign(Prayer p, DateTime at, DateTime now, {required bool onGoldCard}) => SizedBox(
        height: 22,
        child: p == Prayer.sunrise || at.isAfter(now)
            ? null
            : Salah.instance.prayed(now, p)
                ? Icon(Icons.check_circle,
                    size: 20, color: onGoldCard ? onGold : accent(context))
                : Icon(Icons.radio_button_unchecked,
                    size: 20, color: onGoldCard ? onGold : onBarSoft(context)),
      );

  Widget _time(
      BuildContext context, Prayer p, DateTime at, bool next, DateTime now) {
    final color = next
        ? onGold
        : p == Prayer.sunrise // not a prayer
            ? onBarSoft(context)
            : onBar(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: next ? gold : null,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        children: [
          Text(_name(context, p),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(fontSize: 12, color: color)),
          const SizedBox(height: 2),
          Text(prayerClock(at),
              style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      p == Prayer.sunrise ? FontWeight.w400 : FontWeight.w700,
                  color: color)),
          SizedBox(
            height: 17,
            child: switch (_place.iqama(p, at)) {
              final iqama? => Text(prayerClock(iqama),
                  key: Key('iqama ${p.name}'),
                  style: TextStyle(
                      fontSize: 12.5,
                      color: next ? onGold : onBarSoft(context))),
              null => null,
            },
          ),
          const SizedBox(height: 3),
          _sign(p, at, now, onGoldCard: next),
        ],
      ),
    );
  }
}

Future<void> showPrayerPlace(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _PlaceSheet(),
    );

/// The adhan and the iqama of each prayer as they are at the user's mosque.
Future<void> showMosqueTimes(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _MosqueSheet(),
    );

class _MosqueSheet extends StatelessWidget {
  const _MosqueSheet();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final place = PrayerPlace.instance;

    /// A time between − and +.
    Widget time(String key, String text, VoidCallback? less,
            VoidCallback? more) =>
        Expanded(
          child: Row(
            children: [
              IconButton(
                key: Key('less $key'),
                tooltip: context.t('Less'),
                onPressed: less,
                icon: const Icon(Icons.remove_circle_outline, size: 26),
              ),
              Expanded(
                child: Text(text,
                    key: Key('time $key'),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                key: Key('more $key'),
                tooltip: context.t('More'),
                onPressed: more,
                icon: const Icon(Icons.add_circle_outline, size: 26),
              ),
            ],
          ),
        );

    return ListenableBuilder(
      listenable: place,
      builder: (context, _) {
        final times = place.city == null ? null : place.times(DateTime.now());
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              12, 0, 12, 20 + MediaQuery.viewPaddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('Adhan and iqama'),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                        context.t(times == null
                            ? 'Choose your city first.'
                            : 'Make the times those of your mosque. Each day follows it.'),
                        style: muted),
                  ],
                ),
              ),
              if (times != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (final name in ['Adhan', 'Iqama'])
                      Expanded(
                          child: Text(context.t(name),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: accent(context)))),
                  ],
                ),
                for (final p in fivePrayers)
                  _row(context, place, p, times[p]!, time, muted),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _row(
      BuildContext context,
      PrayerPlace place,
      Prayer p,
      DateTime adhan,
      Widget Function(String, String, VoidCallback?, VoidCallback?) time,
      TextStyle muted) {
    final off = place.shift[p] ?? 0, wait = place.wait[p]!;
    final iqama = place.iqama(p, adhan);
    VoidCallback? shift(int by) => (off + by).abs() > PrayerPlace.maxShift
        ? null
        : () => place.setShift(p, off + by);
    VoidCallback? waiting(int by) =>
        wait + by < 0 || wait + by > PrayerPlace.maxWait
            ? null
            : () => place.setWait(p, wait + by);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
            height: 13,
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: .6)),
        Text(
            off == 0
                ? _name(context, p)
                : '${_name(context, p)} (${off > 0 ? '+' : '−'}${off.abs()})',
            textAlign: TextAlign.center,
            style: muted),
        Row(
          children: [
            time('adhan ${p.name}', prayerClock(adhan), shift(-1), shift(1)),
            time('iqama ${p.name}', iqama == null ? '—' : prayerClock(iqama),
                waiting(-1), waiting(1)),
          ],
        ),
      ],
    );
  }
}

/// The city, found by name or by the phone, and the way of calculation.
class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet();

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  static List<City> _all = const [];
  final _place = PrayerPlace.instance;
  String _query = '';
  bool _asking = false, _failed = false;

  @override
  void initState() {
    super.initState();
    if (!_place.loaded) _place.load();
    if (_all.isNotEmpty) return;
    rootBundle.loadString('assets/prayer/cities.txt', cache: false).then((s) {
      _all = parseCities(s);
      if (mounted) setState(() {});
    });
  }

  Future<void> _find() async {
    setState(() => _asking = true);
    final at = await findPlace();
    if (!mounted) return;
    if (at != null && _all.isNotEmpty) {
      await _place.choose(nearestCity(_all, at.$1, at.$2), at: at);
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() {
      _asking = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final found = findCities(_all, _query);
    // Tall, so the keyboard never covers the field.
    return Container(
      height: MediaQuery.sizeOf(context).height * .88,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListenableBuilder(
        listenable: _place,
        builder: (context, _) => ListView(
          padding: EdgeInsets.fromLTRB(
              20, 0, 20, 20 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(context.t('Prayer times'),
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            TextField(
              onChanged: (q) => setState(() => _query = q),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: _place.city ?? context.t('Choose your city'),
              ),
            ),
            for (final c in found)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(c.name),
                subtitle: Text(c.country),
                onTap: () {
                  _place.choose(c);
                  Navigator.pop(context);
                },
              ),
            if (_query.trim().length >= 2 && found.isEmpty && _all.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                    context.t('Not found. Choose the nearest big town.'),
                    style: muted),
              ),
            if (_query.trim().length < 2) ..._rest(context, muted),
          ],
        ),
      ),
    );
  }

  List<Widget> _rest(BuildContext context, TextStyle muted) => [
        if (canFindPlace) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _asking ? null : _find,
            icon: const Icon(Icons.my_location, size: 20),
            label: Text(context.t('Use my location')),
          ),
          if (_failed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  context.t(
                      'The phone did not give the location. Search your city above.'),
                  style: muted),
            ),
        ],
        const SizedBox(height: 10),
        ListTile(
          key: const Key('toMosque'),
          contentPadding: EdgeInsets.zero,
          title: Text(context.t('Adhan and iqama')),
          subtitle: Text(context.t('As at your mosque')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showMosqueTimes(context),
        ),
        const SizedBox(height: 8),
        Text(context.t('Way of calculation'), style: muted),
        RadioGroup<PrayerMethod>(
          groupValue: _place.method,
          onChanged: (m) => _place.change(method: m),
          child: Column(
            children: [
              for (final m in PrayerMethod.values)
                RadioListTile<PrayerMethod>(
                  value: m,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(m.label, style: const TextStyle(fontSize: 15)),
                ),
            ],
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.t('Later Asr (Hanafi)')),
          value: _place.hanafi,
          onChanged: (on) => _place.change(hanafi: on),
        ),
        const SizedBox(height: 4),
        Text(
            context.t(
                'Worked out on the phone, without internet. Your mosque may differ by some minutes.'),
            style: muted),
      ];
}
