import 'dart:async';
import 'dart:math' show max, min;

import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import '../data/difference_marks.dart';
import '../data/translation.dart';
import '../main.dart' show diffColor;
import '../db/app_database.dart';
import '../notes.dart';
import '../models/surah.dart';
import '../platform/phone.dart';
import '../riwaya.dart';
import '../widgets/auto_bar.dart';
import '../widgets/difference_pop.dart';
import '../widgets/tile.dart';
import '../widgets/finish_wird.dart';
import '../widgets/meaning_text.dart';
import '../widgets/quran_ink.dart';
import 'ayah_actions.dart';
import 'notes_sheet.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'surah_picker.dart';
import '../l10n.dart';
import '../place.dart';

/// Ayah-by-ayah style: one surah at a time, each ayah in its own section.
/// The list is lazy, so even Al-Baqarah only builds what is on screen.
/// With [wird] only the ayat of today's wird are there, and Finish follows
/// the last one.
class AyahScreen extends StatefulWidget {
  const AyahScreen({
    super.key,
    required this.controller,
    required this.sura,
    this.initialAya = 1,
    this.wird = false,
    this.full = false,
    this.riwaya = Riwaya.doori,
  });
  final AppController controller;
  final Riwaya riwaya;
  final int sura;
  final int initialAya;
  final bool wird;
  final bool full; // starts in full screen

  @override
  State<AyahScreen> createState() => _AyahScreenState();
}

class _AyahScreenState extends State<AyahScreen> {
  final _positions = ItemPositionsListener.create();
  final _scroller = ItemScrollController();
  final _offsets = ScrollOffsetController();

  // Moving by itself: pixels a second at each speed.
  static const _pixels = [8.0, 12, 17, 23, 30, 39, 50];
  bool _auto = false; // the bar is shown
  Timer? _tick; // while it moves
  late Future<List<Ayah>> _ayat;
  Set<int> _marked = {};
  List<Ayah> _loaded = const [];
  List<Ayah>? _read; // known before the screen opened
  /// The Somali meanings, by ayah.
  late Map<int, List<Meaning>>? _meanings =
      Translation.instance.readSurah(widget.riwaya, widget.sura);
  /// The words where the riwayat differ, by ayah.
  late Map<int, Set<int>> _marks =
      DifferenceMarks.instance.read(widget.riwaya, widget.sura) ?? const {};
  late bool _full = widget.full; // without the bars
  // First and last surah and ayah offered. Kept here: finishing moves the
  // wird on.
  int _minSura = 1, _maxSura = 114;
  late int _minAya = 1, _maxAya = surah.ayahCount;

  AppController get c => widget.controller;
  Surah get surah => c.surahOf(widget.riwaya, widget.sura);
  QuranRepository get _quran => widget.riwaya.quran;

  @override
  void initState() {
    super.initState();
    if (_full) Place.instance.update(full: true);
    if (widget.wird) {
      final from = c.wird.from!, to = c.wird.to!;
      _minSura = from.sura;
      _maxSura = to.sura;
      if (widget.sura == from.sura) _minAya = from.aya;
      if (widget.sura == to.sura) _maxAya = to.aya;
    }
    final read = _quran.readSurah(widget.sura);
    if (read != null) _loaded = _read = read.sublist(_minAya - 1, _maxAya);
    _ayat = _quran.surahAyahs(widget.sura).then(
        (a) => _loaded = a.sublist(_minAya - 1, _maxAya));
    _loadBookmarks();
    Notes.instance.loadOnce();
    Translation.instance.surah(widget.riwaya, widget.sura).then((m) {
      if (mounted) setState(() => _meanings = m);
    });
    DifferenceMarks.instance.of(widget.riwaya, widget.sura).then((m) {
      if (mounted) setState(() => _marks = m);
    });
    _positions.itemPositions.addListener(_onScroll);
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_onScroll);
    if (_tick != null) keepAwake(false);
    _tick?.cancel();
    if (_full) hidePhoneBars(false);
    super.dispose();
  }

  Future<void> _loadBookmarks() async {
    final all = await AppDatabase.instance.bookmarks(widget.riwaya);
    if (!mounted) return;
    setState(() => _marked =
        all.where((b) => b.sura == widget.sura).map((b) => b.aya).toSet());
  }

  /// Item 0 is the surah header, item i (1..n) the i-th ayah shown, n+1 the
  /// footer.
  void _onScroll() {
    final visible = _positions.itemPositions.value
        .where((p) => p.itemTrailingEdge > 0.05 && p.itemLeadingEdge < 0.95)
        .map((p) => p.index)
        .where((i) => i >= 1 && i <= _loaded.length);
    if (visible.isEmpty) return;
    // At the end it stops.
    if (_tick != null &&
        _positions.itemPositions.value.any((p) =>
            p.index == _loaded.length + 1 && p.itemTrailingEdge <= 1.01)) {
      _pause();
    }
    final top = visible.reduce((a, b) => a < b ? a : b);
    final ayah = _loaded[top - 1];
    c.setPositionOf(widget.riwaya, ayah.sura, ayah.aya, ayah.page);
    if (!widget.wird) return;
    // An ayah counts as seen once its end is on the screen.
    final ends = _positions.itemPositions.value
        .where((p) => p.itemTrailingEdge <= 1.02 && p.index >= 1)
        .map((p) => p.index);
    c.wird.seen(ayah.sura, ayah.aya,
        lastAya: ends.isEmpty
            ? ayah.aya
            : _loaded[ends
                        .reduce((a, b) => a > b ? a : b)
                        .clamp(top, _loaded.length) -
                    1]
                .aya);
  }

  Future<void> _toggleBookmark(Ayah a) async {
    final now = await AppDatabase.instance
        .toggleBookmark(a.sura, a.aya, a.page, widget.riwaya);
    if (!mounted) return;
    setState(() => now ? _marked.add(a.aya) : _marked.remove(a.aya));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(now
            ? context.t('Ayah {0} bookmarked', [a.aya])
            : context.t('Bookmark removed')),
        duration: const Duration(seconds: 1),
      ));
  }

  void _startAuto() {
    setState(() => _auto = true);
    _play();
  }

  void _play() {
    _tick?.cancel();
    keepAwake(true);
    void step() => _offsets.animateScroll(
        offset: _pixels[c.autoSpeed].toDouble(),
        duration: const Duration(seconds: 1));
    step();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => step());
    setState(() {});
  }

  void _pause() {
    if (_tick == null) return;
    _tick!.cancel();
    _tick = null;
    keepAwake(false);
    if (mounted) setState(() {});
  }

  void _setFull(bool on) {
    setState(() => _full = on);
    Place.instance.update(full: on);
    hidePhoneBars(on);
  }

  /// The ayah read now.
  int get _aya {
    final pos = c.positionOf(widget.riwaya);
    return pos.sura == widget.sura ? pos.aya : _minAya;
  }

  void _openSurah(int number) {
    if (number < _minSura || number > _maxSura) return;
    openReader(context, c,
        sura: number,
        replace: true,
        wird: widget.wird,
        riwaya: widget.riwaya);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _full
          ? ExitFullScreenButton(onPressed: () => _setFull(false))
          : null,
      appBar: _full ? null : AppBar(
        titleSpacing: 0,
        title: ReaderTitle(
          surah: '${surah.number}. ${surah.nameEn} · ${surah.nameAr}',
          riwaya: widget.riwaya,
          onTap: widget.wird
              ? null
              : () async {
                  final n =
                      await pickSurah(context, c, riwaya: widget.riwaya);
                  if (n != null) _openSurah(n);
                },
        ),
        actions: [
          IconButton(
            key: const Key('auto'),
            tooltip: context.t('Scroll by itself'),
            icon: const Icon(Icons.play_circle_outline),
            onPressed: _auto ? null : _startAuto,
          ),
          IconButton(
            tooltip: context.t('Search'),
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SearchScreen(controller: c, riwaya: widget.riwaya))),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'riwaya':
                  openInOther(context, c,
                      from: widget.riwaya, sura: widget.sura, aya: _aya);
                case 'mode':
                  openInOtherMode(context, c,
                      riwaya: widget.riwaya,
                      sura: widget.sura,
                      aya: _aya,
                      wird: widget.wird);
                case 'bigger':
                  c.setAyahFontSize(c.ayahFontSize + 2);
                case 'smaller':
                  c.setAyahFontSize(c.ayahFontSize - 2);
                case 'ink':
                  showModalBottomSheet<void>(
                    context: context,
                    barrierColor: Colors.transparent,
                    showDragHandle: true,
                    elevation: 12,
                    builder: (_) => SafeArea(
                        child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: InkRow(controller: c))),
                  );
                case 'full':
                  _setFull(true);
                case 'dark':
                  c.toggleDark();
                case 'night':
                  c.toggleNightReading();
                case 'meaning':
                  c.toggleMeaning();
                case 'aya':
                  askNumber(context,
                          title: context.t('Go to ayah'),
                          initial: _aya,
                          min: _minAya,
                          max: _maxAya)
                      .then((n) {
                    if (n != null && n >= _minAya && n <= _maxAya) {
                      _scroller.jumpTo(index: n - _minAya + 1);
                    }
                  });
              }
            },
            itemBuilder: (_) => [
              if (!widget.wird)
                PopupMenuItem(
                    value: 'riwaya',
                    child: Text(context.t('Read in {0}',
                        [context.t(otherRiwaya(widget.riwaya).name)]))),
              PopupMenuItem(
                  value: 'mode', child: Text(context.t('Read page by page'))),
              PopupMenuItem(value: 'aya', child: Text(context.t('Go to ayah'))),
              CheckedPopupMenuItem(
                  value: 'meaning',
                  checked: c.showMeaning,
                  child: Text(context.t('Somali translation'))),
              PopupMenuItem(value: 'bigger', child: Text(context.t('Larger text  A+'))),
              PopupMenuItem(value: 'smaller', child: Text(context.t('Smaller text  A−'))),
              PopupMenuItem(value: 'ink', child: Text(context.t('How bold the letters are'))),
              PopupMenuItem(value: 'full', child: Text(context.t('Full screen'))),
              PopupMenuItem(value: 'dark', child: Text(context.t('Light / dark'))),
              CheckedPopupMenuItem(
                  value: 'night',
                  checked: c.nightReading,
                  child: Text(context.t('Night reading'))),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: _full,
        bottom: false,
        child: Stack(children: [
        Positioned.fill(
        child: Listener(
        // A finger on the page stops it; play goes on.
        onPointerDown: (_) => _pause(),
        child: FutureBuilder<List<Ayah>>(
        future: _ayat,
        initialData: _read,
        builder: (context, snap) {
          final ayat = snap.data;
          if (ayat == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListenableBuilder(
            listenable: Listenable.merge([c, Notes.instance]),
            builder: (context, _) => ScrollablePositionedList.builder(
              itemScrollController: _scroller,
              scrollOffsetController: _offsets,
              itemPositionsListener: _positions,
              initialScrollIndex: widget.initialAya <= _minAya
                  ? 0
                  : (widget.initialAya - _minAya + 1).clamp(1, ayat.length),
              itemCount: ayat.length + 2,
              padding: EdgeInsets.only(bottom: _auto ? 110 : 24),
              itemBuilder: (context, i) {
                if (i == 0)
                  return _SurahHeader(
                      surah: surah,
                      basmala:
                          _minAya == 1 ? c.basmalaOf(widget.riwaya) : '');
                if (i == ayat.length + 1) {
                  return _Footer(
                    credit: c.showMeaning && _meanings != null,
                    sura: widget.sura,
                    first: _minSura,
                    last: _maxSura,
                    finish: widget.wird && widget.sura == _maxSura
                        ? FinishWirdButton(controller: c)
                        : null,
                    onPrev: () => _openSurah(widget.sura - 1),
                    onNext: () => _openSurah(widget.sura + 1),
                  );
                }
                final a = ayat[i - 1];
                final meanings =
                    c.showMeaning ? (_meanings ?? const {})[a.aya] : null;
                return _AyahTile(
                  ayah: a,
                  marked: c.showDiffs ? _marks[a.aya] ?? const {} : const {},
                  meanings: meanings,
                  // Ad-Duri counts differently: say which Hafs ayah it is
                  meaningSura: meanings != null &&
                          meanings.any((m) => m.aya != a.aya)
                      ? a.sura
                      : null,
                  fontSize: c.ayahFontSize,
                  bookmarked: _marked.contains(a.aya),
                  highlighted:
                      widget.initialAya > 1 && widget.initialAya == a.aya,
                  onLongPress: () => _toggleBookmark(a),
                  // While it moves by itself a touch only stops it.
                  onTap: _auto
                      ? null
                      : () => showAyahActions(context, c,
                          ayah: a,
                          riwaya: widget.riwaya,
                          meanings: (_meanings ?? const {})[a.aya] ?? const [],
                          bookmarked: _marked.contains(a.aya),
                          onBookmark: () => _toggleBookmark(a),
                          onNote: () => editNote(this.context, c, a.sura,
                              a.aya, widget.riwaya)),
                  note: Notes.instance.of(a.sura, a.aya, widget.riwaya),
                  onNote: () =>
                      editNote(context, c, a.sura, a.aya, widget.riwaya),
                );
              },
            ),
          );
        },
        ),
        ),
        ),
        if (_auto)
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: ListenableBuilder(
                listenable: c,
                builder: (context, _) => AutoBar(
                  playing: _tick != null,
                  speed: c.autoSpeed,
                  speeds: AppController.autoSpeeds,
                  onPlay: () => _tick == null ? _play() : _pause(),
                  onSpeed: (v) {
                    c.setAutoSpeed(v);
                    if (_tick != null) {
                      // the next second goes at the new speed
                      Future.microtask(_play);
                    }
                  },
                  onClose: () {
                    _pause();
                    setState(() => _auto = false);
                  },
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _SurahHeader extends StatelessWidget {
  const _SurahHeader({required this.surah, required this.basmala});
  final Surah surah;
  final String basmala;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: scheme.primary.withValues(alpha: .6)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: [
              Text('سُورَةُ ${surah.nameUthmani}',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: RiwayaScope.of(context).font,
                      fontSize: 28,
                      color: scheme.primary)),
              Text(
                  '${surah.nameEn} · ${context.t('{0} ayat', [surah.ayahCount])}'
                  ' · ${context.t('page {0}', [surah.page])}',
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            ]),
          ),
          if (surah.hasBasmalaHeader && basmala.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(RiwayaScope.of(context).show(basmala),
                  textDirection: TextDirection.rtl,
                  style: quranStyle(context,
                      size: 28, color: scheme.onSurface)),
            ),
        ],
      ),
      ),
    );
  }
}

class _AyahTile extends StatelessWidget {
  const _AyahTile({
    required this.ayah,
    this.marked = const {},
    this.meanings,
    this.meaningSura,
    required this.fontSize,
    required this.bookmarked,
    required this.highlighted,
    required this.onLongPress,
    required this.onTap,
    required this.note,
    required this.onNote,
  });
  final Ayah ayah;
  final Set<int> marked; // words where the riwayat differ
  final List<Meaning>? meanings;
  final int? meaningSura;
  final double fontSize;
  final bool bookmarked;
  final bool highlighted;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;
  final String? note;
  final VoidCallback? onNote; // none: no notes here

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: InkWell(
      onLongPress: onLongPress,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        color: highlighted ? scheme.primary.withValues(alpha: .07) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: scheme.primary.withValues(alpha: .6)),
                  ),
                  child: Text('${ayah.sura}:${ayah.aya}',
                      style: TextStyle(fontSize: 12, color: scheme.primary)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      '${context.t('Page {0}', [ayah.page])}'
                      ' · ${context.t('Juz {0}', [ayah.juz])}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11, color: scheme.onSurfaceVariant)),
                ),
                if (bookmarked)
                  Icon(Icons.bookmark, size: 18, color: scheme.primary),
                if (note == null && onNote != null)
                  IconButton(
                    tooltip: context.t('Note'),
                    visualDensity: VisualDensity.compact,
                    onPressed: onNote,
                    icon: Icon(Icons.edit_outlined,
                        size: 19, color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, box) => Text.rich(
                quranSpan(RiwayaScope.of(context).show(ayah.text),
                    quranStyle(context,
                    // The widest word is 5 times the size and must not break.
                    size: min(fontSize, max(18, box.maxWidth / 5.05)),
                    color: scheme.onSurface,
                    height: 1.9), scheme.primary,
                    marked: marked,
                    mark: diffColor(context),
                    onMark: (w, at) => showDifferencePop(context,
                        at: at,
                        riwaya: RiwayaScope.of(context),
                        sura: ayah.sura,
                        aya: ayah.aya,
                        word: w)),
                textDirection: TextDirection.rtl,
                // Few words fit a line of very large text: stretching them
                // would leave wide gaps.
                textAlign: fontSize > 44 ? TextAlign.start : TextAlign.justify,
              ),
            ),
            if (meanings != null && meanings!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 10),
              MeaningText(meanings!, sura: meaningSura),
            ],
            if (note != null)
              InkWell(
                onTap: onNote,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: NoteText(note!),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer(
      {this.credit = false,
      required this.sura,
      required this.first,
      required this.last,
      required this.finish,
      required this.onPrev,
      required this.onNext});
  final bool credit;
  final int sura, first, last;
  final Widget? finish;
  final VoidCallback onPrev, onNext;

  @override
  Widget build(BuildContext context) {
    final buttons = Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          if (finish != null) Expanded(flex: 2, child: finish!),
          if (finish != null && sura > first) const SizedBox(width: 12),
          if (sura < last)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onNext,
                icon: const Icon(Icons.chevron_left),
                label: Text(context.t('Surah {0}', [sura + 1])),
              ),
            ),
          if (sura < last && sura > first) const SizedBox(width: 12),
          if (sura > first)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPrev,
                icon: const Icon(Icons.chevron_right),
                label: Text(context.t('Surah {0}', [sura - 1])),
              ),
            ),
        ],
      ),
    );
    if (!credit) return buttons;
    return Column(
      children: [
        buttons,
      ],
    );
  }
}
