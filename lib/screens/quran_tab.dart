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
          padding: const EdgeInsets.only(top: 8),
          child: ReadingModeSwitch(controller: c),
        ),
      ),
    );
  }
}

/// Off: Mushaf. On: Ayah by Ayah.
class ReadingModeSwitch extends StatelessWidget {
  const ReadingModeSwitch({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final ayah = controller.mode == ReadingMode.ayah;
          return SwitchListTile(
            secondary: Icon(ayah
                ? Icons.view_agenda_outlined
                : Icons.auto_stories_outlined),
            title: Text(context.t('Reading mode')),
            subtitle: Text(context.t(ayah ? 'Ayah by Ayah' : 'Mushaf')),
            value: ayah,
            onChanged: (on) => controller
                .setMode(on ? ReadingMode.ayah : ReadingMode.mushaf),
          );
        },
      );
}
