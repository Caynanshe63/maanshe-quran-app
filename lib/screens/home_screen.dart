import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../widgets/offline_badge.dart';
import 'bookmarks_screen.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'surah_picker.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});
  final AppController controller;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maanshe Quran'),
        actions: [
          IconButton(
            tooltip: 'Search the Quran',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SearchScreen(controller: c))),
          ),
          IconButton(
            tooltip: 'Bookmarks',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => BookmarksScreen(controller: c))),
          ),
          IconButton(
            tooltip: 'Dark mode',
            icon: ValueListenableBuilder<bool>(
              valueListenable: c.dark,
              builder: (_, d, __) =>
                  Icon(d ? Icons.light_mode : Icons.dark_mode),
            ),
            onPressed: c.toggleDark,
          ),
        ],
      ),
      body: SurahList(
        surahs: c.surahs,
        onPick: (s) => openReader(context, c, sura: s.number),
        header: ListenableBuilder(
          listenable: c,
          builder: (context, _) => _Header(controller: c),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final pos = c.position;
    final s = c.surah(pos.sura);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<ReadingMode>(
            segments: const [
              ButtonSegment(
                value: ReadingMode.mushaf,
                icon: Icon(Icons.auto_stories_outlined),
                label: Text('Mushaf'),
              ),
              ButtonSegment(
                value: ReadingMode.ayah,
                icon: Icon(Icons.view_agenda_outlined),
                label: Text('Ayah by Ayah'),
              ),
            ],
            selected: {c.mode},
            onSelectionChanged: (v) => c.setMode(v.first),
          ),
          const SizedBox(height: 12),
          _LastRead(
            title: '${s.nameEn} ${pos.sura}:${pos.aya}',
            nameAr: s.nameAr,
            page: pos.page,
            onTap: () => openReader(context, c, sura: pos.sura, aya: pos.aya),
          ),
          const OfflineBadge(),
        ],
      ),
    );
  }
}

/// Card that continues reading from the saved position.
class _LastRead extends StatelessWidget {
  const _LastRead({
    required this.title,
    required this.nameAr,
    required this.page,
    required this.onTap,
  });
  final String title;
  final String nameAr;
  final int page;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onPrimaryContainer;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Icon(Icons.menu_book, color: scheme.primary, size: 30),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Last read · page $page',
                        style: TextStyle(
                            fontSize: 12.5, color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 3),
                    Text(title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: ink)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(nameAr,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 22, color: ink)),
            ],
          ),
        ),
      ),
    );
  }
}
