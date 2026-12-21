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
          return SurahList(
            header: ListenableBuilder(
              listenable: c,
              builder: (context, _) {
                final pos = c.positionOf(r);
                final last = c.surahOf(r, pos.sura);
                return Tile(
                  margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  color: strongColor(context),
                  child: InkWell(
                    key: Key(r == Riwaya.hafs ? 'hafsLast' : 'dooriLast'),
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
                );
              },
            ),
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

/// The places of one ayah: in which ayah of each riwaya they are, and each
/// place with what differs in it.
typedef _AyahPlaces = ({
  int dooriAya,
  int hafsAya,
  List<(Difference, Compared)> places,
});

/// The differences of a surah ayah by ayah: each card holds the whole ayah
/// in Hafs and in Ad-Duri, what differs in colour.
class _SurahDifferencesState extends State<_SurahDifferences> {
  late final int _sura = widget.surah.number;
  late final Future<List<_AyahPlaces>> _all = () async {
    final cards = <(int, int), List<(Difference, Compared)>>{};
    for (final d in await QuranRepository.hafs.differences(_sura)) {
      (cards[(d.dooriAya, d.hafsAya)] ??= []).add(
          (d, compare(Riwaya.hafs.show(d.hafs), Riwaya.doori.show(d.doori))));
    }
    _doori = {
      for (final a in await QuranRepository.instance.surahAyahs(_sura))
        a.aya: a.text
    };
    _hafs = {
      for (final a in await QuranRepository.hafs.surahAyahs(_sura))
        a.aya: a.text
    };
    return [
      for (final MapEntry(key: (da, ha), value: places) in cards.entries)
        (dooriAya: da, hafsAya: ha, places: places),
    ];
  }();
  Map<int, String> _doori = const {}, _hafs = const {};
  Change? _only; // null: all

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    return Scaffold(
      appBar: AppBar(title: Text('${surah.nameEn} · ${surah.nameAr}')),
      body: FutureBuilder<List<_AyahPlaces>>(
        future: _all,
        builder: (context, snap) {
          final all = snap.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          bool has(_AyahPlaces c, Change k) =>
              c.places.any((p) => p.$2.change == k);
          int count(Change k) => all.where((c) => has(c, k)).length;
          final shown =
              all.where((c) => _only == null || has(c, _only!)).toList();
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
                return SingleChildScrollView(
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
                      chip(Change.word, context.t('Words'), count(Change.word)),
                  ]),
                );
              }
              return _AyahCard(
                controller: widget.controller,
                sura: _sura,
                card: shown[i - 1],
                doori: _doori,
                hafs: _hafs,
              );
            },
          );
        },
      ),
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard(
      {required this.controller,
      required this.sura,
      required this.card,
      required this.doori,
      required this.hafs});
  final AppController controller;
  final int sura;
  final _AyahPlaces card;
  final Map<int, String> doori, hafs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kinds = {for (final p in card.places) p.$2.change};
    String label(Change k) => switch (k) {
          Change.vowels => context.t('Vowel'),
          Change.letters => context.t('Letter'),
          Change.word => context.t('Word'),
          Change.apart => context.t('Written apart'),
        };
    return Tile(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Wrap(
                spacing: 6,
                children: [
                  for (final k in Change.values)
                    if (kinds.contains(k))
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: (k == Change.vowels ? gold : scheme.primary)
                              .withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(label(k),
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: k == Change.vowels
                                    ? accent(context)
                                    : scheme.primary)),
                      ),
                ],
              ),
            ),
            _Side(
              controller: controller,
              riwaya: Riwaya.hafs,
              sura: sura,
              aya: card.hafsAya,
              text: hafs[card.hafsAya] ?? '',
              places: [
                for (final (d, cmp) in card.places)
                  (
                    words: [
                      for (final (a, w) in d.hafsWords)
                        if (a == card.hafsAya) w
                    ],
                    parts: cmp.a
                  ),
              ],
            ),
            Divider(
                height: 1,
                indent: 14,
                endIndent: 14,
                color: scheme.outlineVariant),
            _Side(
              controller: controller,
              riwaya: Riwaya.doori,
              sura: sura,
              aya: card.dooriAya,
              text: doori[card.dooriAya] ?? '',
              places: [
                for (final (d, cmp) in card.places)
                  (
                    words: [
                      for (final (a, w) in d.dooriWords)
                        if (a == card.dooriAya) w
                    ],
                    parts: cmp.b
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A place in an ayah: its words (counted from 0), and its letters with the
/// ones that differ marked.
typedef _Place = ({List<int> words, List<(String, bool)> parts});

/// One riwaya's whole ayah, what differs in colour; a tap reads it there.
class _Side extends StatelessWidget {
  const _Side(
      {required this.controller,
      required this.riwaya,
      required this.sura,
      required this.aya,
      required this.text,
      required this.places});
  final AppController controller;
  final Riwaya riwaya;
  final int sura, aya;
  final String text;
  final List<_Place> places;

  /// The ayah as spans: each place's letters, coloured where they differ;
  /// should its words not be written as the place has them, the words
  /// whole.
  TextSpan _span(String shown, TextStyle style, Color numbers, Color mark) {
    final ranges = wordRanges(shown);
    final pieces = <(int, int, List<(String, bool)>)>[];
    for (final p in places) {
      final w = p.words.where((w) => w < ranges.length).toList()..sort();
      if (w.isEmpty) continue;
      final s = ranges[w.first].$1, e = ranges[w.last].$2;
      final joined = p.parts.map((x) => x.$1).join();
      pieces.add(shown.substring(s, e) == joined
          ? (s, e, p.parts)
          : (s, e, [(shown.substring(s, e), true)]));
    }
    pieces.sort((a, b) => a.$1.compareTo(b.$1));
    final children = <InlineSpan>[];
    var at = 0;
    for (final (s, e, parts) in pieces) {
      if (s < at) continue;
      if (s > at) {
        children.add(quranSpan(shown.substring(at, s), const TextStyle(), numbers));
      }
      for (final (t, differs) in parts) {
        // only the colour: another weight would break the joined letters
        children.add(
            TextSpan(text: t, style: differs ? TextStyle(color: mark) : null));
      }
      at = e;
    }
    if (at < shown.length) {
      children.add(quranSpan(shown.substring(at), const TextStyle(), numbers));
    }
    return TextSpan(style: style, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final main = riwaya == Riwaya.doori;
    return InkWell(
      onTap: () =>
          openReader(context, controller, sura: sura, aya: aya, riwaya: riwaya),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${context.t(riwaya.name)} · $sura:$aya',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: main ? accent(context) : scheme.onSurfaceVariant)),
            const SizedBox(height: 4),
            RiwayaScope(
              riwaya: riwaya,
              child: Builder(builder: (context) {
                final style = quranStyle(context,
                    size: 24, color: scheme.onSurface, height: 1.9);
                return Text.rich(
                  _span(riwaya.show(text), style, scheme.primary,
                      diffColor(context)),
                  textAlign: TextAlign.justify,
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
