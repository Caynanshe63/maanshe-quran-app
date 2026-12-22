import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import '../differ.dart';
import '../main.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../widgets/pill_tabs.dart';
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

  /// The juz are shown, not the surahs.
  bool _juz = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.riwaya;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(r.name)),
        actions: [
          IconButton(
            tooltip: context.t('Search the Quran'),
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SearchScreen(controller: c, riwaya: r))),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final header = ListenableBuilder(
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
                                      fontSize: 14, color: onBarSoft(context))),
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
          );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: PillTabs(
                  names: [context.t('Surahs'), context.t('Juz')],
                  selected: _juz ? 1 : 0,
                  onSelected: (i) => setState(() => _juz = i == 1),
                ),
              ),
              Expanded(
                child: _juz
                    ? JuzList(controller: c, riwaya: r, header: header)
                    : SurahList(
                        header: header,
                        surahs: c.surahsOf(r),
                        onPick: (s) =>
                            openReader(context, c, sura: s.number, riwaya: r),
                      ),
              ),
            ],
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
          final surahs = [
            for (final s in c.surahs)
              if (counts.containsKey(s.number)) s
          ];
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            itemCount: surahs.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                  child: Text(
                    context.t(
                        'Ad-Duri and Hafs differ in {0} ayat of {1} surahs. Tap a surah to see them.',
                        [total, surahs.length]),
                    style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: scheme.onSurfaceVariant),
                  ),
                );
              }
              final s = surahs[i - 1];
              return Tile(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  key: Key('diff${s.number}'),
                  contentPadding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                  horizontalTitleGap: 12,
                  leading: NumberBox('${s.number}'),
                  title: Text(s.nameEn,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  subtitle: Text(context.t('{0} ayat', [counts[s.number]]),
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                  trailing: Text(s.nameAr,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: arabicUiFont,
                          fontSize: 26,
                          color: accent(context))),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => _SurahDifferences(
                          controller: c, surah: s, surahs: surahs))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SurahDifferences extends StatefulWidget {
  const _SurahDifferences(
      {required this.controller, required this.surah, required this.surahs});
  final AppController controller;
  final Surah surah;
  final List<Surah> surahs; // those with differences

  Surah? get next {
    final i = surahs.indexOf(surah) + 1;
    return i < surahs.length ? surahs[i] : null;
  }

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

/// The differences of a surah ayah by ayah: each card has the words that
/// differ, large and side by side, and the ayah they are in.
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
    return [
      for (final MapEntry(key: (da, ha), value: places) in cards.entries)
        (dooriAya: da, hafsAya: ha, places: places),
    ];
  }();
  Map<int, String> _doori = const {};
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
          final next = widget.next;
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            itemCount: shown.length + (next == null ? 1 : 2),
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
              if (next != null && i > shown.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: FilledButton.icon(
                    key: const Key('nextSurah'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        backgroundColor: gold,
                        foregroundColor: onGold),
                    onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                            builder: (_) => _SurahDifferences(
                                controller: widget.controller,
                                surah: next,
                                surahs: widget.surahs))),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(context.t('Next surah: {0}', [next.nameEn])),
                  ),
                );
              }
              return _AyahCard(
                controller: widget.controller,
                sura: _sura,
                card: shown[i - 1],
                text: _doori[shown[i - 1].dooriAya] ?? '',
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
      required this.text});
  final AppController controller;
  final int sura;
  final _AyahPlaces card;
  final String text; // the ayah in Ad-Duri

  /// Half of the card: how [r] has the place, large. A tap reads it there.
  Widget _word(
      BuildContext context, Riwaya r, int aya, List<(String, bool)> parts,
      {required bool named}) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: () =>
            openReader(context, controller, sura: sura, aya: aya, riwaya: r),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
          child: Column(
            children: [
              if (named)
                Text('${context.t(r.name)} · $sura:$aya',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: r == Riwaya.doori
                            ? accent(context)
                            : scheme.onSurfaceVariant)),
              if (parts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(context.t('Not in it'),
                      style: TextStyle(
                          fontSize: 14, color: scheme.onSurfaceVariant)),
                )
              else
                RiwayaScope(
                  riwaya: r,
                  child: Builder(
                    builder: (context) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                            style: quranStyle(context,
                                size: 36, color: scheme.onSurface, height: 1.8),
                            children: [
                              for (final (t, differs) in parts)
                                TextSpan(
                                    text: t,
                                    style: differs
                                        ? TextStyle(color: diffColor(context))
                                        : null),
                            ]),
                        maxLines: 1,
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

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
            const SizedBox(height: 6),
            for (final (i, (_, cmp)) in card.places.indexed)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _word(context, Riwaya.doori, card.dooriAya, cmp.b,
                        named: i == 0),
                    VerticalDivider(
                        width: 1,
                        indent: 6,
                        endIndent: 6,
                        color: scheme.outlineVariant),
                    _word(context, Riwaya.hafs, card.hafsAya, cmp.a,
                        named: i == 0),
                  ],
                ),
              ),
            Divider(
                height: 13,
                indent: 14,
                endIndent: 14,
                color: scheme.outlineVariant),
            _Ayah(
              controller: controller,
              sura: sura,
              aya: card.dooriAya,
              text: text,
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

/// The whole ayah in Ad-Duri, what differs in colour; a tap reads it there.
class _Ayah extends StatelessWidget {
  const _Ayah(
      {required this.controller,
      required this.sura,
      required this.aya,
      required this.text,
      required this.places});
  final AppController controller;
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
        children
            .add(quranSpan(shown.substring(at, s), const TextStyle(), numbers));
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
    return InkWell(
      onTap: () => openReader(context, controller,
          sura: sura, aya: aya, riwaya: Riwaya.doori),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: Text.rich(
          _span(
              Riwaya.doori.show(text),
              quranStyle(context,
                  size: 22, color: scheme.onSurface, height: 1.9),
              scheme.primary,
              diffColor(context)),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      ),
    );
  }
}

/// The first two words of [text], the ayah a juz begins with; a juz is
/// known by them. The ayah numbers and the sign of a quarter (۞) are left
/// out.
String juzOpening(String text) => text
    .replaceAll('۞', '')
    .split(RegExp('[ \u00A0]'))
    .where((w) => w.isNotEmpty && !RegExp(r'^[٠-٩]+$').hasMatch(w))
    .take(2)
    .join(' ');

/// The thirty juz of a riwaya: where each begins. The one read now is marked.
class JuzList extends StatefulWidget {
  const JuzList(
      {super.key,
      required this.controller,
      required this.riwaya,
      required this.header});
  final AppController controller;
  final Riwaya riwaya;
  final Widget header;

  @override
  State<JuzList> createState() => _JuzListState();
}

class _JuzListState extends State<JuzList> {
  late final Future<List<Ayah>> _starts = Future.wait(
      [for (var j = 1; j <= 30; j++) widget.riwaya.quran.firstOfJuz(j)]);

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, r = widget.riwaya;
    final soft = Theme.of(context).colorScheme.onSurfaceVariant;
    return FutureBuilder(
      future: _starts,
      builder: (context, snap) {
        final starts = snap.data ?? const <Ayah>[];
        return ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            final pos = c.positionOf(r);
            // the last juz that begins before the place read now
            final now = starts.lastIndexWhere((a) =>
                a.sura < pos.sura || (a.sura == pos.sura && a.aya <= pos.aya));
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                widget.header,
                const SizedBox(height: 14),
                for (final (i, a) in starts.indexed)
                  Tile(
                    key: Key('juz${i + 1}'),
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    color: i == now ? strongColor(context) : null,
                    onTap: () => openReader(context, c,
                        sura: a.sura, aya: a.aya, riwaya: r),
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                      horizontalTitleGap: 12,
                      leading: NumberBox('${i + 1}'),
                      title: Text(context.t('Juz {0}', [i + 1]),
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          i == now
                              ? context.t('You are reading here')
                              : '${c.surahOf(r, a.sura).nameEn} ${a.sura}:${a.aya} · '
                                  '${context.t('page {0}', [a.page])}',
                          style: TextStyle(color: soft)),
                      // the words it begins with, as printed in the mushaf
                      trailing: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(juzOpening(r.show(a.text)),
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                  fontFamily: r.font,
                                  fontSize: 24,
                                  height: 1.6,
                                  color: accent(context))),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
