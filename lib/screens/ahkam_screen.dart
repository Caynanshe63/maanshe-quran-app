import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../main.dart';
import '../widgets/pill_tabs.dart';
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

/// Purity and prayer on one page: a card for each matter, and a rule opens
/// where it stands.
class AhkamScreen extends StatefulWidget {
  const AhkamScreen({super.key});

  @override
  State<AhkamScreen> createState() => _AhkamScreenState();
}

class _AhkamScreenState extends State<AhkamScreen> {
  late final Future<List<RulingGroup>> _groups = loadRulings();
  int _part = 0;

  @override
  Widget build(BuildContext context) {
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Rulings of prayer'))),
      body: FutureBuilder(
        future: _groups,
        builder: (context, snap) {
          final groups = snap.data;
          if (groups == null) return const SizedBox.shrink();
          return ListView(
            key: PageStorageKey('ahkam$_part'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              PillTabs(
                names: [context.t('Purity'), context.t('Prayer')],
                selected: _part,
                onSelected: (i) => setState(() => _part = i),
              ),
              for (final g in groups)
                if (g.prayer == (_part == 1)) _GroupCard(g),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
                child: Text(
                    context.t(
                        'According to the Shafi‘i school. Ask a scholar about what is not clear to you.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.4, color: soft)),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _in(BuildContext context, Words w) =>
    context.lang == AppLang.so ? w.so : w.en;

class _GroupCard extends StatelessWidget {
  const _GroupCard(this.group);
  final RulingGroup group;

  @override
  Widget build(BuildContext context) => Tile(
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
              _RuleRow(r),
            ],
            const SizedBox(height: 6),
          ],
        ),
      );
}

class _RuleRow extends StatelessWidget {
  const _RuleRow(this.rule);
  final Ruling rule;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const text = TextStyle(fontSize: 16, height: 1.45);
    var n = 0;
    return ExpansionTile(
      key: PageStorageKey(rule.id),
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: Text(_in(context, rule.name),
          style: const TextStyle(
              fontSize: 16, height: 1.3, fontWeight: FontWeight.w600)),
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
    );
  }
}
