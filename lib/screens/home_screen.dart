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
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.menu_book),
            label: Text(
              'Continue · ${s.nameEn} ${pos.sura}:${pos.aya} · page ${pos.page}',
              overflow: TextOverflow.ellipsis,
            ),
            onPressed: () =>
                openReader(context, c, sura: pos.sura, aya: pos.aya),
          ),
          const OfflineBadge(),
        ],
      ),
    );
  }
}
