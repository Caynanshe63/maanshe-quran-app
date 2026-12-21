import 'package:flutter/material.dart';

import '../data/hadith.dart';
import '../data/hadith_topics.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets/tile.dart';

void openHadiths(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const HadithScreen()));

/// [among]: the list it was opened from, to go on to the next one.
void openHadith(BuildContext context, Hadith h,
        {List<Hadith> among = const []}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => HadithReader(hadith: h, among: among)));

/// The Somali hadith of HadeethEnc.com: seven parts, and a search.
class HadithScreen extends StatelessWidget {
  const HadithScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('Hadith'))),
        body: const HadithParts(),
      );
}

/// What is on it; also shown on the page "Study".
class HadithParts extends StatefulWidget {
  const HadithParts({super.key});

  @override
  State<HadithParts> createState() => _HadithPartsState();
}

class _HadithPartsState extends State<HadithParts> {
  String _query = '';
  Future<List<Hadith>>? _found;

  void _search(String q) => setState(() {
        _query = q;
        _found = q.trim().length < 2 ? null : Hadiths.instance.search(q);
      });

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          TextField(
            key: const Key('hadithSearch'),
            onChanged: _search,
            decoration: InputDecoration(
              hintText: context.t('Search hadith'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          if (_query.trim().length >= 2)
            _HadithList(future: _found!)
          else
            for (final p in hadithParts) _PartTile(part: p),
        ],
      );
}

class _PartTile extends StatelessWidget {
  const _PartTile({required this.part});
  final HadithPart part;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = part.topics.fold(0, (n, t) => n + t.ids.length);
    return Tile(
      margin: const EdgeInsets.only(bottom: 8),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => HadithPartScreen(part: part))),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        leading: const IconBadge(Icons.auto_stories_rounded),
        title: Text(part.title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        subtitle: Text(context.t('{0} hadiths', [count])),
        trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
      ),
    );
  }
}

/// A part: all its hadith on one page, heading after heading. The buttons
/// on top leave only one heading; the first one lists them all.
class HadithPartScreen extends StatefulWidget {
  const HadithPartScreen({super.key, required this.part});
  final HadithPart part;

  @override
  State<HadithPartScreen> createState() => _HadithPartScreenState();
}

class _HadithPartScreenState extends State<HadithPartScreen> {
  late final _topics = Hadiths.instance.inPart(widget.part);
  final _scroll = ScrollController();
  late final _chips = [for (final _ in widget.part.topics) GlobalKey()];

  /// The heading that is shown alone; null: all of them.
  int? _only;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(int? topic) {
    setState(() => _only = topic);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    final chip = topic == null ? null : _chips[topic].currentContext;
    if (chip != null) {
      Scrollable.ensureVisible(chip,
          alignment: .5, duration: const Duration(milliseconds: 200));
    }
  }

  Future<void> _choose() async {
    final topics = widget.part.topics;
    // -1: all
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .8),
        child: SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            children: [
              for (var i = -1; i < topics.length; i++)
                ListTile(
                  dense: true,
                  selected: (_only ?? -1) == i,
                  title: Text(i < 0 ? context.t('All') : topics[i].title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600)),
                  trailing: i < 0 ? null : _Count(topics[i].ids.length),
                  onTap: () => Navigator.of(context).pop(i),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) _show(chosen < 0 ? null : chosen);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.part.title)),
        body: Column(
          children: [
            Row(
              children: [
                // stays while the headings beside it move
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
                  child: IconButton.filledTonal(
                    key: const Key('hadithTopics'),
                    tooltip: context.t('Categories'),
                    onPressed: _choose,
                    icon: const Icon(Icons.format_list_bulleted_rounded),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(0, 10, 12, 8),
                    child: Row(
                      children: [
                        _Chip(context.t('All'),
                            selected: _only == null, onTap: () => _show(null)),
                        for (final (i, t) in widget.part.topics.indexed)
                          _Chip(t.title,
                              key: _chips[i],
                              selected: _only == i,
                              onTap: () => _show(i)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: FutureBuilder(
                future: _topics,
                builder: (context, snap) {
                  final all = snap.data;
                  if (all == null) return const SizedBox.shrink();
                  final shown = _only == null ? all : [all[_only!]];
                  final among = [for (final t in shown) ...t.hadiths];
                  // a heading (title, count) or a hadith on each row
                  final rows = <Object>[
                    for (final t in shown) ...[
                      (t.title, t.hadiths.length),
                      ...t.hadiths,
                    ],
                  ];
                  return ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    itemCount: rows.length,
                    itemBuilder: (context, i) => switch (rows[i]) {
                      (final String title, final int count) => Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                          child: _Section(title, count),
                        ),
                      final Hadith h => _HadithTile(h, among: among),
                      _ => const SizedBox.shrink(),
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label,
      {super.key, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          label: Text(label),
          labelStyle: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color:
                  selected ? onGold : Theme.of(context).colorScheme.onSurface),
          selected: selected,
          showCheckmark: false,
          selectedColor: gold,
          onSelected: (_) => onTap(),
        ),
      );
}

/// The name over some hadith, and how many they are.
class _Section extends StatelessWidget {
  const _Section(this.title, this.count);
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Row(
          children: [
            Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                    color: gold, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            _Count(count),
          ],
        ),
      );
}

class _Count extends StatelessWidget {
  const _Count(this.count);
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          color: gold.withValues(alpha: .2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('$count',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: accent(context))),
      );
}

/// What a search found.
class _HadithList extends StatelessWidget {
  const _HadithList({required this.future});
  final Future<List<Hadith>> future;

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: future,
        builder: (context, snap) => Column(
          children: [
            for (final h in snap.data ?? const <Hadith>[])
              _HadithTile(h, among: snap.data!),
          ],
        ),
      );
}

class _HadithTile extends StatelessWidget {
  const _HadithTile(this.hadith, {required this.among});
  final Hadith hadith;
  final List<Hadith> among;

  @override
  Widget build(BuildContext context) => Tile(
        margin: const EdgeInsets.only(bottom: 8),
        onTap: () => openHadith(context, hadith, among: among),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Row(
            children: [
              const IconBadge(Icons.format_quote_rounded, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(hadith.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, height: 1.4)),
              ),
              Icon(Icons.chevron_right,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      );
}

/// One hadith: the Arabic, the Somali, the explanation and what it teaches;
/// below, the one before and the one after it in the list.
class HadithReader extends StatefulWidget {
  const HadithReader({super.key, required this.hadith, this.among = const []});
  final Hadith hadith;
  final List<Hadith> among;

  @override
  State<HadithReader> createState() => _HadithReaderState();
}

class _HadithReaderState extends State<HadithReader> {
  late int _at = widget.among.indexWhere((h) => h.id == widget.hadith.id);

  Widget? _bar(BuildContext context) {
    final count = widget.among.length;
    if (_at < 0 || count < 2) return null;
    void go(int to) => setState(() => _at = to);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        child: Row(
          children: [
            IconButton.filledTonal(
              key: const Key('hadithBefore'),
              tooltip: context.t('Previous'),
              onPressed: _at > 0 ? () => go(_at - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text('${_at + 1} / $count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            IconButton.filledTonal(
              key: const Key('hadithNext'),
              tooltip: context.t('Next'),
              onPressed: _at < count - 1 ? () => go(_at + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = _at < 0 ? widget.hadith : widget.among[_at];
    final scheme = Theme.of(context).colorScheme;
    Widget heading(String s) => Padding(
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
          child: Text(s,
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: accent(context))),
        );
    const body = TextStyle(fontSize: 19, height: 1.65);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Hadith'))),
      bottomNavigationBar: _bar(context),
      body: SelectionArea(
        // another hadith starts at its top
        key: ValueKey(h.id),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
          children: [
            Tile(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(h.arabic,
                    key: const Key('hadithArabic'),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                        fontFamily: arabicUiFont,
                        fontSize: 25,
                        height: 1.95,
                        color: scheme.onSurface)),
              ),
            ),
            const SizedBox(height: 16),
            Text(h.text, style: body),
            if (h.grade.isNotEmpty || h.attribution.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in [h.grade, h.attribution])
                    if (s.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: gold.withValues(alpha: .18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(s,
                            style: TextStyle(
                                fontSize: 14, color: accent(context))),
                      ),
                ],
              ),
            ],
            if (h.explanation.isNotEmpty) ...[
              heading(context.t('Explanation')),
              Text(h.explanation, style: body),
            ],
            if (h.lessons.isNotEmpty) ...[
              heading(context.t('Lessons')),
              for (final l in h.lessons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 9, right: 10),
                        child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                                color: accent(context),
                                shape: BoxShape.circle)),
                      ),
                      Expanded(child: Text(l, style: body)),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
