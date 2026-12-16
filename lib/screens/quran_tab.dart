import 'package:flutter/material.dart';

import '../app_controller.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'surah_picker.dart';
import '../l10n.dart';

/// All 114 surahs.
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
      ),
    );
  }
}
