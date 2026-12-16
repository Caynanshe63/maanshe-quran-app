import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/app_database.dart';
import '../l10n.dart';

/// A counter for any dhikr. The count stays when the app is closed.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  final _db = AppDatabase.instance;
  int? _count; // null while loading
  int _target = 33; // 0: no target

  @override
  void initState() {
    super.initState();
    _db.allSettings().then((s) {
      if (!mounted) return;
      setState(() {
        _count = int.tryParse(s['tasbih_count'] ?? '') ?? 0;
        _target = int.tryParse(s['tasbih_target'] ?? '') ?? 33;
      });
    });
  }

  void _set(int count, {int? target}) {
    setState(() {
      _count = count;
      _target = target ?? _target;
    });
    _db.setSettings({'tasbih_count': '$_count', 'tasbih_target': '$_target'});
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

  void _restart({int? target}) {
    final before = (_count!, _target);
    _set(0, target: target);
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
            if (mounted) _set(before.$1, target: before.$2);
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
