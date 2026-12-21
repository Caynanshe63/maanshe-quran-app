import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../main.dart';
import '../widgets/tile.dart';

/// Words in both languages of the app.
typedef Words = ({String so, String en});

/// One rule: its points, and the text of the book they are taken from.
/// A point that begins with "# " is a heading among them.
class Ruling {
  Ruling(Map<String, dynamic> j)
      : id = j['id'] as String,
        name = _words(j),
        arabic = j['ar'] as String,
        points = [
          for (final p in j['points'] as List)
            (so: p[0] as String, en: p[1] as String)
        ];
  final String id, arabic;
  final Words name;
  final List<Words> points;

  bool get hasHeadings => points.any((p) => p.en.startsWith('# '));
}

typedef RulingGroup = ({bool prayer, Words name, List<Ruling> rules});

Words _words(Map<String, dynamic> j) =>
    (so: j['so'] as String, en: j['en'] as String);

/// The rules of purity and prayer; made by tool/build_ahkam.py.
Future<List<RulingGroup>> loadRulings() async {
  final raw = await rootBundle.loadString('assets/ahkam/ahkam.json');
  return [
    for (final g in (jsonDecode(raw) as List).cast<Map<String, dynamic>>())
      (
        prayer: g['part'] == 'prayer',
        name: _words(g),
        rules: [
          for (final r in g['rules'] as List) Ruling(r as Map<String, dynamic>)
        ],
      )
  ];
}

/// The rules of purity, or those of prayer: a card for each matter. A rule
/// opens where it stands, and closes the one that was open.
class RulingList extends StatefulWidget {
  const RulingList({super.key, required this.prayer});
  final bool prayer;

  @override
  State<RulingList> createState() => _RulingListState();
}

class _RulingListState extends State<RulingList> {
  late final Future<List<RulingGroup>> _all = loadRulings();
  final _bodies = <String, GlobalKey>{};
  String? _open;

  /// [row]: the row that was tapped. It stays under the finger, also when
  /// the text that closes was above it.
  void _toggle(BuildContext row, String id) {
    final body = _bodies[_open]?.currentContext?.findRenderObject();
    final tapped = row.findRenderObject();
    if (_open != id && body is RenderBox && tapped is RenderBox) {
      final above = body.localToGlobal(Offset.zero).dy <
          tapped.localToGlobal(Offset.zero).dy;
      if (above) {
        final position = Scrollable.of(row).position;
        position.jumpTo(math.max(0, position.pixels - body.size.height));
      }
    }
    setState(() => _open = _open == id ? null : id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _all,
        builder: (context, snap) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final g in snap.data ?? const <RulingGroup>[])
                if (g.prayer == widget.prayer) _card(context, g),
              if (snap.hasData)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
                  child: Text(
                      context.t(
                          'According to the Shafi‘i school. Ask a scholar about what is not clear to you.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
            ],
          ),
        ),
      );

  Widget _card(BuildContext context, RulingGroup group) => Tile(
        margin: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Semantics(
                header: true,
                child: Text(_in(context, group.name),
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: accent(context))),
              ),
            ),
            for (final (i, r) in group.rules.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
              Builder(
                builder: (row) => _RuleName(
                    name: _in(context, r.name),
                    open: _open == r.id,
                    onTap: () => _toggle(row, r.id)),
              ),
              if (_open == r.id)
                KeyedSubtree(
                  key: _bodies[r.id] ??= GlobalKey(),
                  child: _RuleText(r),
                ),
            ],
            const SizedBox(height: 6),
          ],
        ),
      );
}

String _in(BuildContext context, Words w) =>
    context.lang == AppLang.so ? w.so : w.en;

class _RuleName extends StatelessWidget {
  const _RuleName(
      {required this.name, required this.open, required this.onTap});
  final String name;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        expanded: open,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
            child: Row(
              children: [
                Expanded(
                  child: Text(name,
                      style: TextStyle(
                          fontSize: 16,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                          color: open ? accent(context) : null)),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: open ? .5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.expand_more,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      );
}

class _RuleText extends StatelessWidget {
  const _RuleText(this.rule);
  final Ruling rule;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const text = TextStyle(fontSize: 16, height: 1.45);
    var n = 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in rule.points)
            if (p.en.startsWith('# '))
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 6),
                child: Text(_in(context, p).substring(2),
                    style: text.copyWith(fontWeight: FontWeight.w700)),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 30,
                      // points under headings are not one count
                      child: Text(rule.hasHeadings ? '•' : '${++n}.',
                          style: text.copyWith(
                              fontWeight: FontWeight.w700,
                              color: accent(context))),
                    ),
                    Expanded(child: Text(_in(context, p), style: text)),
                  ],
                ),
              ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            decoration: BoxDecoration(
              color: gold.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Semantics(
              label: context.t('In Arabic'),
              child: Text(rule.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: arabicUiFont,
                      fontSize: 17,
                      height: 1.8,
                      color: scheme.onSurfaceVariant)),
            ),
          ),
        ],
      ),
    );
  }
}
