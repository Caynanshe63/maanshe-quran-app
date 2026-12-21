import 'package:flutter/material.dart';

import '../l10n.dart';
import '../widgets/pill_tabs.dart';
import 'ahkam_screen.dart';
import 'hadith_screen.dart';

/// What is learnt beside the Quran: the hadith, and the rulings of purity
/// and of prayer.
class StudyTab extends StatefulWidget {
  const StudyTab({super.key});

  @override
  State<StudyTab> createState() => _StudyTabState();
}

class _StudyTabState extends State<StudyTab> {
  int _part = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('Study'))),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: PillTabs(
                names: [
                  context.t('Hadith'),
                  context.t('Purity'),
                  context.t('Prayer'),
                ],
                selected: _part,
                onSelected: (i) => setState(() => _part = i),
              ),
            ),
            Expanded(
              child: _part == 0
                  ? const HadithParts()
                  : RulingList(key: ValueKey(_part), prayer: _part == 2),
            ),
          ],
        ),
      );
}
