import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../main.dart';
import '../riwaya.dart';
import '../widgets/tile.dart';
import 'learn_screen.dart';
import 'riwaya_screens.dart';
import 'search_screen.dart';
import '../l10n.dart';

/// Three ways in: the two riwayat and learning to read; and where the two
/// riwayat differ.
class QuranTab extends StatelessWidget {
  const QuranTab({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Quran')),
        actions: [
          IconButton(
            tooltip: context.t('Search the Quran'),
            icon: const Icon(Icons.search),
            onPressed: () => open(SearchScreen(controller: c)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _Choice(
            key: const Key('soosi'),
            title: context.t(Riwaya.soosi.name),
            subtitle: context.t('The riwaya of this app · plan, bookmarks'),
            arabic: Riwaya.soosi.arabic,
            onTap: () => open(
                RiwayaSurahsScreen(controller: c, riwaya: Riwaya.soosi)),
          ),
          const SizedBox(height: 10),
          _Choice(
            key: const Key('hafs'),
            title: context.t(Riwaya.hafs.name),
            subtitle: context.t('The most widely read riwaya'),
            arabic: Riwaya.hafs.arabic,
            onTap: () =>
                open(RiwayaSurahsScreen(controller: c, riwaya: Riwaya.hafs)),
          ),
          const SizedBox(height: 10),
          _Choice(
            key: const Key('learn'),
            title: context.t('Learn to read Arabic'),
            subtitle: context.t('Letters, vowels, practice'),
            arabic: 'أ ب ت',
            onTap: () => openLearn(context, c),
          ),
          const SizedBox(height: 22),
          Tile(
            child: ListTile(
              key: const Key('differences'),
              leading: Icon(Icons.compare_arrows, color: accent(context)),
              title: Text(context.t('Where they differ')),
              subtitle: Text(context.t('As-Susi and Hafs side by side')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(DifferencesScreen(controller: c)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.arabic,
      required this.onTap});
  final String title, subtitle, arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tile(
        color: strongColor(context),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: onBar(context))),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 14, color: onBarSoft(context))),
                      const SizedBox(height: 8),
                      Text(arabic,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                              fontFamily: arabicUiFont,
                              fontSize: 20,
                              color: accent(context))),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: accent(context)),
              ],
            ),
          ),
        ),
      );
}
