import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../db/app_database.dart';
import '../dhikr_bookmarks.dart';
import '../l10n.dart';
import '../models/surah.dart';
import '../notes.dart';
import '../riwaya.dart';
import '../widgets/quran_ink.dart';
import '../widgets/pill_tabs.dart';
import '../widgets/tile.dart';
import 'adhkar_screen.dart';
import 'notes_sheet.dart';
import 'reader_common.dart';

enum _Kind { quran, notes, adhkar, hisn }

/// Bookmarks and notes of the Quran, bookmarks of the adhkar and Hisn al-Muslim.
class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key, required this.controller, this.visit = 0});
  final AppController controller;

  /// Another number each time the tab is opened: the list is read again.
  final int visit;

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  // Stays as it was when the tab is opened again.
  static _Kind _kind = _Kind.quran;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Bookmarks'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: PillTabs(
              names: [
                context.t('Quran'),
                context.t('Notes'),
                context.t('Adhkar'),
                context.t('Duas'),
              ],
              selected: _kind.index,
              onSelected: (i) => setState(() => _kind = _Kind.values[i]),
            ),
          ),
          Expanded(
            child: switch (_kind) {
              _Kind.quran =>
                _QuranList(controller: widget.controller, visit: widget.visit),
              _Kind.notes => _NoteList(controller: widget.controller),
              _Kind.adhkar => const _DhikrList('adhkar', key: Key('adhkar')),
              _Kind.hisn => const _DhikrList('hisn', key: Key('hisn')),
            },
          ),
        ],
      ),
    );
  }
}

Widget _empty(String text) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );

/// A line that is swiped away.
Widget _line(
        {required Key key,
        required Widget child,
        required VoidCallback onDelete}) =>
    Dismissible(
      key: key,
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
            color: Colors.red.shade400,
            borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Tile(child: child),
    );

class _QuranList extends StatefulWidget {
  const _QuranList({required this.controller, required this.visit});
  final AppController controller;
  final int visit;

  @override
  State<_QuranList> createState() => _QuranListState();
}

class _QuranListState extends State<_QuranList> {
  late Future<List<Bookmark>> _items = AppDatabase.instance.allBookmarks();

  // The lines stay on the screen until the new ones are read.
  @override
  void didUpdateWidget(_QuranList old) {
    super.didUpdateWidget(old);
    if (old.visit != widget.visit) _items = AppDatabase.instance.allBookmarks();
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _items = AppDatabase.instance.allBookmarks());
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return FutureBuilder<List<Bookmark>>(
      future: _items,
      builder: (context, snap) {
        final items = snap.data;
        if (items == null) return const SizedBox.shrink();
        if (items.isEmpty) {
          return _empty(context.t(
              'No bookmarks yet.\nOpen the Quran and tap an ayah.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          itemCount: items.length,
          separatorBuilder: (context, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final b = items[i];
            final s = c.surah(b.sura);
            return _line(
              key: ValueKey((b.riwaya, b.id)),
              onDelete: () async {
                await AppDatabase.instance.deleteBookmark(b);
                _reload();
              },
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: Text('${s.nameEn} ${b.sura}:${b.aya}'),
                subtitle: Text('${context.t('Page {0}', [b.page])} · '
                    '${context.t(b.riwaya.name)}'),
                trailing: Text(s.nameAr,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 20)),
                onTap: () async {
                  await openReader(context, c,
                      sura: b.sura, aya: b.aya, riwaya: b.riwaya);
                  _reload();
                },
              ),
            );
          },
        );
      },
    );
  }
}

/// All notes, in the order of the Quran. A tap opens the ayah.
class _NoteList extends StatefulWidget {
  const _NoteList({required this.controller});
  final AppController controller;

  @override
  State<_NoteList> createState() => _NoteListState();
}

class _NoteListState extends State<_NoteList> {
  @override
  void initState() {
    super.initState();
    Notes.instance.loadOnce();
  }

  void _delete(int sura, int aya, String text, Riwaya riwaya) {
    Notes.instance.save(sura, aya, '', riwaya);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(context.t('Note deleted')),
        persist: false,
        action: SnackBarAction(
            label: context.t('Undo'),
            onPressed: () => Notes.instance.save(sura, aya, text, riwaya)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Notes.instance,
      builder: (context, _) {
        final items = Notes.instance.all;
        if (items.isEmpty) {
          return _empty(context
              .t('No notes yet.\nOpen the Quran, tap an ayah, then Note.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          itemCount: items.length,
          separatorBuilder: (context, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final (:riwaya, :sura, :aya, :text) = items[i];
            return _line(
              key: ValueKey((riwaya, sura, aya)),
              onDelete: () => _delete(sura, aya, text, riwaya),
              child: InkWell(
                onTap: () => openReader(context, c,
                    sura: sura, aya: aya, riwaya: riwaya),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 6, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${c.surah(sura).nameEn} $sura:$aya',
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500)),
                                Text(context.t(riwaya.name),
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: scheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: context.t('Note'),
                            onPressed: () => editNote(context, c, sura, aya, riwaya),
                            icon: Icon(Icons.edit_outlined,
                                size: 20, color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: NoteText(text),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Bookmarks in the groups of one file: 'adhkar' or 'hisn'.
class _DhikrList extends StatefulWidget {
  const _DhikrList(this.file, {super.key});
  final String file;

  @override
  State<_DhikrList> createState() => _DhikrListState();
}

class _DhikrListState extends State<_DhikrList> {
  Map<String, AdhkarGroup>? _groups;

  @override
  void initState() {
    super.initState();
    DhikrBookmarks.instance.load();
    loadAdhkar(widget.file).then((all) {
      if (mounted) setState(() => _groups = {for (final g in all) g.id: g});
    });
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;
    if (groups == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: DhikrBookmarks.instance,
      builder: (context, _) {
        final items = [
          for (final (group, id) in DhikrBookmarks.instance.all)
            if (groups[group] case final g?)
              if (g.items.where((d) => d.id == id).firstOrNull case final d?)
                (g, d),
        ];
        if (items.isEmpty) {
          return _empty(context.t(
              'No bookmarks yet.\nOpen a dhikr and tap the bookmark icon at the top.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          itemCount: items.length,
          separatorBuilder: (context, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final (g, d) = items[i];
            // The dhikr itself, not the note before it.
            final (kind, text) =
                d.parts.where((p) => p.$1 != DhikrPart.note).firstOrNull ??
                    d.parts.first;
            final style = quranStyle(context,
                size: 22, height: 1.8, color: scheme.onSurface);
            return _line(
              key: ValueKey('${g.id}:${d.id}'),
              onDelete: () => DhikrBookmarks.instance.toggle(g.id, d.id),
              child: InkWell(
                onTap: () => openAdhkar(context, g, at: d),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(context.lang.adhkarGroup(g.id, g.en),
                          // the chapters of Hisn have Arabic names
                          textAlign: widget.file == 'hisn'
                              ? TextAlign.right
                              : TextAlign.left,
                          style: TextStyle(
                              fontSize: 15, color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 6),
                      Text.rich(
                        kind == DhikrPart.quran
                            ? TextSpan(text: showInDhikr(text), style: style)
                            : dhikrSpan(text, style),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
