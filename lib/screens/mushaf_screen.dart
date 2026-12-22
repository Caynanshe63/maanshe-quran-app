import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../data/difference_marks.dart';
import '../widgets/difference_pop.dart';
import '../data/translation.dart';
import '../db/app_database.dart';
import '../data/hizb.dart';
import '../main.dart';
import '../models/surah.dart';
import '../notes.dart';
import '../platform/phone.dart';
import '../riwaya.dart';
import '../widgets/auto_bar.dart';
import '../widgets/tile.dart';
import '../widgets/mushaf_page.dart';
import '../widgets/finish_wird.dart';
import '../widgets/meaning_text.dart';
import 'ayah_actions.dart';
import 'notes_sheet.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'surah_picker.dart';
import '../l10n.dart';
import '../place.dart';

/// Mushaf style: 604 pages of digital Uthmani text, swiped right-to-left
/// like a printed mushaf. With [wird] only the pages of today's wird are
/// there, and the last one has the Finish button.
class MushafScreen extends StatefulWidget {
  const MushafScreen(
      {super.key,
      required this.controller,
      required this.initialPage,
      this.wird = false,
      this.full = false,
      this.riwaya = Riwaya.doori});
  final AppController controller;
  final int initialPage;
  final Riwaya riwaya;
  final bool wird;
  final bool full; // starts in full screen

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final _quran = widget.riwaya.quran;
  bool get _main => widget.riwaya == Riwaya.doori;
  late final PageController _pager;
  // First and last page offered. Kept here: finishing moves the wird on.
  int _min = 1, _max = totalPages;
  String? _upTo;
  late int _page;
  Ayah? _first; // first ayah on the current page
  // The ayah it was opened at, coloured until the page is turned; not when
  // it is the first of the page, which says nothing more than the page.
  (int, int)? _stopped;
  // The last page of the juz, and the hizb (Ad-Duri only: its table is
  // checked against the signs of the mushaf).
  int? _juzEnd;
  int? _hizb;
  // The surah of the title: the one the page was opened for, if it begins
  // further down the page.
  int? _sura;
  bool _bookmarked = false;
  late bool _full = widget.full; // without the bars

  // Enlarging the printed page with two fingers or the buttons.
  final _view = TransformationController();
  final _viewKey = GlobalKey();
  double _scale = 1;
  int _fingers = 0;

  // Turning the pages by itself: seconds on a page at each speed.
  static const _seconds = [240, 180, 140, 110, 90, 70, 55];
  bool _auto = false; // the bar is shown
  Timer? _tick; // while it turns
  final _elapsed = ValueNotifier<double>(0); // of the current page, 0..1

  AppController get c => widget.controller;

  void _startAuto() {
    setState(() => _auto = true);
    _play();
  }

  void _play() {
    _tick?.cancel();
    keepAwake(true);
    const every = Duration(milliseconds: 250);
    _tick = Timer.periodic(every, (_) {
      _elapsed.value += every.inMilliseconds / 1000 / _seconds[c.autoSpeed];
      if (_elapsed.value < 1) return;
      final next = _page + 1;
      _elapsed.value = 0;
      if (next <= _max) _goTo(next);
      // On the last page the bar gives way to the page buttons (and Finish).
      if (next >= _max) _closeAuto();
    });
    setState(() {});
  }

  void _pause() {
    if (_tick == null) return;
    _tick!.cancel();
    _tick = null;
    keepAwake(false);
    if (mounted) setState(() {});
  }

  void _closeAuto() {
    _pause();
    _elapsed.value = 0;
    setState(() => _auto = false);
  }

  /// "1:30" on a page.
  String _perPage(BuildContext context) {
    final s = _seconds[c.autoSpeed];
    return context
        .t('{0} a page', ['${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}']);
  }

  @override
  void initState() {
    super.initState();
    if (_full) Place.instance.update(full: true);
    if (widget.wird) {
      final w = c.wird;
      _min = w.from!.page;
      _max = w.endPage;
      if (w.endsMidPage) _upTo = '${w.to!.sura}:${w.to!.aya}';
    }
    _page = widget.initialPage.clamp(_min, _max);
    _pager = PageController(initialPage: _page - _min);
    _onPage(_page, initial: true);
    _view.addListener(() {
      final s = _view.value.getMaxScaleOnAxis();
      if ((s - _scale).abs() > .005) setState(() => _scale = s);
    });
  }

  bool get _enlarged => _scale > 1.01;

  /// Enlarges around the middle of the screen; 1 shows the whole page.
  void _zoomTo(double scale) {
    final to = scale.clamp(1.0, _maxScale);
    final size = _viewKey.currentContext?.size;
    if (to <= 1.01 || size == null) {
      _view.value = Matrix4.identity();
      return;
    }
    final mid = size.center(Offset.zero);
    final at = _view.toScene(mid);
    double keep(double v, double length) => v.clamp(length * (1 - to), 0.0);
    _view.value = Matrix4.identity()
      ..translateByDouble(keep(mid.dx - at.dx * to, size.width),
          keep(mid.dy - at.dy * to, size.height), 0, 1)
      ..scaleByDouble(to, to, 1, 1);
  }

  void _setFull(bool on) {
    setState(() => _full = on);
    Place.instance.update(full: on);
    hidePhoneBars(on);
  }

  void _touch(int change) {
    final before = _fingers;
    _fingers = (_fingers + change).clamp(0, 10);
    // Two fingers zoom: the pages must not be swiped meanwhile.
    if ((before > 1) != (_fingers > 1)) setState(() {});
  }

  @override
  void dispose() {
    if (_tick != null) keepAwake(false);
    _tick?.cancel();
    _elapsed.dispose();
    _pager.dispose();
    _view.dispose();
    if (_full) hidePhoneBars(false);
    super.dispose();
  }

  Future<void> _onPage(int page, {bool initial = false}) async {
    setState(() => _page = page);
    _elapsed.value = 0; // a whole time on the new page
    _checkNotes(page);
    // The pages beside it are ready before they are swiped to.
    for (final p in [page + 1, page - 1]) {
      if (p >= _min && p <= _max) _quran.page(p);
    }
    if (!initial) _zoomTo(1);
    final first = await _quran.firstAyahOnPage(page);
    final marked = await AppDatabase.instance
        .isBookmarked(first.sura, first.aya, widget.riwaya);
    final juzEnd = await _lastPageOfJuz(first.juz);
    if (!mounted || _page != page) return;
    // Keep the exact ayah when the page was opened for it.
    final pos = c.positionOf(widget.riwaya);
    final exact = initial && pos.page == page;
    setState(() {
      _first = first;
      _sura = exact ? pos.sura : first.sura;
      _bookmarked = marked;
      _juzEnd = juzEnd;
      _hizb = _main ? hizbOf(first.sura, first.aya) : null;
      _stopped = exact && (pos.sura, pos.aya) != (first.sura, first.aya)
          ? (pos.sura, pos.aya)
          : null;
    });
    if (!exact) {
      c.setPositionOf(widget.riwaya, first.sura, first.aya, page);
    }
    if (widget.wird) {
      c.wird.seen(c.position.sura, c.position.aya, page: page);
    }
  }

  /// The page the juz [juz] ends on: the page before the next juz, or the
  /// page the next juz begins on when it begins further down it.
  Future<int> _lastPageOfJuz(int juz) async {
    if (juz >= 30) return totalPages;
    final next = await _quran.firstOfJuz(juz + 1);
    final top = await _quran.firstAyahOnPage(next.page);
    return (top.sura, top.aya) == (next.sura, next.aya)
        ? next.page - 1
        : next.page;
  }

  /// "Hizb 5 · 6 pages left in the juz", under the page number.
  String _more(BuildContext context) {
    final end = _juzEnd;
    return [
      if (_hizb != null) context.t('Hizb {0}', [_hizb!]),
      if (end != null)
        end <= _page
            ? context.t('Last page of the juz')
            : context.t('{0} pages left in the juz', [end - _page]),
    ].join('  ·  ');
  }

  bool _hasNotes = false; // to an ayah of this page

  Future<void> _checkNotes(int page) async {
    await Notes.instance.loadOnce();
    final ayat = await _quran.ayahsOnPage(page);
    if (!mounted || _page != page) return;
    setState(() => _hasNotes = ayat
        .any((a) => Notes.instance.of(a.sura, a.aya, widget.riwaya) != null));
  }

  void _goTo(int page) {
    final p = page.clamp(_min, _max);
    _zoomTo(1);
    if ((p - _page).abs() <= 2) {
      _pager.animateToPage(p - _min,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _pager.jumpToPage(p - _min);
    }
  }

  /// The ayah read now: the one the page was opened for, or its first.
  (int, int) get _at {
    final pos = c.positionOf(widget.riwaya);
    if (pos.page == _page) return (pos.sura, pos.aya);
    return (_first?.sura ?? 1, _first?.aya ?? 1);
  }

  Future<void> _pickSurah() async {
    final n = await pickSurah(context, c, riwaya: widget.riwaya);
    if (n == null || !mounted) return;
    openReader(context, c, sura: n, replace: true, riwaya: widget.riwaya);
  }

  Future<void> _openNotes() async {
    await showPageNotes(context, c, _page, widget.riwaya);
    _checkNotes(_page);
  }

  void _onMenu(String v) {
    switch (v) {
      case 'riwaya':
        final (sura, aya) = _at;
        openInOther(context, c, from: widget.riwaya, sura: sura, aya: aya);
      case 'search':
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) =>
                SearchScreen(controller: c, riwaya: widget.riwaya)));
      case 'notes':
        _openNotes();
      case 'night':
        c.toggleNightReading();
    }
  }

  void _otherMode() {
    final (sura, aya) = _at;
    openInOtherMode(context, c,
        riwaya: widget.riwaya, sura: sura, aya: aya, wird: widget.wird);
  }

  bool _opening = false; // an ayah that was tapped

  /// What can be done with an ayah; not while the pages turn by themselves.
  Future<void> _openAyah(int sura, int aya) async {
    if (_auto || _opening) return;
    _opening = true;
    try {
      final a = await _quran.ayah(sura, aya);
      final all = await Translation.instance.surah(widget.riwaya, sura);
      final marked =
          await AppDatabase.instance.isBookmarked(sura, aya, widget.riwaya);
      if (a == null || !mounted) return;
      await showAyahActions(context, c,
          ayah: a,
          riwaya: widget.riwaya,
          meanings: all[aya] ?? const [],
          bookmarked: marked,
          onBookmark: () => _markAyah(a),
          onNote: () async {
            await editNote(context, c, sura, aya, widget.riwaya);
            if (mounted) _checkNotes(_page);
          });
    } finally {
      _opening = false;
    }
  }

  Future<void> _markAyah(Ayah a) async {
    final now = await AppDatabase.instance
        .toggleBookmark(a.sura, a.aya, a.page, widget.riwaya);
    if (!mounted) return;
    // the sign of the page is that of its first ayah
    if (_first?.sura == a.sura && _first?.aya == a.aya) {
      setState(() => _bookmarked = now);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(now
            ? context.t('Ayah {0} bookmarked', [a.aya])
            : context.t('Bookmark removed')),
        duration: const Duration(seconds: 1),
      ));
  }

  Future<void> _toggleBookmark() async {
    final f = _first;
    if (f == null) return;
    final now = await AppDatabase.instance
        .toggleBookmark(f.sura, f.aya, _page, widget.riwaya);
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

  Widget _pages() => Listener(
        onPointerDown: (_) => _touch(1),
        onPointerUp: (_) => _touch(-1),
        onPointerCancel: (_) => _touch(-1),
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            // Larger text flows and scrolls instead.
            final printed = c.pageZoom == 1;
            if (!printed && _enlarged) {
              scheduleMicrotask(() {
                if (mounted) _zoomTo(1);
              });
            }
            return InteractiveViewer(
              key: _viewKey,
              transformationController: _view,
              maxScale: _maxScale,
              minScale: 1,
              panEnabled: _enlarged,
              scaleEnabled: printed,
              child: PageView.builder(
                controller: _pager,
                reverse: true, // right-to-left, like a printed mushaf
                physics: _enlarged || (printed && _fingers > 1)
                    ? const NeverScrollableScrollPhysics()
                    : null,
                itemCount: _max - _min + 1,
                onPageChanged: (i) => _onPage(_min + i),
                itemBuilder: (context, i) => _PageItem(
                    controller: c,
                    page: _min + i,
                    riwaya: widget.riwaya,
                    stopped: _min + i == _page ? _stopped : null,
                    onAyah: _openAyah),
              ),
            );
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final surah = c.surahOf(
        widget.riwaya, _sura ?? (_main ? c.surahForPage(_page).number : 1));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: _full
          ? null
          : AppBar(
              titleSpacing: 0,
              title: ReaderTitle(
                surah: '${surah.nameEn} · ${surah.nameAr}',
                riwaya: widget.riwaya,
                onTap: widget.wird ? null : _pickSurah,
              ),
              actions: [
                // Shown where there is a note; to write one is in the menu.
                if (_hasNotes)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: context.t('Notes'),
                    icon: Icon(Icons.edit_note, color: accent(context)),
                    onPressed: _openNotes,
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: context.t('Bookmark'),
                  icon: Icon(
                      _bookmarked ? Icons.bookmark : Icons.bookmark_border),
                  onPressed: _toggleBookmark,
                ),
                IconButton(
                  key: const Key('meaning'),
                  visualDensity: VisualDensity.compact,
                  tooltip: context.t('Somali translation'),
                  icon: const Icon(Icons.translate),
                  onPressed: () => _showMeanings(context, widget.riwaya, _page),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: context.t('Text size'),
                  icon: const Icon(Icons.format_size),
                  onPressed: () => _showDisplay(context, c,
                      zoomIn: () => _zoomTo(1.5),
                      fullScreen: () => _setFull(true),
                      byAyah: _otherMode),
                ),
                PopupMenuButton<String>(
                  key: const Key('readerMenu'),
                  onSelected: _onMenu,
                  itemBuilder: (_) => [
                    if (!widget.wird)
                      PopupMenuItem(
                          value: 'riwaya',
                          child: Text(context.t('Read in {0}',
                              [context.t(otherRiwaya(widget.riwaya).name)]))),
                    PopupMenuItem(
                        value: 'search', child: Text(context.t('Search'))),
                    PopupMenuItem(
                        value: 'notes', child: Text(context.t('Notes'))),
                    CheckedPopupMenuItem(
                        value: 'night',
                        checked: c.nightReading,
                        child: Text(context.t('Night reading'))),
                  ],
                ),
              ],
            ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _pages()),
            if (_enlarged)
              Align(
                alignment: Alignment.bottomCenter,
                child: _ZoomBar(scale: _scale, onZoom: _zoomTo),
              ),
            if (_full)
              Positioned(
                right: 4,
                bottom: 4,
                child: ExitFullScreenButton(onPressed: () => _setFull(false)),
              ),
          ],
        ),
      ),
      // Finish stays within reach in full screen.
      bottomNavigationBar: _auto
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Center(
                  heightFactor: 1,
                  child: ListenableBuilder(
                    listenable: c,
                    builder: (context, _) => AutoBar(
                      playing: _tick != null,
                      speed: c.autoSpeed,
                      speeds: AppController.autoSpeeds,
                      label: _perPage(context),
                      progress: _elapsed,
                      onPlay: () => _tick == null ? _play() : _pause(),
                      onSpeed: c.setAutoSpeed,
                      onClose: _closeAuto,
                    ),
                  ),
                ),
              ),
            )
          : _full && !(widget.wird && _page == _max)
              ? null
              : SafeArea(
                  top: false,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        border: Border(
                            top: BorderSide(color: scheme.outlineVariant))),
                    child: Row(
                      children: [
                        // The last page of the wird has Finish in place of "next".
                        if (widget.wird && _page == _max)
                          Expanded(
                              child:
                                  FinishWirdButton(controller: c, upTo: _upTo))
                        else ...[
                          IconButton(
                            tooltip: context.t('Next page'),
                            onPressed:
                                _page < _max ? () => _goTo(_page + 1) : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          IconButton(
                            key: const Key('auto'),
                            tooltip: context.t('Turn pages by itself'),
                            onPressed:
                                _auto || _page >= _max ? null : _startAuto,
                            icon: const Icon(Icons.play_circle_outline),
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
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_position(context),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  if (_more(context).isNotEmpty)
                                    Text(_more(context),
                                        key: const Key('juzLeft'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: scheme.onSurfaceVariant)),
                                ],
                              ),
                            ),
                          ),
                        ],
                        IconButton(
                          tooltip: context.t('Previous page'),
                          onPressed:
                              _page > _min ? () => _goTo(_page - 1) : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}

const _maxScale = 4.0;

/// Shown while the page is enlarged: smaller, whole page, larger.
class _ZoomBar extends StatelessWidget {
  const _ZoomBar({required this.scale, required this.onZoom});
  final double scale;
  final ValueChanged<double> onZoom;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: scheme.primaryContainer.withValues(alpha: .92),
        shape: const StadiumBorder(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: context.t('Zoom out'),
              onPressed: () => onZoom(scale - .5),
              icon: const Icon(Icons.zoom_out),
            ),
            TextButton(
              onPressed: () => onZoom(1),
              child: Text(context.t('Whole page')),
            ),
            IconButton(
              tooltip: context.t('Zoom in'),
              onPressed:
                  scale < _maxScale - .01 ? () => onZoom(scale + .5) : null,
              icon: const Icon(Icons.zoom_in),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Somali meanings of the ayat that begin on [page].
Future<void> _showMeanings(BuildContext context, Riwaya riwaya, int page) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        maxChildSize: .92,
        builder: (context, scroll) => FutureBuilder(
          future: () async {
            final ayat = await riwaya.quran.pageAyahs(page);
            final bySura = {
              for (final s in ayat.map((a) => a.sura).toSet())
                s: await Translation.instance.surah(riwaya, s),
            };
            return [
              for (final a in ayat) (ayah: a, meanings: bySura[a.sura]?[a.aya]),
            ];
          }(),
          builder: (context, snap) {
            final list = snap.data;
            if (list == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
              children: [
                Text(context.t('Somali translation'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                for (final (:ayah, :meanings) in list)
                  if (meanings != null && meanings.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('${ayah.sura}:${ayah.aya}',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: accent(context))),
                          const SizedBox(height: 4),
                          MeaningText(meanings,
                              sura: meanings.any((m) => m.aya != ayah.aya)
                                  ? ayah.sura
                                  : null),
                        ],
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );

/// Text size and dark mode; the page behind stays visible and follows.
Future<void> _showDisplay(BuildContext context, AppController c,
        {required VoidCallback zoomIn,
        required VoidCallback fullScreen,
        required VoidCallback byAyah}) =>
    showModalBottomSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: true,
      elevation: 12,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PageZoomRow(controller: c),
            const SizedBox(height: 4),
            InkRow(controller: c),
            const SizedBox(height: 4),
            ListenableBuilder(
              listenable: c,
              builder: (context, _) => c.pageZoom > 1
                  ? const SizedBox.shrink()
                  : ListTile(
                      leading: const Icon(Icons.zoom_in),
                      title: Text(context.t('Zoom in')),
                      onTap: () {
                        Navigator.pop(context);
                        zoomIn();
                      },
                    ),
            ),
            ListTile(
              leading: const Icon(Icons.view_agenda_outlined),
              title: Text(context.t('Read ayah by ayah')),
              onTap: () {
                Navigator.pop(context);
                byAyah();
              },
            ),
            ListTile(
              leading: const Icon(Icons.fullscreen),
              title: Text(context.t('Full screen')),
              onTap: () {
                Navigator.pop(context);
                fullScreen();
              },
            ),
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

class _PageItem extends StatefulWidget {
  const _PageItem(
      {required this.controller,
      required this.page,
      required this.riwaya,
      required this.onAyah,
      this.stopped});
  final AppController controller;
  final int page;
  final Riwaya riwaya;
  final (int, int)? stopped;
  final void Function(int sura, int aya) onAyah;

  @override
  State<_PageItem> createState() => _PageItemState();
}

class _PageItemState extends State<_PageItem> {
  AppController get controller => widget.controller;
  int get page => widget.page;
  late final _quran = widget.riwaya.quran;
  late final _lines = _quran.page(page);

  /// The words where the riwayat differ, by (surah, ayah).
  Map<(int, int), Set<int>> _marks = const {};

  /// A tapped coloured word: what the other riwaya reads there.
  void _onMark(int sura, int aya, int word, Offset at) =>
      showDifferencePop(context,
          at: at, riwaya: widget.riwaya, sura: sura, aya: aya, word: word);

  void _onAyah(int sura, int aya) => widget.onAyah(sura, aya);

  @override
  void initState() {
    super.initState();
    _lines.then((lines) async {
      final out = <(int, int), Set<int>>{};
      for (final sura in lines.map((l) => l.sura).toSet()) {
        final m = await DifferenceMarks.instance.of(widget.riwaya, sura);
        m.forEach((aya, words) => out[(sura, aya)] = words);
      }
      if (mounted && out.isNotEmpty) setState(() => _marks = out);
    });
  }

  // The same widget while nothing on it changes: the page is then not laid
  // out again each time another page becomes the current one.
  MushafPage? _shown;
  MushafPage _page(BuildContext context, List<MushafLine> lines) {
    final marks =
        controller.showDiffs ? _marks : const <(int, int), Set<int>>{};
    final mark = diffColor(context);
    final s = _shown;
    final tint = gold.withValues(alpha: .22);
    if (s != null &&
        s.zoom == controller.pageZoom &&
        identical(s.marks, marks) &&
        s.mark == mark &&
        s.stopped == widget.stopped &&
        s.tint == tint) {
      return s;
    }
    return _shown = MushafPage(
        pageNumber: page,
        lines: lines,
        zoom: controller.pageZoom,
        riwaya: widget.riwaya,
        marks: marks,
        mark: mark,
        onMark: _onMark,
        onAyah: _onAyah,
        stopped: widget.stopped,
        tint: tint);
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return FutureBuilder<List<MushafLine>>(
      future: _lines,
      initialData: _quran.readPage(page),
      builder: (context, snap) {
        final lines = snap.data;
        if (lines == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 2),
          child: Column(
            children: [
              Expanded(
                child: Tile(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                    child: ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => _page(context, lines),
                    ),
                  ),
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
