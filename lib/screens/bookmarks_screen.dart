import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../db/app_database.dart';
import '../dhikr_bookmarks.dart';
import '../l10n.dart';
import '../models/surah.dart';
import '../widgets/quran_ink.dart';
import 'adhkar_screen.dart';
import 'reader_common.dart';

enum _Kind { quran, adhkar, hisn }

/// Bookmarks of the Quran, the adhkar and Hisn al-Muslim.
class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key, required this.controller});
  final AppController controller;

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
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_Kind>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                      value: _Kind.quran, label: Text(context.t('Quran'))),
                  ButtonSegment(
                      value: _Kind.adhkar, label: Text(context.t('Adhkar'))),
                  ButtonSegment(
                      value: _Kind.hisn, label: Text(context.t('Hisn'))),
                ],
                selected: {_kind},
                onSelectionChanged: (v) => setState(() => _kind = v.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_kind) {
              _Kind.quran => _QuranList(controller: widget.controller),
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
        color: Colors.red.shade400,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: child,
    );

class _QuranList extends StatefulWidget {
  const _QuranList({required this.controller});
  final AppController controller;

  @override
  State<_QuranList> createState() => _QuranListState();
}

class _QuranListState extends State<_QuranList> {
  late Future<List<Bookmark>> _items = AppDatabase.instance.bookmarks();

  void _reload() {
    if (!mounted) return;
    setState(() => _items = AppDatabase.instance.bookmarks());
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
              'No bookmarks yet.\nMushaf: tap the bookmark icon. Ayah by Ayah: long-press an ayah.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: items.length,
          separatorBuilder: (context, __) => Divider(
              height: 1,
              indent: 20,
              endIndent: 20,
              color: Theme.of(context).colorScheme.outlineVariant),
          itemBuilder: (context, i) {
            final b = items[i];
            final s = c.surah(b.sura);
            return _line(
              key: ValueKey(b.id),
              onDelete: () async {
                await AppDatabase.instance.deleteBookmark(b.id);
                _reload();
              },
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text('${s.nameEn} ${b.sura}:${b.aya}'),
                subtitle: Text(context.t('Page {0}', [b.page])),
                trailing: Text(s.nameAr,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 20)),
                onTap: () async {
                  await openReader(context, c, sura: b.sura, aya: b.aya);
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
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: items.length,
          separatorBuilder: (context, __) => Divider(
              height: 1,
              indent: 20,
              endIndent: 20,
              color: Theme.of(context).colorScheme.outlineVariant),
          itemBuilder: (context, i) {
            final (g, d) = items[i];
            // The dhikr itself, not the note before it.
            final (kind, text) = d.parts
                    .where((p) => p.$1 != DhikrPart.note)
                    .firstOrNull ??
                d.parts.first;
            final style = quranStyle(context,
                size: 22, height: 1.8, color: scheme.onSurface);
            return _line(
              key: ValueKey('${g.id}:${d.id}'),
              onDelete: () => DhikrBookmarks.instance.toggle(g.id, d.id),
              child: InkWell(
                onTap: () => openAdhkar(context, g, at: d),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(context.lang.adhkarGroup(g.id, g.en),
                          // the chapters of Hisn have Arabic names
                          textAlign: widget.file == 'hisn'
                              ? TextAlign.right
                              : TextAlign.left,
                          style: TextStyle(
                              fontSize: 15,
                              color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 6),
                      Text.rich(
                        kind == DhikrPart.quran
                            ? TextSpan(text: showWasl(text), style: style)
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
