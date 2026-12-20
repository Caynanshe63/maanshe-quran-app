import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import '../differ.dart';
import '../main.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'surah_picker.dart';
import '../l10n.dart';

/// The 114 surahs of one riwaya.
class RiwayaSurahsScreen extends StatefulWidget {
  const RiwayaSurahsScreen(
      {super.key, required this.controller, required this.riwaya});
  final AppController controller;
  final Riwaya riwaya;

  @override
  State<RiwayaSurahsScreen> createState() => _RiwayaSurahsScreenState();
}

class _RiwayaSurahsScreenState extends State<RiwayaSurahsScreen> {
  AppController get c => widget.controller;
  late final Future<void> _ready =
      widget.riwaya == Riwaya.hafs ? c.loadHafs() : Future.value();

  @override
  Widget build(BuildContext context) {
    final r = widget.riwaya;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(r.name)),
        actions: [
          // Search reads Ad-Duri's text only.
          if (r == Riwaya.doori)
            IconButton(
              tooltip: context.t('Search the Quran'),
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SearchScreen(controller: c))),
            ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final pos = c.positionOf(r);
          final last = c.surahOf(r, pos.sura);
          return SurahList(
            header: r == Riwaya.hafs
                ? Tile(
                    margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    color: strongColor(context),
                    child: InkWell(
                      key: const Key('hafsLast'),
                      onTap: () => openReader(context, c,
                          sura: pos.sura, aya: pos.aya, riwaya: r),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.t('Continue'),
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: onBarSoft(context))),
                                  Text('${last.nameEn} ${pos.sura}:${pos.aya}',
                                      style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: onBar(context))),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, color: accent(context)),
                          ],
                        ),
                      ),
                    ),
                  )
                : null,
            surahs: c.surahsOf(r),
            onPick: (s) => openReader(context, c, sura: s.number, riwaya: r),
          );
        },
      ),
    );
  }
}

/// Where Ad-Duri and Hafs are written differently: the surahs first.
class DifferencesScreen extends StatefulWidget {
  const DifferencesScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<DifferencesScreen> createState() => _DifferencesScreenState();
}

class _DifferencesScreenState extends State<DifferencesScreen> {
  AppController get c => widget.controller;
  late final _counts = () async {
    await c.loadHafs();
    return QuranRepository.hafs.differenceCounts();
  }();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Where they differ'))),
      body: FutureBuilder<Map<int, int>>(
        future: _counts,
        builder: (context, snap) {
          final counts = snap.data;
          if (counts == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final total = counts.values.fold(0, (a, b) => a + b);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  context.t(
                      'Words written or read differently in Ad-Duri and Hafs: {0} places in {1} surahs. Tap a surah to see them.',
                      [total, counts.length]),
                  style:
                      TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
                ),
              ),
              for (final s in c.surahs)
                ListTile(
                  key: Key('diff${s.number}'),
                  enabled: counts.containsKey(s.number),
                  leading: SizedBox(
                    width: 30,
                    child: Text('${s.number}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  ),
                  title: Text(s.nameEn),
                  subtitle: Text(counts[s.number] == null
                      ? context.t('No difference')
                      : context.t('{0} places', [counts[s.number]])),
                  trailing: Text(s.nameAr,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: arabicUiFont, fontSize: 20)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          _SurahDifferences(controller: c, surah: s))),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SurahDifferences extends StatefulWidget {
  const _SurahDifferences({required this.controller, required this.surah});
  final AppController controller;
  final Surah surah;

  @override
  State<_SurahDifferences> createState() => _SurahDifferencesState();
}

/// The places of one surah as cards: Hafs on the left, Ad-Duri on the
/// right, what changes in colour, and whether only a vowel changed.
class _SurahDifferencesState extends State<_SurahDifferences> {
  late final Future<List<(Difference, Compared)>> _all = QuranRepository.hafs
      .differences(widget.surah.number)
      .then((all) => [
            for (final d in all)
              (d, compare(Riwaya.hafs.show(d.hafs), Riwaya.doori.show(d.doori)))
          ]);
  Change? _only; // null: all

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, surah = widget.surah;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('${surah.nameEn} · ${surah.nameAr}')),
      body: FutureBuilder<List<(Difference, Compared)>>(
        future: _all,
        builder: (context, snap) {
          final all = snap.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          int count(Change k) => all.where((e) => e.$2.change == k).length;
          final shown =
              all.where((e) => _only == null || e.$2.change == _only).toList();
          Widget chip(Change? k, String name, int n) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: Key('only ${k?.name ?? 'all'}'),
                  label: Text('$name  $n'),
                  selected: _only == k,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _only = k),
                ),
              );
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            itemCount: shown.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                      child: Row(children: [
                        chip(null, context.t('All'), all.length),
                        chip(Change.vowels, context.t('Vowels'),
                            count(Change.vowels)),
                        chip(Change.letters, context.t('Letters'),
                            count(Change.letters)),
                        if (count(Change.apart) > 0)
                          chip(Change.apart, context.t('Written apart'),
                              count(Change.apart)),
                        if (count(Change.word) > 0)
                          chip(Change.word, context.t('Words'),
                              count(Change.word)),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                      child: Row(
                        children: [
                          Expanded(
                              child: Text(context.t(Riwaya.hafs.name),
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurfaceVariant))),
                          Expanded(
                              child: Text(context.t(Riwaya.doori.name),
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: accent(context)))),
                        ],
                      ),
                    ),
                  ],
                );
              }
              final (d, cmp) = shown[i - 1];
              final label = switch (cmp.change) {
                Change.vowels => context.t('Vowel'),
                Change.letters => context.t('Letter'),
                Change.word => context.t('Word'),
                Change.apart => context.t('Written apart'),
              };
              return Tile(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 4),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: (cmp.change == Change.vowels
                                  ? gold
                                  : scheme.primary)
                              .withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(label,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: cmp.change == Change.vowels
                                    ? accent(context)
                                    : scheme.primary)),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: _Side(
                                  controller: c,
                                  riwaya: Riwaya.hafs,
                                  sura: surah.number,
                                  aya: d.hafsAya,
                                  parts: cmp.a)),
                          Container(
                              width: 1,
                              height: 64,
                              margin: const EdgeInsets.only(top: 8),
                              color: scheme.outlineVariant),
                          Expanded(
                              child: _Side(
                                  controller: c,
                                  riwaya: Riwaya.doori,
                                  sura: surah.number,
                                  aya: d.dooriAya,
                                  parts: cmp.b)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// One riwaya's words, what differs in colour; a tap reads them there.
class _Side extends StatelessWidget {
  const _Side(
      {required this.controller,
      required this.riwaya,
      required this.sura,
      required this.aya,
      required this.parts});
  final AppController controller;
  final Riwaya riwaya;
  final int sura, aya;
  final List<(String, bool)> parts; // already as shown

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final main = riwaya == Riwaya.doori;
    // what differs: amber at night, a red-brown ink by day
    final mark = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFF2A65A)
        : const Color(0xFFB03A2E);
    return InkWell(
      onTap: () =>
          openReader(context, controller, sura: sura, aya: aya, riwaya: riwaya),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
        child: Column(
          children: [
            Text('$sura:$aya',
                style: TextStyle(
                    fontSize: 12,
                    color: main ? accent(context) : scheme.onSurfaceVariant)),
            const SizedBox(height: 2),
            RiwayaScope(
              riwaya: riwaya,
              child: Builder(builder: (context) {
                final style = quranStyle(context,
                    size: 28, color: scheme.onSurface, height: 1.7);
                return Text.rich(
                  // A word only one of them has: a dash on the other side.
                  parts.isEmpty
                      ? TextSpan(text: '—', style: style)
                      : TextSpan(style: style, children: [
                          for (final (t, differs) in parts)
                            TextSpan(
                                text: t,
                                // Only the colour changes: another weight
                                // would break the joined letters apart.
                                style: differs
                                    ? TextStyle(color: mark)
                                    : null),
                        ]),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
