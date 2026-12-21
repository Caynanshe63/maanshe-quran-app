import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/somali_search.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'reader_common.dart';

/// One field for everything in the Quran (works offline): a word of the
/// Somali meaning, words of the Arabic text, a surah, an ayah, a page, a juz.
class SearchScreen extends StatefulWidget {
  const SearchScreen(
      {super.key, required this.controller, this.riwaya = Riwaya.doori});
  final AppController controller;

  /// In whose text the Arabic is looked for, and where what is found opens.
  final Riwaya riwaya;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _limit = 300;
  final _input = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _busy = false;

  // What was found; null before anything is looked for.
  List<FoundPlace>? _places;
  List<SearchHit> _arabic = const [];
  List<MeaningHit> _somali = const [];

  AppController get c => widget.controller;
  Riwaya get r => widget.riwaya;
  static bool _isArabic(String s) => RegExp('[\u0621-\u064A]').hasMatch(s);

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    final turned = _isArabic(v) != _isArabic(_query);
    _query = v;
    if (turned) setState(() {}); // the side the words begin at
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _run);
  }

  void _use(String example) {
    _input.text = example;
    _onChanged(example);
    FocusScope.of(context).unfocus();
  }

  Future<void> _run() async {
    final q = _query;
    if (q.trim().isEmpty) {
      setState(() {
        _places = null;
        _busy = false;
      });
      return;
    }
    setState(() => _busy = true);
    final places = await findPlaces(c.surahs, q, riwaya: r);
    final arabic = _isArabic(q) && normalizeArabic(q).length >= 2
        ? await r.quran.search(q, limit: _limit)
        : const <SearchHit>[];
    final somali = _isArabic(q) || RegExp(r'\d').hasMatch(q)
        ? const <MeaningHit>[]
        : await SomaliSearch.instance.search(q, limit: _limit);
    if (!mounted || q != _query) return;
    setState(() {
      _places = places;
      _arabic = arabic;
      _somali = somali;
      _busy = false;
    });
  }

  Widget _start(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Text(
            context.t(
                'Write a word in Somali or Arabic, the name of a surah, an ayah or a page.'),
            style: TextStyle(
                fontSize: 16, height: 1.5, color: scheme.onSurfaceVariant)),
        const SizedBox(height: 18),
        Text(context.t('For example'),
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: accent(context))),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in [
              'samir',
              'Yaasiin',
              '2:255',
              context.t('page {0}', [50]),
              'الرحمن',
            ])
              ActionChip(
                label: Text(e, style: const TextStyle(fontSize: 16)),
                onPressed: () => _use(e),
              ),
          ],
        ),
      ],
    );
  }

  Widget _place(BuildContext context, FoundPlace f) {
    final surah = c.surah(f.sura);
    final ref = '${surah.nameEn} ${f.sura}:${f.aya}';
    final (IconData icon, String title, String under) = switch (f.kind) {
      PlaceKind.surah => (
          Icons.menu_book_outlined,
          surah.nameEn,
          '${context.t('Surah {0}', [f.number])} · '
              '${context.t('page {0}', [surah.page])}'
        ),
      PlaceKind.page => (
          Icons.auto_stories_outlined,
          context.t('Page {0}', [f.number]),
          ref
        ),
      PlaceKind.juz => (
          Icons.donut_large_outlined,
          context.t('Juz {0}', [f.number]),
          ref
        ),
      PlaceKind.ayah => (
          Icons.format_quote_rounded,
          ref,
          context.t(f.riwaya.name)
        ),
    };
    return Tile(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: ListTile(
        leading: Icon(icon, color: accent(context)),
        title: Text(title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        subtitle: Text(under),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            openReader(context, c, sura: f.sura, aya: f.aya, riwaya: f.riwaya),
      ),
    );
  }

  Widget _meaning(BuildContext context, MeaningHit h) {
    final scheme = Theme.of(context).colorScheme;
    final spans = <TextSpan>[];
    var at = 0;
    for (final (from, to) in h.found) {
      if (from < at) continue;
      spans.add(TextSpan(text: h.text.substring(at, from)));
      spans.add(TextSpan(
          text: h.text.substring(from, to),
          style: TextStyle(
              color: accent(context), fontWeight: FontWeight.w700)));
      at = to;
    }
    spans.add(TextSpan(text: h.text.substring(at)));
    final aya = r == Riwaya.hafs ? h.hafsAya : h.aya;
    final hafs = h.hafsAya == aya
        ? ''
        : ' · ${context.t('Hafs')} ${h.sura}:${h.hafsAya}';
    return Tile(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: InkWell(
        onTap: () => openReader(context, c, sura: h.sura, aya: aya, riwaya: r),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${c.surah(h.sura).nameEn} ${h.sura}:$aya$hafs',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: accent(context))),
              const SizedBox(height: 5),
              Text.rich(TextSpan(children: spans),
                  style: TextStyle(
                      fontSize: 17, height: 1.5, color: scheme.onSurface)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ayah(BuildContext context, SearchHit h) {
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: ListTile(
        onTap: () => openReader(context, c,
            sura: h.ayah.sura, aya: h.ayah.aya, riwaya: r),
        title: Text(
          r.show(h.ayah.text),
          textDirection: TextDirection.rtl,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: quranStyle(context,
              size: 22, height: 1.7, color: scheme.onSurface),
        ),
        subtitle: Text(
          '${h.surahName} · ${h.ayah.sura}:${h.ayah.aya}'
          ' · ${context.t('page {0}', [h.ayah.page])}',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: scheme.primary),
        ),
      ),
    );
  }

  Widget _results(BuildContext context, List<FoundPlace> places) {
    final hits = _arabic.length + _somali.length;
    if (places.isEmpty && hits == 0) {
      return Center(child: Text(context.t('No matches')));
    }
    return ListView.builder(
      key: ObjectKey(places), // another search starts at the top
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
      itemCount: places.length + (hits == 0 ? 0 : hits + 1),
      itemBuilder: (context, i) {
        if (i < places.length) return _place(context, places[i]);
        final n = i - places.length;
        if (n == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
            child: Text(
              hits >= _limit
                  ? context.t('First 300 ayat')
                  : context.t('{0} ayat', [hits]),
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          );
        }
        return _arabic.isNotEmpty
            ? _ayah(context, _arabic[n - 1])
            : _meaning(context, _somali[n - 1]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bar = Theme.of(context).appBarTheme.foregroundColor;
    final places = _places;
    return Scaffold(
      backgroundColor: readingPage(context),
      appBar: AppBar(
        title: TextField(
          controller: _input,
          autofocus: true,
          autocorrect: false,
          textDirection:
              _isArabic(_query) ? TextDirection.rtl : TextDirection.ltr,
          onChanged: _onChanged,
          cursorColor: bar,
          style: TextStyle(color: bar, fontSize: 19),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: [
              if (r == Riwaya.hafs) context.t('Hafs'),
              context.t('Word, surah, 2:255…'),
            ].join(' · '),
            hintStyle: TextStyle(color: bar?.withValues(alpha: .6)),
          ),
        ),
        // Always present (only its content changes), so the AppBar keeps the
        // same structure and the search field is never rebuilt/cleared.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: _busy
              ? const LinearProgressIndicator(minHeight: 2)
              : const SizedBox(height: 2),
        ),
      ),
      body: RiwayaScope(
          riwaya: r,
          child:
              places == null ? _start(context) : _results(context, places)),
    );
  }
}
