import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../main.dart';
import '../widgets/tile.dart';
import 'learn_screen.dart';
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
        header: Tile(
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          color: strongColor(context),
          child: InkWell(
            key: const Key('learn'),
            onTap: () => openLearn(context, c),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('Learn to read Arabic'),
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: onBar(context))),
                        Text(context.t('Letters, vowels, practice'),
                            style: TextStyle(
                                fontSize: 14, color: onBarSoft(context))),
                      ],
                    ),
                  ),
                  Text('أ ب ت',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: arabicUiFont,
                          fontSize: 24,
                          color: accent(context))),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right, color: accent(context)),
                ],
              ),
            ),
          ),
        ),
        surahs: c.surahs,
        onPick: (s) => openReader(context, c, sura: s.number),
      ),
    );
  }
}
