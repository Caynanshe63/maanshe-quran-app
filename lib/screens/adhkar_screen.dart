import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../adhkar_progress.dart';
import '../data/arabic.dart';
import '../dhikr_bookmarks.dart';
import '../l10n.dart';
import '../main.dart';
import '../place.dart';
import '../widgets/celebration.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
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

/// Opens a group at the first dhikr still to be said, or at [at].
Future<void> openAdhkar(BuildContext context, AdhkarGroup g,
    {Dhikr? at}) async {
  // Morning and evening are said once a day and stay finished; the others
  // (after the prayer, …) begin again when opened again.
  if (g.isDone && g.id != 'morning' && g.id != 'evening') {
    AdhkarProgress.instance.restart(g.id);
  }
  await Navigator.of(context).push(dhikrRoute(g, at));
}

Route<void> dhikrRoute(AdhkarGroup g, Dhikr? at) => MaterialPageRoute(
    settings: Place.route('${Place.dhikr}${g.id}'),
    builder: (_) => DhikrReader(group: g, at: at));

void openTasbih(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(
        settings: Place.route(Place.tasbih),
        builder: (_) => const TasbihScreen()));

/// A group as a field in two columns: the Arabic name above, the name and how
/// far it has been said today below.
class _GroupTile extends StatelessWidget {
  const _GroupTile(
      {required this.name,
      required this.arabic,
      required this.onTap,
      this.group,
      this.strong = false});
  final String name, arabic;
  final VoidCallback onTap;
  final AdhkarGroup? group;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final g = group;
    return Tile(
      color: strong ? barColor(Theme.of(context).brightness) : null,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: strong ? 126 : 104),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(arabic,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontSize: strong ? 25 : 21,
                      color: strong ? gold : scheme.primary)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(name,
                        style: TextStyle(
                            fontSize: strong ? 18 : 16,
                            height: 1.2,
                            color: strong ? onBar : null,
                            fontWeight: FontWeight.w700)),
                  ),
                  if (g != null && g.finished > 0)
                    if (g.isDone)
                      Icon(Icons.check_circle,
                          size: 22, color: strong ? gold : scheme.primary)
                    else
                      Text('${g.finished} / ${g.items.length}',
                          style: TextStyle(
                              fontSize: 14,
                              color: strong
                                  ? onBarSoft
                                  : scheme.onSurfaceVariant)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
      listenable: AdhkarProgress.instance,
      builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Adhkar'))),
      body: FutureBuilder<List<AdhkarGroup>>(
        future: _groups,
        builder: (context, snap) {
          final groups = snap.data;
          if (groups == null) return const SizedBox.shrink();
          Widget tile(AdhkarGroup g, {bool strong = false}) => _GroupTile(
              name: context.lang.adhkarGroup(g.id, g.en),
              arabic: g.ar,
              group: g,
              strong: strong,
              onTap: () => openAdhkar(context, g));
          final tiles = [
            // morning and evening
            for (final g in groups.take(2)) tile(g, strong: true),
            _GroupTile(
                name: context.t('Tasbih'),
                arabic: 'تسبيح',
                onTap: () => openTasbih(context)),
            for (final g in groups.skip(2)) tile(g),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              for (var i = 0; i < tiles.length; i += 2)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: tiles[i]),
                        const SizedBox(width: 10),
                        Expanded(
                            child: i + 1 < tiles.length
                                ? tiles[i + 1]
                                : const SizedBox.shrink()),
                      ],
                    ),
                  ),
                ),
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
  const DhikrReader({super.key, required this.group, this.at});
  final AdhkarGroup group;
  final Dhikr? at;

  @override
  State<DhikrReader> createState() => _DhikrReaderState();
}

class _DhikrReaderState extends State<DhikrReader> {
  final _progress = AdhkarProgress.instance;
  AdhkarGroup get _group => widget.group;
  List<Dhikr> get _items => _group.items;

  late int _at =
      widget.at == null ? _unfinished(0) ?? 0 : _items.indexOf(widget.at!);
  late final _pager = PageController(initialPage: _at);
  bool _moving = false; // between the last count and the next dhikr

  @override
  void initState() {
    super.initState();
    Place.instance.update(item: _at);
    DhikrBookmarks.instance.load();
    _progress.load().then((_) {
      if (!mounted || _at != 0 || widget.at != null) return;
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

  Future<void> _bookmark() async {
    final now = await DhikrBookmarks.instance.toggle(_group.id, _items[_at].id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(context.t(now ? 'Bookmark added' : 'Bookmark removed')),
        duration: const Duration(seconds: 1),
      ));
  }

  Future<void> _restart() async {
    await _progress.restart(_group.id);
    if (mounted) _pager.jumpToPage(0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: readingPage(context),
      appBar: AppBar(
        title: Text(context.lang.adhkarGroup(_group.id, _group.en)),
        actions: [
          ListenableBuilder(
            listenable: DhikrBookmarks.instance,
            builder: (context, _) => IconButton(
              tooltip: context.t('Bookmark'),
              icon: Icon(DhikrBookmarks.instance.has(_group.id, _items[_at].id)
                  ? Icons.bookmark
                  : Icons.bookmark_border),
              onPressed: _bookmark,
            ),
          ),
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
                        child: LinearProgressIndicator(
                          value: _group.finished / _items.length,
                          minHeight: 3,
                          backgroundColor: scheme.outlineVariant,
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
                    onPageChanged: (i) {
                      setState(() => _at = i);
                      Place.instance.update(item: i);
                    },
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
