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
import '../widgets/pill_tabs.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'hisn_screen.dart';
import 'tasbih_screen.dart';

/// Adhkar from Hisn al-Muslim (assets/adhkar/adhkar.json, built by
/// tool/build_adhkar.py; its Quran passages are the Ad-Duri text).
class AdhkarGroup {
  AdhkarGroup.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        en = j['en'] as String,
        ar = j['ar'] as String,
        items = [
          for (final i in j['items'] as List)
            Dhikr.fromJson(i as Map<String, dynamic>),
        ];
  /// Only the adhkar of [g] whose ids are in [ids]; kept and counted as [g].
  AdhkarGroup.part(AdhkarGroup g, Set<int> ids)
      : id = g.id,
        en = g.en,
        ar = g.ar,
        items = [
          for (final d in g.items)
            if (ids.contains(d.id)) d
        ];
  final String id;
  final String en;
  final String ar;
  final List<Dhikr> items;

  int left(Dhikr d) => AdhkarProgress.instance.left(id, d.id, d.repeat);
  int get finished => items.where((d) => left(d) == 0).length;
  bool get isDone => finished == items.length;
}

/// The best known adhkar of the morning and the evening, shown first; the
/// others are a tap away ("Show all").
const mainAdhkar = {75, 76, 77, 78, 79, 82, 83, 84, 86, 87, 88, 91, 97};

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
Future<List<AdhkarGroup>> loadAdhkar([String file = 'adhkar']) =>
    _files[file] ??= _readAdhkar(file);
final _files = <String, Future<List<AdhkarGroup>>>{};

Future<List<AdhkarGroup>> _readAdhkar(String file) async {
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

/// One tap: said, however many times it is (also 100). With [undo] it is
/// taken back. After the last one a celebration.
Future<void> markSaid(BuildContext context, AdhkarGroup g, Dhikr d,
    {bool undo = false}) async {
  HapticFeedback.selectionClick();
  await AdhkarProgress.instance.finish(g.id, d.id, undo: undo);
  if (undo || !g.isDone || !context.mounted) return;
  final again =
      await celebrateAdhkar(context, context.lang.adhkarGroup(g.id, g.en));
  if (again) await AdhkarProgress.instance.restart(g.id);
}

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
      this.group});
  final String name, arabic;
  final VoidCallback onTap;
  final AdhkarGroup? group;

  /// A sign for each group; the tasbih has none of its own (no group).
  static const _icons = <String, IconData>{
    'after_salah': Icons.mosque_rounded,
    'sleep': Icons.bedtime_rounded,
    'waking': Icons.wb_twilight_rounded,
    'wudu': Icons.water_drop_rounded,
    'home': Icons.home_rounded,
    'masjid': Icons.mosque_outlined,
    'istikhara': Icons.explore_rounded,
    'food': Icons.restaurant_rounded,
    'travel': Icons.flight_rounded,
    'worry': Icons.favorite_rounded,
    'money': Icons.storefront_rounded,
    'sick': Icons.healing_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final g = group;
    return Tile(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 104),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBadge(_icons[g?.id] ?? Icons.touch_app_rounded,
                      size: 36),
                  const SizedBox(width: 8),
                  // the whole name, made smaller when it is long
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(arabic,
                          maxLines: 1,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                              fontFamily: arabicUiFont,
                              fontSize: 22,
                              color: accent(context))),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(name,
                        style: const TextStyle(
                            fontSize: 16,
                            height: 1.2,
                            fontWeight: FontWeight.w700)),
                  ),
                  if (g != null && g.finished > 0)
                    if (g.isDone)
                      Icon(Icons.check_circle, size: 22, color: scheme.primary)
                    else
                      Text('${g.finished} / ${g.items.length}',
                          style: TextStyle(
                              fontSize: 14, color: scheme.onSurfaceVariant)),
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

  /// 0 morning, 1 evening, 2 the other groups.
  int _tab = DateTime.now().hour < 12 ? 0 : 1;

  /// Every morning and evening dhikr, not only [mainAdhkar].
  bool _all = false;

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
    final muted = Theme.of(context).appBarTheme.foregroundColor;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('Adhkar'),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            Text(context.lang.date(DateTime.now()),
                style: TextStyle(
                    fontSize: 14, color: muted?.withValues(alpha: .75))),
          ],
        ),
      ),
      body: FutureBuilder<List<AdhkarGroup>>(
        future: _groups,
        builder: (context, snap) {
          final groups = snap.data;
          if (groups == null) return const SizedBox.shrink();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: PillTabs(
                  names: [
                    for (final g in groups.take(2))
                      context.lang.adhkarGroup(g.id, g.en),
                    context.t('Others'),
                  ],
                  selected: _tab,
                  onSelected: (i) => setState(() => _tab = i),
                ),
              ),
              Expanded(
                child: _tab < 2
                    ? _DailyList(
                        key: ValueKey(_tab),
                        group: _all
                            ? groups[_tab]
                            : AdhkarGroup.part(groups[_tab], mainAdhkar),
                        all: _all,
                        everything: groups[_tab].items.length,
                        onAll: () => setState(() => _all = !_all))
                    : _others(context, groups.skip(2)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _others(BuildContext context, Iterable<AdhkarGroup> groups) {
    final tiles = [
      _GroupTile(
          name: context.t('Tasbih'),
          arabic: 'تسبيح',
          onTap: () => openTasbih(context)),
      for (final g in groups)
        _GroupTile(
            name: context.lang.adhkarGroup(g.id, g.en),
            arabic: g.ar,
            group: g,
            onTap: () => openAdhkar(context, g)),
    ];
    return MoreDuas(
      above: [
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
  }
}

/// The adhkar of the morning or the evening, each in a card with a button
/// that marks it said. A card opens the reader at that one. At
/// the end a button shows all of them ([all]) or only [mainAdhkar].
class _DailyList extends StatelessWidget {
  const _DailyList(
      {super.key,
      required this.group,
      required this.all,
      required this.everything,
      required this.onAll});
  final AdhkarGroup group;
  final bool all;
  final int everything; // how many adhkar there are in all
  final VoidCallback onAll;

  /// These two have a name of their own; the others show their first words.
  static const _names = {
    75: 'Ayat al-Kursi',
    76: 'Al-Ikhlas, Al-Falaq, An-Nas',
  };

  @override
  Widget build(BuildContext context) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: group.items.length + 2,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => i == 0
            ? _summary(context)
            : i > group.items.length
                ? Center(
                    child: TextButton.icon(
                      key: const Key('all adhkar'),
                      onPressed: onAll,
                      icon: Icon(all ? Icons.expand_less : Icons.expand_more),
                      label: Text(all
                          ? context.t('Only the main ones')
                          : context.t('Show all {0}', [everything])),
                    ),
                  )
                : _card(context, group.items[i - 1]),
      );

  Widget _summary(BuildContext context) {
    final done = group.finished, all = group.items.length;
    return Tile(
      color: deepCard(context),
      onTap: () => openAdhkar(context, group),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 66,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: done / all,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: gold,
                    backgroundColor: Colors.white.withValues(alpha: .16),
                  ),
                  Center(
                    child: done == all
                        ? const Icon(Icons.check_rounded,
                            size: 34, color: gold)
                        : Text('${(done * 100 / all).floor()}%',
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: onDeep)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('{0} of {1} done', [done, all]),
                      key: const Key('adhkar done'),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: onDeep)),
                  const SizedBox(height: 2),
                  Text(context.t('Read them one by one'),
                      style:
                          const TextStyle(fontSize: 14, color: onDeepSoft)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: gold),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Dhikr d) {
    final scheme = Theme.of(context).colorScheme;
    final said = d.repeat - group.left(d), done = said == d.repeat;
    final name = _names[d.id];
    final (kind, text) =
        d.parts.where((p) => p.$1 != DhikrPart.note).firstOrNull ??
            d.parts.first;
    final style =
        quranStyle(context, size: 22, height: 1.7, color: scheme.onSurface);
    return Tile(
      onTap: () => openAdhkar(context, group, at: d),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (name != null)
                    Text(context.t(name),
                        style: const TextStyle(
                            fontSize: 17,
                            height: 1.25,
                            fontWeight: FontWeight.w700))
                  else
                    Text.rich(
                        kind == DhikrPart.quran
                            ? TextSpan(text: showInDhikr(text), style: style)
                            : dhikrSpan(text, style),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl),
                  const SizedBox(height: 3),
                  Text(
                      d.repeat == 1
                          ? context.t('Once')
                          : context.t('{0} times', [d.repeat]),
                      style: TextStyle(
                          fontSize: 14, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text('$said/${d.repeat}',
                style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant)),
            const SizedBox(width: 12),
            Semantics(
              button: true,
              checked: done,
              label: context.t('Count'),
              child: Material(
                key: Key('count ${d.id}'),
                color: done ? gold : scheme.primary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => markSaid(context, group, d, undo: done),
                  child: SizedBox.square(
                    dimension: 52,
                    child: Icon(done ? Icons.check_rounded : Icons.add,
                        size: 28, color: done ? onGold : scheme.onPrimary),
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

  /// Said once, marked as said as often as it should be (a dhikr of 100
  /// need not be counted), and on to the next.
  Future<void> _done() async {
    if (_moving) return;
    final d = _items[_at];
    HapticFeedback.selectionClick();
    await _progress.finish(_group.id, d.id);
    if (!mounted) return;
    _moving = true;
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
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _progress,
          builder: (context, _) {
            final d = _items[_at], left = _group.left(d);
            // A touch anywhere counts, not only on the button.
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _count,
              child: Column(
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
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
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
                      itemBuilder: (context, i) => _DhikrPage(dhikr: _items[i]),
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
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _CountButton(left: left, dhikr: d, onTap: _count),
                              // the same height with or without the button
                              SizedBox(
                                height: 52,
                                child: d.repeat > 1 && left > 0
                                    ? Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: OutlinedButton.icon(
                                          key: const Key('done'),
                                          onPressed: _done,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: gold,
                                            side: const BorderSide(
                                                color: gold, width: 1.4),
                                            shape: const StadiumBorder(),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 18),
                                            textStyle: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700),
                                          ),
                                          icon: const Icon(Icons.done_all,
                                              size: 20),
                                          label: Text(context.t('Done')),
                                        ),
                                      )
                                    : null,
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
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The times left on a gold button, inside a gold ring that fills up; when
/// done a check mark and "3 / 3".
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
              strokeCap: StrokeCap.round,
              color: gold,
              backgroundColor: scheme.outlineVariant,
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Material(
                key: const Key('count'),
                color: gold,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Center(
                    child: left == 0
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_rounded,
                                  size: 30, color: onGold),
                              Text('${dhikr.repeat} / ${dhikr.repeat}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: onGold)),
                            ],
                          )
                        : Text('$left',
                            style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: onGold)),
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
  const _DhikrPage({required this.dhikr});
  final Dhikr dhikr;

  @override
  Widget build(BuildContext context) {
    final words = dhikr.parts
        .where((p) => p.$1 != DhikrPart.note)
        .fold<int>(0, (n, p) => n + p.$2.length);
    final size = words < 90 ? 34.0 : 27.0;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minWidth: double.infinity,
              minHeight: math.max(0, box.maxHeight - 24)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: dhikrWords(context, dhikr, size),
          ),
        ),
      ),
    );
  }
}

/// The name (where it has one) and the words of [dhikr], in the middle.
List<Widget> dhikrWords(BuildContext context, Dhikr dhikr, double size) {
  final scheme = Theme.of(context).colorScheme;
  return [
              if (dhikr.title.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text.rich(
                      dhikrSpan(dhikr.title,
                          quranStyle(context, size: 19, color: scheme.primary)),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl),
                ),
              for (final (kind, text) in dhikr.parts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text.rich(
                    switch (kind) {
                      DhikrPart.quran => TextSpan(
                          text: showInDhikr(text),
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
  ];
}
