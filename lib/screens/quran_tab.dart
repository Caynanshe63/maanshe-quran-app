import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../main.dart';
import '../riwaya.dart';
import '../widgets/tile.dart';
import 'learn_screen.dart';
import 'riwaya_screens.dart';
import 'search_screen.dart';
import '../l10n.dart';

/// Four cards: the two riwayat, learning to read, and where the riwayat
/// differ.
class QuranTab extends StatelessWidget {
  const QuranTab({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    final cards = [
      _Card(
        key: const Key('doori'),
        icon: Icons.menu_book_rounded,
        title: context.t(Riwaya.doori.name),
        subtitle: context.t('Plan, bookmarks, notes'),
        arabic: Riwaya.doori.arabic,
        onTap: () =>
            open(RiwayaSurahsScreen(controller: c, riwaya: Riwaya.doori)),
      ),
      _Card(
        key: const Key('hafs'),
        icon: Icons.auto_stories_outlined,
        title: context.t(Riwaya.hafs.name),
        subtitle: context.t('The most widely read riwaya'),
        arabic: Riwaya.hafs.arabic,
        onTap: () =>
            open(RiwayaSurahsScreen(controller: c, riwaya: Riwaya.hafs)),
      ),
      _Card(
        key: const Key('learn'),
        icon: Icons.school_outlined,
        title: context.t('Learn to read Arabic'),
        subtitle: context.t('Letters, vowels, practice'),
        arabic: 'أ ب ت',
        onTap: () => openLearn(context, c),
      ),
      _Card(
        key: const Key('differences'),
        icon: Icons.compare_arrows,
        title: context.t('Where they differ'),
        subtitle: context.t('Ad-Duri and Hafs side by side'),
        arabic: 'الفروق',
        onTap: () => open(DifferencesScreen(controller: c)),
      ),
    ];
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
      body: LayoutBuilder(
        builder: (context, box) {
          // Two cards a row; on a wide screen more.
          final across = box.maxWidth > 700 ? 4 : 2;
          return GridView.count(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            crossAxisCount: across,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .78,
            children: cards,
          );
        },
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      required this.arabic,
      required this.onTap});
  final IconData icon;
  final String title, subtitle, arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tile(
        color: strongColor(context),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent(context).withValues(alpha: .16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 22, color: accent(context)),
                ),
                const SizedBox(height: 12),
                Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 16,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: onBar(context))),
                const SizedBox(height: 4),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 13, color: onBarSoft(context))),
                const Spacer(),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(arabic,
                      maxLines: 2,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: arabicUiFont,
                          fontSize: 17,
                          height: 1.4,
                          color: accent(context))),
                ),
              ],
            ),
          ),
        ),
      );
}
