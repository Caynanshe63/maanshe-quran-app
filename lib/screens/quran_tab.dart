import 'package:flutter/material.dart';

import '../app_controller.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'surah_picker.dart';
import '../l10n.dart';

/// All 114 surahs, with the choice of reading mode.
class QuranTab extends StatelessWidget {
  const QuranTab({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Quran')),
        actions: [
          IconButton(
            tooltip: context.t('Search the Quran'),
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SearchScreen(controller: c))),
          ),
        ],
      ),
      body: SurahList(
        surahs: c.surahs,
        onPick: (s) => openReader(context, c, sura: s.number),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: ReadingModeButtons(controller: c),
        ),
      ),
    );
  }
}

class ReadingModeButtons extends StatelessWidget {
  const ReadingModeButtons({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => SegmentedButton<ReadingMode>(
          segments: [
            ButtonSegment(
              value: ReadingMode.mushaf,
              icon: const Icon(Icons.auto_stories_outlined),
              label: Text(context.t('Mushaf')),
            ),
            ButtonSegment(
              value: ReadingMode.ayah,
              icon: const Icon(Icons.view_agenda_outlined),
              label: Text(context.t('Ayah by Ayah')),
            ),
          ],
          selected: {controller.mode},
          onSelectionChanged: (v) => controller.setMode(v.first),
        ),
      );
}
