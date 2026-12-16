import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../cities.dart';
import '../l10n.dart';
import '../platform/my_place.dart';
import '../prayer_place.dart';
import '../prayer_times.dart';

String _name(BuildContext context, Prayer p) => context.t(switch (p) {
      Prayer.fajr => 'Fajr',
      Prayer.sunrise => 'Sunrise',
      Prayer.dhuhr => 'Dhuhr',
      Prayer.asr => 'Asr',
      Prayer.maghrib => 'Maghrib',
      Prayer.isha => 'Isha',
    });

/// "5:07", on the clock of the phone.
String _clock(DateTime t) =>
    '${(t.hour + 11) % 12 + 1}:${'${t.minute}'.padLeft(2, '0')}';

/// The next prayer and the times of today.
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
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: ListenableBuilder(
              listenable: _place, builder: (context, _) => _content(context)),
        ),
      );

  Widget _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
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
                Icon(Icons.place_outlined, size: 17, color: scheme.primary),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(_place.city!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: scheme.primary)),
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
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: scheme.primary),
        ],
      );
    }
    final (prayer, at) = next;
    final left = (at.difference(now).inSeconds / 60).ceil();
    final today = at.day == now.day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('${_name(context, prayer)} ${_clock(at)}',
                key: const Key('next prayer'),
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  left < 60
                      ? context.t('in {0} min', [left])
                      : context.t('in {0} h {1} min', [left ~/ 60, left % 60]),
                  style: muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final p in Prayer.values)
              Expanded(
                  child: _time(context, p, times[p]!, p == prayer && today)),
          ],
        ),
      ],
    );
  }

  Widget _time(BuildContext context, Prayer p, DateTime at, bool next) {
    final scheme = Theme.of(context).colorScheme;
    final color = next
        ? scheme.onPrimary
        : p == Prayer.sunrise // not a prayer
            ? scheme.onSurfaceVariant
            : scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: next ? scheme.primary : null,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        children: [
          Text(_name(context, p),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(fontSize: 12, color: color)),
          const SizedBox(height: 2),
          Text(_clock(at),
              style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      p == Prayer.sunrise ? FontWeight.w400 : FontWeight.w700,
                  color: color)),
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
        const SizedBox(height: 18),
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
