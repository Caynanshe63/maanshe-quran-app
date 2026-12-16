import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../adhkar_progress.dart';
import '../data/arabic.dart';
import '../l10n.dart';
import '../widgets/celebration.dart';
import '../widgets/quran_ink.dart';
import 'hisn_screen.dart';
import 'tasbih_screen.dart';

/// Adhkar from Hisn al-Muslim (assets/adhkar/adhkar.json, built by
/// tool/build_adhkar.py; its Quran passages are the As-Susi text).
class AdhkarGroup {
  AdhkarGroup.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        en = j['en'] as String,
        ar = j['ar'] as String,
        items = [
          for (final i in j['items'] as List)
            Dhikr.fromJson(i as Map<String, dynamic>),
        ];
  final String id;
  final String en;
  final String ar;
  final List<Dhikr> items;

  int left(Dhikr d) => AdhkarProgress.instance.left(id, d.id, d.repeat);
  int get finished => items.where((d) => left(d) == 0).length;
  bool get isDone => finished == items.length;
}

enum DhikrPart { text, note, quran }

class Dhikr {
  Dhikr.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        repeat = j['repeat'] as int,
        title = j['title'] as String,
        parts = [
          for (final p in j['parts'] as List)
            for (final e in (p as Map<String, dynamic>).entries)
              (
                switch (e.key) {
                  'q' => DhikrPart.quran,
                  'n' => DhikrPart.note,
                  _ => DhikrPart.text,
                },
                e.value as String
              ),
        ];
  final int id;
  final int repeat;

  /// Chapter name, only where a group joins several chapters.
  final String title;
  final List<(DhikrPart, String)> parts;
}

/// 'adhkar': the groups of the Adhkar page; 'hisn': the whole book.
Future<List<AdhkarGroup>> loadAdhkar([String file = 'adhkar']) async {
  final raw = await rootBundle.loadString('assets/adhkar/$file.json');
  return [
    for (final g in jsonDecode(raw) as List)
      AdhkarGroup.fromJson(g as Map<String, dynamic>),
  ];
}

Future<void> openAdhkar(BuildContext context, AdhkarGroup g) async {
  // Morning and evening are said once a day and stay finished; the others
  // (after the prayer, …) begin again when opened again.
  if (g.isDone && g.id != 'morning' && g.id != 'evening') {
    AdhkarProgress.instance.restart(g.id);
  }
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => DhikrReader(group: g)));
}

const _icons = {
  'morning': Icons.wb_sunny_outlined,
  'evening': Icons.nights_stay_outlined,
  'after_salah': Icons.mosque_outlined,
  'sleep': Icons.bedtime_outlined,
  'waking': Icons.alarm,
  'wudu': Icons.water_drop_outlined,
  'home': Icons.home_outlined,
  'masjid': Icons.volume_up_outlined,
  'istikhara': Icons.alt_route,
  'food': Icons.restaurant,
  'travel': Icons.directions_car_outlined,
  'worry': Icons.favorite_border,
  'money': Icons.account_balance_wallet_outlined,
  'sick': Icons.healing_outlined,
};

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  final _groups = loadAdhkar();

  @override
  void initState() {
    super.initState();
    AdhkarProgress.instance.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AdhkarProgress.instance, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Adhkar'))),
      body: FutureBuilder<List<AdhkarGroup>>(
        future: _groups,
        builder: (context, snap) {
          final groups = snap.data;
          if (groups == null) return const SizedBox.shrink();
          void open(AdhkarGroup g) => openAdhkar(context, g);
          Widget big(AdhkarGroup g) => Expanded(
                child: Material(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => open(g),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(_icons[g.id],
                                color: scheme.primary, size: 32),
                            const Spacer(),
                            if (g.isDone)
                              Icon(Icons.check_circle, color: scheme.primary)
                            else if (g.finished > 0)
                              Text('${g.finished} / ${g.items.length}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary)),
                          ]),
                          const SizedBox(height: 12),
                          Text(context.lang.adhkarGroup(g.id, g.en),
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w700)),
                          Text(g.ar,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                  fontSize: 18,
                                  color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                big(groups[0]),
                const SizedBox(width: 12),
                big(groups[1]),
              ]),
              const SizedBox(height: 12),
              Material(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  iconColor: scheme.onPrimary,
                  textColor: scheme.onPrimary,
                  leading: const Icon(Icons.shield_outlined, size: 30),
                  title: Text(context.t('Hisn al-Muslim'),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  subtitle: Text(context.t('The whole book, 132 chapters')),
                  trailing: const Text('حصن المسلم',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 20)),
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HisnScreen())),
                ),
              ),
              const SizedBox(height: 4),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: Icon(Icons.touch_app_outlined, color: scheme.primary),
                title: Text(context.t('Tasbih'),
                    style: const TextStyle(fontWeight: FontWeight.w500)),
                trailing: Icon(Icons.chevron_right, color: scheme.primary),
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TasbihScreen())),
              ),
              Divider(height: 1, color: scheme.outlineVariant),
              for (final g in groups.skip(2)) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(_icons[g.id], color: scheme.primary),
                  title: Text(context.lang.adhkarGroup(g.id, g.en),
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  trailing: Text(g.ar,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 20, color: scheme.primary)),
                  onTap: () => open(g),
                ),
                Divider(height: 1, color: scheme.outlineVariant),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// One group, one dhikr at a time: when it has been said as often as it
/// should, the next one comes, and after the last one a celebration.
class DhikrReader extends StatefulWidget {
  const DhikrReader({super.key, required this.group});
  final AdhkarGroup group;

  @override
  State<DhikrReader> createState() => _DhikrReaderState();
}

class _DhikrReaderState extends State<DhikrReader> {
  final _progress = AdhkarProgress.instance;
  AdhkarGroup get _group => widget.group;
  List<Dhikr> get _items => _group.items;

  late int _at = _unfinished(0) ?? 0;
  late final _pager = PageController(initialPage: _at);
  bool _moving = false; // between the last count and the next dhikr

  @override
  void initState() {
    super.initState();
    _progress.load().then((_) {
      if (!mounted || _at != 0) return;
      final first = _unfinished(0) ?? 0;
      if (first != 0) _pager.jumpToPage(first);
    });
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  /// The next dhikr still to be said, from [start] on and then from the top.
  int? _unfinished(int start) {
    for (var k = 0; k < _items.length; k++) {
      final i = (start + k) % _items.length;
      if (_group.left(_items[i]) > 0) return i;
    }
    return null;
  }

  Future<void> _show(int i) => _pager.animateToPage(i,
      duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

  Future<void> _count() async {
    if (_moving) return;
    final d = _items[_at];
    if (_group.left(d) == 0) return _next();
    HapticFeedback.selectionClick();
    await _progress.count(_group.id, d.id, d.repeat);
    if (!mounted || _group.left(d) > 0) return;
    _moving = true;
    // The check mark is seen for a moment.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _moving = false;
    if (mounted) await _next();
  }

  Future<void> _next() async {
    final i = _unfinished(_at);
    if (i != null) return _show(i);
    final again = await celebrateAdhkar(
        context, context.lang.adhkarGroup(_group.id, _group.en));
    if (!mounted) return;
    if (!again) return Navigator.of(context).pop();
    await _restart();
  }

  Future<void> _restart() async {
    await _progress.restart(_group.id);
    if (mounted) _pager.jumpToPage(0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.lang.adhkarGroup(_group.id, _group.en)),
        actions: [
          IconButton(
            tooltip: context.t('Start again'),
            icon: const Icon(Icons.refresh),
            onPressed: _restart,
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _progress,
          builder: (context, _) {
            final d = _items[_at], left = _group.left(d);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: _group.finished / _items.length,
                            minHeight: 6,
                            backgroundColor: scheme.surfaceContainerHighest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text('${_at + 1} / ${_items.length}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pager,
                    itemCount: _items.length,
                    onPageChanged: (i) => setState(() => _at = i),
                    itemBuilder: (context, i) => _DhikrPage(
                      dhikr: _items[i],
                      // A short one said many times is counted anywhere.
                      onTap: _items[i].repeat > 1 && i == _at ? _count : null,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: context.t('Previous dhikr'),
                        iconSize: 32,
                        onPressed: _at > 0 ? () => _show(_at - 1) : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            _CountButton(left: left, dhikr: d, onTap: _count),
                            const SizedBox(height: 6),
                            Text(
                              d.repeat == 1
                                  ? context.t('Once')
                                  : context.t('{0} times', [d.repeat]),
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: context.t('Next dhikr'),
                        iconSize: 32,
                        onPressed: _at < _items.length - 1
                            ? () => _show(_at + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The times left, inside a ring that fills up.
class _CountButton extends StatelessWidget {
  const _CountButton(
      {required this.left, required this.dhikr, required this.onTap});
  final int left;
  final Dhikr dhikr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: context.t('Count'),
      child: SizedBox.square(
        dimension: 92,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: 1 - left / dhikr.repeat,
              strokeWidth: 5,
              backgroundColor: scheme.outlineVariant,
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Material(
                key: const Key('count'),
                color: scheme.primary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Center(
                    child: left == 0 || dhikr.repeat == 1
                        ? Icon(Icons.check, size: 36, color: scheme.onPrimary)
                        : Text('$left',
                            style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimary)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The words of one dhikr, in the middle of the screen; long ones scroll.
class _DhikrPage extends StatelessWidget {
  const _DhikrPage({required this.dhikr, required this.onTap});
  final Dhikr dhikr;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final words = dhikr.parts
        .where((p) => p.$1 != DhikrPart.note)
        .fold<int>(0, (n, p) => n + p.$2.length);
    final size = words < 90 ? 34.0 : 27.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                minWidth: double.infinity,
                minHeight: math.max(0, box.maxHeight - 24)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (dhikr.title.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text.rich(
                        dhikrSpan(
                            dhikr.title,
                            quranStyle(context,
                                size: 19, color: scheme.primary)),
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl),
                  ),
                for (final (kind, text) in dhikr.parts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text.rich(
                      switch (kind) {
                        DhikrPart.quran => TextSpan(
                            text: showWasl(text),
                            style: quranStyle(context,
                                size: size,
                                height: 1.95,
                                color: scheme.onSurface)),
                        DhikrPart.text => dhikrSpan(
                            text,
                            quranStyle(context,
                                size: size,
                                height: 1.95,
                                color: scheme.onSurface)),
                        DhikrPart.note => dhikrSpan(
                            text,
                            quranStyle(context,
                                size: 18,
                                height: 1.7,
                                color: scheme.onSurfaceVariant)),
                      },
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
