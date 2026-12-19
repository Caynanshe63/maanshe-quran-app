import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import '../models/surah.dart';
import '../ramadan.dart';
import '../wird.dart';
import 'surah_picker.dart';
import '../l10n.dart';

Future<void> showWirdGoal(BuildContext context, AppController c) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => WirdGoalSheet(controller: c),
    );

/// Choose the daily amount (ayat, pages, hizb, juz) and where to begin.
class WirdGoalSheet extends StatefulWidget {
  const WirdGoalSheet({super.key, required this.controller});
  final AppController controller;

  @override
  State<WirdGoalSheet> createState() => _WirdGoalSheetState();
}

class _WirdGoalSheetState extends State<WirdGoalSheet> {
  AppController get c => widget.controller;
  late WirdUnit _unit = c.wird.unit ?? WirdUnit.page;
  late int _count = c.wird.isSet ? c.wird.count : 2;
  late Ayah _from = c.wird.from!;
  Ayah? _to;
  int? _days; // until the whole Quran is read

  static const _first = {
    WirdUnit.ayah: 5,
    WirdUnit.page: 2,
    WirdUnit.hizb: 1,
    WirdUnit.juz: 1,
  };

  @override
  void initState() {
    super.initState();
    _preview();
  }

  int get _startId => c.wird.idOf(_from.sura, _from.aya);

  Future<void> _preview() async {
    final (u, n, s) = (_unit, _count, _startId);
    final to =
        await QuranRepository.instance.ayahById(await c.wird.endFor(u, n, s));
    final days = await c.wird.daysToEnd(u, n, s);
    if (mounted && u == _unit && n == _count && s == _startId) {
      setState(() {
        _to = to;
        _days = days;
      });
    }
  }

  /// The pages a day that finish the Quran within [days] days.
  Future<void> _finishIn(int days) async {
    final pages = await c.wird.daysToEnd(WirdUnit.page, 1, _startId);
    if (mounted) _change(unit: WirdUnit.page, count: (pages / days).ceil());
  }

  /// The pages a day that read the Quran [times] times in what is left of
  /// Ramadan, from the chosen start.
  Future<void> _ramadan(int times) async {
    final pages = await c.wird.daysToEnd(WirdUnit.page, 1, _startId) +
        (times - 1) * totalPages;
    final days = Ramadan.daysLeft(c.wird.dayAgo(0));
    if (mounted) _change(unit: WirdUnit.page, count: (pages / days).ceil());
  }

  void _change({WirdUnit? unit, int? count, Ayah? from}) {
    setState(() {
      if (unit != null && unit != _unit) {
        _unit = unit;
        _count = _first[unit]!;
      }
      if (count != null) _count = count.clamp(1, _unit.max);
      if (from != null) _from = from;
    });
    _preview();
  }

  Future<void> _pickStart(int sura, int aya) async {
    final a = await QuranRepository.instance.ayah(sura, aya);
    if (a != null && mounted) _change(from: a);
  }

  String _place(Ayah a) =>
      '${c.surah(a.sura).nameEn} ${a.sura}:${a.aya}'
      ' · ${context.t('page {0}', [a.page])}';

  Future<void> _reset() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('Reset the plan?')),
        content: Text(ctx.t(
            'The plan and your place in it are removed, and you can make a new one. Your streak and bookmarks stay.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.t('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.t('Reset'))),
        ],
      ),
    );
    if (sure != true) return;
    await c.wird.reset();
    if (mounted) Navigator.pop(context);
  }

  String _ramadanText(BuildContext context) {
    final today = c.wird.dayAgo(0);
    final day = Ramadan.dayOf(today);
    return day > 0
        ? context.t('Ramadan: {0} left', [context.lang.days(Ramadan.daysLeft(today))])
        : context.t('Ramadan in about {0}. Choose this on its first day.',
            [context.lang.days(Ramadan.daysUntil(today))]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pos = c.position;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.viewPaddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.t('Daily plan'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(context.t('How much do you want to read every day?'),
              style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          SegmentedButton<WirdUnit>(
            showSelectedIcon: false,
            segments: [
              for (final u in WirdUnit.values)
                ButtonSegment(value: u, label: Text(context.lang.unit(u))),
            ],
            selected: {_unit},
            onSelectionChanged: (v) => _change(unit: v.first),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: context.t('Less'),
                iconSize: 28,
                onPressed:
                    _count > 1 ? () => _change(count: _count - 1) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 150,
                child: Text(
                  context.lang.amount(_unit, _count),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton.filledTonal(
                tooltip: context.t('More'),
                iconSize: 28,
                onPressed: _count < _unit.max
                    ? () => _change(count: _count + 1)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(context.t('Finish the whole Quran in'),
              style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              for (final d in const [30, 60, 90])
                ActionChip(
                  label: Text(context.lang.days(d)),
                  onPressed: () => _finishIn(d),
                ),
            ],
          ),
          if (Ramadan.near(c.wird.dayAgo(0))) ...[
            const SizedBox(height: 10),
            Text(_ramadanText(context),
                style: TextStyle(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final n in const [1, 2, 3])
                  ActionChip(
                    key: Key('ramadan$n'),
                    avatar: const Icon(Icons.nightlight_round, size: 18),
                    label: Text(context.t(
                        n == 1 ? '{0} khatma' : '{0} khatmas', [n])),
                    onPressed: () => _ramadan(n),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border.symmetric(
                  horizontal: BorderSide(color: scheme.outlineVariant)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('From: {0}', [_place(_from)])),
                const SizedBox(height: 4),
                Text(context.t('To: {0}', [_to == null ? '' : _place(_to!)])),
                if (_unit == WirdUnit.page && _count >= 5) ...[
                  const SizedBox(height: 4),
                  Text(context.t('About {0} after each prayer', [
                    context.lang.amount(WirdUnit.page, (_count / 5).ceil())
                  ])),
                ],
                const SizedBox(height: 4),
                Text(
                    context.t('Whole Quran: {0}',
                        [_days == null ? '' : context.lang.days(_days!)]),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: Text(context.t('Start from a surah')),
                onPressed: () async {
                  final n = await pickSurah(context, c);
                  if (n != null) await _pickStart(n, 1);
                },
              ),
              ActionChip(
                label: Text(context.t('Start where I last read')),
                onPressed: () => _pickStart(pos.sura, pos.aya),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50)),
            onPressed: () async {
              await c.wird.setGoal(_unit, _count, startId: _startId);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(context.t('Save')),
          ),
          if (c.wird.isSet) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              icon: const Icon(Icons.restart_alt),
              label: Text(context.t('Reset plan')),
              onPressed: _reset,
            ),
          ],
        ],
      ),
    );
  }
}
