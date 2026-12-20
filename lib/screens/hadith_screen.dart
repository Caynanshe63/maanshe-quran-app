import 'package:flutter/material.dart';

import '../data/hadith.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets/tile.dart';

void openHadiths(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const HadithScreen()));

void openHadith(BuildContext context, Hadith h) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => HadithReader(hadith: h)));

/// The Somali hadith of HadeethEnc.com: the main categories, and a search.
class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  final _main = Hadiths.instance.categories();
  String _query = '';
  Future<List<Hadith>>? _found;

  void _search(String q) => setState(() {
        _query = q;
        _found = q.trim().length < 2 ? null : Hadiths.instance.search(q);
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('Hadith'))),
        body: ListView(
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
              FutureBuilder(
                future: _main,
                builder: (context, snap) => Column(
                  children: [
                    for (final c in snap.data ?? const <HadithCategory>[])
                      _CategoryTile(category: c),
                  ],
                ),
              ),
          ],
        ),
      );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});
  final HadithCategory category;

  @override
  Widget build(BuildContext context) => Tile(
        margin: const EdgeInsets.only(bottom: 8),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => _CategoryScreen(category: category))),
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          leading: const IconBadge(Icons.auto_stories_rounded),
          title: Text(category.title,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          trailing: Icon(Icons.chevron_right,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
}

/// A category: the ones under it, then its own hadith.
class _CategoryScreen extends StatelessWidget {
  const _CategoryScreen({required this.category});
  final HadithCategory category;

  @override
  Widget build(BuildContext context) {
    final under = Hadiths.instance.categories(category.id);
    final own = Hadiths.instance.inCategory(category.id);
    return Scaffold(
      appBar: AppBar(title: Text(category.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          // the categories under this one, then its own hadith, each under
          // a name of its own so the two are not taken for each other
          FutureBuilder(
            future: under,
            builder: (context, snap) {
              final list = snap.data ?? const <HadithCategory>[];
              if (list.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Section(context.t('Categories'), list.length),
                  for (final c in list) _CategoryTile(category: c),
                  const SizedBox(height: 10),
                ],
              );
            },
          ),
          FutureBuilder(
            future: own,
            builder: (context, snap) => (snap.data ?? const []).isEmpty
                ? const SizedBox.shrink()
                : _Section(context.t('Hadiths'), snap.data!.length),
          ),
          _HadithList(future: own),
        ],
      ),
    );
  }
}

/// The name over a part of a category's page, and how many are in it.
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
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Container(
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
            ),
          ],
        ),
      );
}

class _HadithList extends StatelessWidget {
  const _HadithList({required this.future});
  final Future<List<Hadith>> future;

  /// The first words of the Arabic, to tell apart two with one title.
  static String _opening(String arabic) {
    final words = arabic.split(RegExp(r'\s+'));
    return words.length <= 9 ? arabic : '${words.take(9).join(' ')} …';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Future.wait([future, Hadiths.instance.sameTitle()]),
        builder: (context, snap) {
          if (snap.data == null) return const SizedBox.shrink();
          final list = snap.data![0] as List<Hadith>;
          final same = snap.data![1] as Set<int>;
          final scheme = Theme.of(context).colorScheme;
          return Column(
            children: [
              for (final h in list)
                Tile(
                  margin: const EdgeInsets.only(bottom: 8),
                  onTap: () => openHadith(context, h),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                    child: Row(
                      children: [
                        const IconBadge(Icons.format_quote_rounded, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(h.title,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 17, height: 1.4)),
                              if (same.contains(h.id) && h.arabic.isNotEmpty)
                                Text(_opening(h.arabic),
                                    key: Key('opening${h.id}'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                        fontFamily: arabicUiFont,
                                        fontSize: 17,
                                        height: 1.7,
                                        color: accent(context))),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right,
                            color: scheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

/// One hadith: the Arabic, the Somali, the explanation and what it teaches.
class HadithReader extends StatelessWidget {
  const HadithReader({super.key, required this.hadith});
  final Hadith hadith;

  @override
  Widget build(BuildContext context) {
    final h = hadith;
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
      body: SelectionArea(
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
