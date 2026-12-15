import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../db/app_database.dart';
import '../models/surah.dart';
import '../widgets/mushaf_page.dart';
import '../widgets/wird_bar.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import '../l10n.dart';

/// Mushaf style: 604 pages of digital Uthmani text, swiped right-to-left
/// like a printed mushaf.
class MushafScreen extends StatefulWidget {
  const MushafScreen(
      {super.key, required this.controller, required this.initialPage});
  final AppController controller;
  final int initialPage;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  final _quran = QuranRepository.instance;
  late final PageController _pager;
  late int _page;
  Ayah? _first; // first ayah on the current page
  bool _bookmarked = false;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, totalPages);
    _pager = PageController(initialPage: _page - 1);
    _onPage(_page, initial: true);
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _onPage(int page, {bool initial = false}) async {
    setState(() => _page = page);
    final first = await _quran.firstAyahOnPage(page);
    final marked =
        await AppDatabase.instance.isBookmarked(first.sura, first.aya);
    if (!mounted || _page != page) return;
    setState(() {
      _first = first;
      _bookmarked = marked;
    });
    // Keep the exact ayah when the page was opened for it.
    final pos = c.position;
    if (!(initial && pos.page == page)) {
      c.setPosition(first.sura, first.aya, page);
    }
    c.wird.seen(c.position.sura, c.position.aya, page: page);
  }

  void _goTo(int page) {
    final p = page.clamp(1, totalPages);
    if ((p - _page).abs() <= 2) {
      _pager.animateToPage(p - 1,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _pager.jumpToPage(p - 1);
    }
  }

  Future<void> _toggleBookmark() async {
    final f = _first;
    if (f == null) return;
    final now = await AppDatabase.instance.toggleBookmark(f.sura, f.aya, _page);
    if (!mounted) return;
    setState(() => _bookmarked = now);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(now
            ? context.t('Page {0} bookmarked', [_page])
            : context.t('Bookmark removed')),
        duration: const Duration(seconds: 1),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final surah = c.surah(_first?.sura ?? c.surahForPage(_page).number);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text('${surah.nameEn} · ${surah.nameAr}',
            overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: context.t('Search'),
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SearchScreen(controller: c))),
          ),
          IconButton(
            tooltip: context.t('Bookmark'),
            icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _toggleBookmark,
          ),
          ModeToggleButton(controller: c),
          IconButton(
            tooltip: context.t('Dark mode'),
            icon: ValueListenableBuilder<bool>(
              valueListenable: c.dark,
              builder: (_, d, __) =>
                  Icon(d ? Icons.light_mode : Icons.dark_mode),
            ),
            onPressed: c.toggleDark,
          ),
        ],
      ),
      body: SafeArea(
        child: PageView.builder(
          controller: _pager,
          reverse: true, // right-to-left, like a printed mushaf
          itemCount: totalPages,
          onPageChanged: (i) => _onPage(i + 1),
          itemBuilder: (context, i) => _PageItem(page: i + 1),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          WirdBar(controller: c),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant))),
            child: Row(
              children: [
                IconButton(
                  tooltip: context.t('Next page'),
                  onPressed: _page < totalPages ? () => _goTo(_page + 1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final p = await askNumber(context,
                          title: context.t('Go to page'), initial: _page, max: totalPages);
                      if (p != null) _goTo(p);
                    },
                    child: Text(
                      '${context.t('Page {0}', [_page])} / $totalPages'
                      '${_first != null ? '  ·  ${context.t('Juz {0}', [_first!.juz])}' : ''}',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.t('Previous page'),
                  onPressed: _page > 1 ? () => _goTo(_page - 1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _PageItem extends StatelessWidget {
  const _PageItem({required this.page});
  final int page;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return FutureBuilder<List<MushafLine>>(
      future: QuranRepository.instance.page(page),
      builder: (context, snap) {
        final lines = snap.data;
        if (lines == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
          child: Column(
            children: [
              Expanded(child: MushafPage(pageNumber: page, lines: lines)),
              Text(arabicDigits(page),
                  style: TextStyle(color: muted, fontSize: 13)),
            ],
          ),
        );
      },
    );
  }
}
