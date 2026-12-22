import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../main.dart';
import '../widgets/tile.dart';
import '../widgets/topics.dart';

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

/// [part]: purity, prayer, fasting or zakat.
typedef RulingGroup = ({String part, Words name, List<Ruling> rules});

/// The parts, in their order on the page.
const rulingParts = ['purity', 'prayer', 'fasting', 'zakat'];

Words _words(Map<String, dynamic> j) =>
    (so: j['so'] as String, en: j['en'] as String);

/// The rules of purity and prayer; made by tool/build_ahkam.py.
Future<List<RulingGroup>> loadRulings() async {
  final raw = await rootBundle.loadString('assets/ahkam/ahkam.json');
  return [
    for (final g in (jsonDecode(raw) as List).cast<Map<String, dynamic>>())
      (
        part: g['part'] as String,
        name: _words(g),
        rules: [
          for (final r in g['rules'] as List) Ruling(r as Map<String, dynamic>)
        ],
      )
  ];
}

/// The rules of purity, prayer, fasting and zakat, each under its name: a
/// card for each matter, as the parts of the hadith.
class RulingList extends StatefulWidget {
  const RulingList({super.key});

  @override
  State<RulingList> createState() => _RulingListState();
}

class _RulingListState extends State<RulingList> {
  late final Future<List<RulingGroup>> _all = loadRulings();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _all,
        builder: (context, snap) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            for (final part in rulingParts) ...[
              if (snap.hasData)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      4, part == rulingParts.first ? 0 : 14, 4, 10),
                  child: Semantics(
                    header: true,
                    child: Text(context.t(_partNames[part]!),
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: accent(context))),
                  ),
                ),
              for (final g in snap.data ?? const <RulingGroup>[])
                if (g.part == part)
                  Tile(
                    margin: const EdgeInsets.only(bottom: 8),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => RulingScreen(group: g))),
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                      leading: IconBadge(_icon(g)),
                      title: Text(_in(context, g.name),
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      subtitle: g.rules.length < 2
                          ? null
                          : Text(context.t('{0} topics', [g.rules.length])),
                      trailing: Icon(Icons.chevron_right,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
            ],
            if (snap.hasData)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                child: Text(
                    context.t(
                        'According to the Shafi‘i school. Ask a scholar about what is not clear to you.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ),
          ],
        ),
      );
}

const _partNames = {
  'purity': 'Purity',
  'prayer': 'Prayer',
  'fasting': 'Fasting',
  'zakat': 'Zakat',
};

IconData _icon(RulingGroup g) => switch (g.rules.first.id) {
      'istinja' => Icons.soap_outlined,
      'wudu_fard' => Icons.water_drop_outlined,
      'ghusl_causes' => Icons.shower_outlined,
      'tayammum' => Icons.landscape_outlined,
      'forbidden' => Icons.block_rounded,
      'water' => Icons.waves_rounded,
      'najasa' => Icons.cleaning_services_outlined,
      'conditions' => Icons.checklist_rounded,
      'pillars' => Icons.mosque_outlined,
      'jamaa' => Icons.groups_outlined,
      'jumua' => Icons.campaign_outlined,
      'qasr' => Icons.luggage_outlined,
      'ramadan_start' => Icons.nightlight_outlined,
      'fast_pillars' => Icons.no_food_outlined,
      'fast_days' => Icons.event_busy_outlined,
      'zakat_what' => Icons.savings_outlined,
      'fitr' => Icons.rice_bowl_outlined,
      _ => Icons.replay_rounded,
    };

String _in(BuildContext context, Words w) =>
    context.lang == AppLang.so ? w.so : w.en;

/// One matter: all its rules written out on one page. The buttons on top
/// leave only one of them.
class RulingScreen extends StatefulWidget {
  const RulingScreen({super.key, required this.group});
  final RulingGroup group;

  @override
  State<RulingScreen> createState() => _RulingScreenState();
}

class _RulingScreenState extends State<RulingScreen> {
  final _scroll = ScrollController();

  /// The rule that is shown alone; null: all of them.
  Ruling? _only;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(BuildContext chip, Ruling? rule) {
    setState(() => _only = rule);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    Scrollable.ensureVisible(chip,
        alignment: .5, duration: const Duration(milliseconds: 200));
  }

  @override
  Widget build(BuildContext context) {
    final rules = widget.group.rules;
    return Scaffold(
      appBar: AppBar(title: Text(_in(context, widget.group.name))),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // one rule alone needs no buttons
          if (rules.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 8),
              child: Row(
                children: [
                  for (final r in [null, ...rules])
                    Builder(
                      builder: (chip) => TopicChip(
                          r == null ? context.t('All') : _in(context, r.name),
                          selected: _only == r,
                          onTap: () => _show(chip, r)),
                    ),
                ],
              ),
            ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                  16, 6, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                for (final r in rules)
                  if (_only == null || _only == r) ...[
                    TopicHeading(_in(context, r.name),
                        r.hasHeadings ? null : r.points.length),
                    Tile(
                      margin: const EdgeInsets.only(bottom: 18),
                      child: _RuleText(r),
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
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
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
