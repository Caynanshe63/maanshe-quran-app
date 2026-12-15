import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../db/app_database.dart';
import '../models/surah.dart';
import '../widgets/mushaf_page.dart';
import '../widgets/finish_wird.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import '../l10n.dart';

/// Mushaf style: 604 pages of digital Uthmani text, swiped right-to-left
/// like a printed mushaf. With [wird] only the pages of today's wird are
/// there, and the last one has the Finish button.
class MushafScreen extends StatefulWidget {
  const MushafScreen(
      {super.key,
      required this.controller,
      required this.initialPage,
      this.wird = false});
  final AppController controller;
  final int initialPage;
  final bool wird;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  final _quran = QuranRepository.instance;
  late final PageController _pager;
  // First and last page offered. Kept here: finishing moves the wird on.
  int _min = 1, _max = totalPages;
  String? _upTo;
  late int _page;
  Ayah? _first; // first ayah on the current page
  bool _bookmarked = false;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    if (widget.wird) {
      final w = c.wird;
      _min = w.from!.page;
      _max = w.endPage;
      if (w.endsMidPage) _upTo = '${w.to!.sura}:${w.to!.aya}';
    }
    _page = widget.initialPage.clamp(_min, _max);
    _pager = PageController(initialPage: _page - _min);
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
    if (widget.wird) {
      c.wird.seen(c.position.sura, c.position.aya, page: page);
    }
  }

  void _goTo(int page) {
    final p = page.clamp(_min, _max);
    if ((p - _page).abs() <= 2) {
      _pager.animateToPage(p - _min,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _pager.jumpToPage(p - _min);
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

  /// "Page 61 / 604 · Juz 3"; in the wird "3 / 20 · Page 61 · Juz 3".
  String _position(BuildContext context) {
    final page = context.t('Page {0}', [_page]);
    return [
      if (widget.wird) ...[
        '${_page - _min + 1} / ${_max - _min + 1}',
        page,
      ] else
        '$page / $totalPages',
      if (_first != null) context.t('Juz {0}', [_first!.juz]),
    ].join('  ·  ');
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
          ModeToggleButton(controller: c, wird: widget.wird),
          IconButton(
            tooltip: context.t('Text size'),
            icon: const Icon(Icons.format_size),
            onPressed: () => _showDisplay(context, c),
          ),
        ],
      ),
      body: SafeArea(
        child: PageView.builder(
          controller: _pager,
          reverse: true, // right-to-left, like a printed mushaf
          itemCount: _max - _min + 1,
          onPageChanged: (i) => _onPage(_min + i),
          itemBuilder: (context, i) => _PageItem(controller: c, page: _min + i),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
              border: Border(top: BorderSide(color: scheme.outlineVariant))),
          child: Row(
            children: [
              // The last page of the wird has Finish in place of "next".
              if (widget.wird && _page == _max)
                Expanded(child: FinishWirdButton(controller: c, upTo: _upTo))
              else ...[
                IconButton(
                  tooltip: context.t('Next page'),
                  onPressed: _page < _max ? () => _goTo(_page + 1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final p = await askNumber(context,
                          title: context.t('Go to page'),
                          initial: _page,
                          min: _min,
                          max: _max);
                      if (p != null) _goTo(p);
                    },
                    child: Text(_position(context),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              IconButton(
                tooltip: context.t('Previous page'),
                onPressed: _page > _min ? () => _goTo(_page - 1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text size and dark mode; the page behind stays visible and follows.
Future<void> _showDisplay(BuildContext context, AppController c) =>
    showModalBottomSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      showDragHandle: true,
      elevation: 12,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PageZoomRow(controller: c),
            ValueListenableBuilder<bool>(
              valueListenable: c.dark,
              builder: (context, dark, _) => SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(context.t('Dark mode')),
                value: dark,
                onChanged: (_) => c.toggleDark(),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

class _PageItem extends StatelessWidget {
  const _PageItem({required this.controller, required this.page});
  final AppController controller;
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
              Expanded(
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (_, __) => MushafPage(
                      pageNumber: page,
                      lines: lines,
                      zoom: controller.pageZoom),
                ),
              ),
              const SizedBox(height: 2),
              Text(arabicDigits(page),
                  style: TextStyle(color: muted, fontSize: 13)),
            ],
          ),
        );
      },
    );
  }
}
