import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/app_database.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets/quran_ink.dart';
import 'adhkar_screen.dart';

/// The short adhkar of the counter, cut from Hisn al-Muslim (adhkar.json) by
/// the number of the dhikr there.
List<String> tasbihWords(List<AdhkarGroup> adhkar) {
  final all = {
    for (final g in adhkar)
      for (final d in g.items) d.id: d.parts.first.$2,
  };
  String cut(int id, int comma, {bool and = false}) {
    final s = all[id]!.split('،')[comma].split('(').first.trim();
    return and ? s.substring(2) : s; // the letter and its vowel
  }

  return [
    cut(69, 0), // subhanallah
    cut(69, 1, and: true), // alhamdulillah, without the "and" before it
    cut(69, 2, and: true), // Allahu akbar
    cut(93, 0), // la ilaha illallah
    all[91]!, // subhanallahi wa bihamdih
    all[96]!, // astaghfirullah
    all[98]!, // blessings on the Prophet
    all[92]!, // la ilaha illallah wahdah …
  ];
}

/// A counter that shows the dhikr being said. The count stays when the app is
/// closed.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  final _db = AppDatabase.instance;
  int? _count; // null while loading
  int _target = 33; // 0: no target
  int _which = 0;
  List<String> _adhkar = const [];

  @override
  void initState() {
    super.initState();
    Future.wait([_db.allSettings(), loadAdhkar().then(tasbihWords)]).then((r) {
      if (!mounted) return;
      final s = r[0] as Map<String, String>;
      setState(() {
        _adhkar = r[1] as List<String>;
        _which = (int.tryParse(s['tasbih_dhikr'] ?? '') ?? 0)
            .clamp(0, _adhkar.length - 1);
        _count = int.tryParse(s['tasbih_count'] ?? '') ?? 0;
        _target = int.tryParse(s['tasbih_target'] ?? '') ?? 33;
      });
    });
  }

  void _set(int count, {int? target, int? which}) {
    setState(() {
      _which = which ?? _which;
      _count = count;
      _target = target ?? _target;
    });
    _db.setSettings({
      'tasbih_count': '$_count',
      'tasbih_target': '$_target',
      'tasbih_dhikr': '$_which',
    });
  }

  void _tap() {
    final n = _count! + 1;
    if (_target > 0 && n % _target == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _set(n);
  }

  void _restart({int? target, int? which}) {
    final before = (_count!, _target, _which);
    _set(0, target: target, which: which);
    if (before.$1 == 0) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(context.t('The counter starts again')),
        duration: const Duration(seconds: 4),
        persist: false,
        action: SnackBarAction(
          label: context.t('Undo'),
          onPressed: () {
            if (mounted) _set(before.$1, target: before.$2, which: before.$3);
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = _count;
    if (count == null) {
      return Scaffold(appBar: AppBar(title: Text(context.t('Tasbih'))));
    }
    // The full target stays on the screen until the next tap.
    final rounds = _target == 0 ? 0 : count ~/ _target;
    final shown = _target == 0
        ? count
        : count > 0 && count % _target == 0
            ? _target
            : count % _target;
    return Scaffold(
      backgroundColor: readingPage(context),
      appBar: AppBar(title: Text(context.t('Tasbih'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(value: 33, label: Text('33')),
                  const ButtonSegment(value: 100, label: Text('100')),
                  ButtonSegment(value: 0, label: Text(context.t('No limit'))),
                ],
                selected: {_target},
                onSelectionChanged: (v) => _restart(target: v.first),
              ),
              const SizedBox(height: 10),
              // What is being said, with the one before and after it.
              Row(
                children: [
                  IconButton(
                    tooltip: context.t('Previous dhikr'),
                    onPressed:
                        _which > 0 ? () => _restart(which: _which - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 150,
                      child: Center(
                        child: SingleChildScrollView(
                          child: Text.rich(
                            dhikrSpan(
                                _adhkar[_which],
                                quranStyle(context,
                                    size: _adhkar[_which].length < 60 ? 36 : 25,
                                    height: 1.7,
                                    color: scheme.onSurface)),
                            key: const Key('tasbih'),
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.t('Next dhikr'),
                    onPressed: _which < _adhkar.length - 1
                        ? () => _restart(which: _which + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _circle(context, shown),
                          IgnorePointer(
                            child: CircularProgressIndicator(
                              value: _target == 0 ? 0 : shown / _target,
                              strokeWidth: 8,
                              color: scheme.primary,
                              backgroundColor: scheme.outlineVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                _target == 0
                    ? ''
                    : context.t('Rounds: {0} · Total: {1}', [rounds, count]),
                style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: count > 0 ? () => _set(count - 1) : null,
                      icon: const Icon(Icons.remove),
                      label: Text(context.t('One less')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: count > 0 ? _restart : null,
                      icon: const Icon(Icons.refresh),
                      label: Text(context.t('Start again')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circle(BuildContext context, int shown) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: context.t('Count'),
      child: Material(
        color: scheme.primaryContainer,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _tap,
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$shown',
                      style: TextStyle(
                          fontSize: 88,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary)),
                  if (_target > 0)
                    Text('/ $_target',
                        style: TextStyle(
                            fontSize: 20, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
