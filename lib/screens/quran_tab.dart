import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../main.dart';
import '../riwaya.dart';
import '../widgets/tile.dart';
import 'hadith_screen.dart';
import 'learn_screen.dart';
import 'riwaya_screens.dart';
import 'search_screen.dart';
import '../l10n.dart';

/// Five cards: the two riwayat as the covers of two mushafs, learning to
/// read, where the riwayat differ, and the hadith.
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Cover(
                    key: const Key('doori'),
                    riwaya: Riwaya.doori,
                    note: context.t('Plan, bookmarks, notes'),
                    onTap: () => open(RiwayaSurahsScreen(
                        controller: c, riwaya: Riwaya.doori)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Cover(
                    key: const Key('hafs'),
                    riwaya: Riwaya.hafs,
                    note: context.t('The most widely read riwaya'),
                    onTap: () => open(
                        RiwayaSurahsScreen(controller: c, riwaya: Riwaya.hafs)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Card(
                    key: const Key('learn'),
                    icon: Icons.school_outlined,
                    title: context.t('Learn to read Arabic'),
                    subtitle: context.t('Letters, vowels, practice'),
                    arabic: 'أ ب ت',
                    onTap: () => openLearn(context, c),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Card(
                    key: const Key('differences'),
                    icon: Icons.compare_arrows,
                    title: context.t('Where they differ'),
                    subtitle: context.t('Ad-Duri and Hafs side by side'),
                    arabic: 'الفروق',
                    onTap: () => open(DifferencesScreen(controller: c)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            key: const Key('hadith'),
            icon: Icons.format_quote_rounded,
            title: context.t('Hadith'),
            subtitle: context.t('Hadith in Somali, explained'),
            arabic: 'الحديث',
            onTap: () => openHadiths(context),
          ),
        ],
      ),
    );
  }
}

/// A riwaya as the cover of a mushaf: deep brown, a thin gold frame, its
/// Arabic name in the middle.
class _Cover extends StatelessWidget {
  const _Cover(
      {super.key,
      required this.riwaya,
      required this.note,
      required this.onTap});
  final Riwaya riwaya;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tile(
        color: deepCard(context),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: gold.withValues(alpha: .55)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 22, 10, 14),
              child: Column(
                children: [
                  Text(riwaya.arabic,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: arabicUiFont,
                          fontSize: 21,
                          height: 1.5,
                          color: gold)),
                  const SizedBox(height: 14),
                  Container(
                      width: 28, height: 1, color: gold.withValues(alpha: .55)),
                  const SizedBox(height: 12),
                  Text(context.t(riwaya.name),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 15,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: onDeep)),
                  const SizedBox(height: 4),
                  Text(note,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 12, height: 1.3, color: onDeepSoft)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// A card of the tab: a sign, the name, what is in it, an Arabic word.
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
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 23, color: accent(context)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(arabic,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontFamily: arabicUiFont,
                            fontSize: 18,
                            color: accent(context))),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(title,
                  style: TextStyle(
                      fontSize: 15,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: onBar(context))),
              const SizedBox(height: 3),
              Text(subtitle,
                  style: TextStyle(
                      fontSize: 12, height: 1.3, color: onBarSoft(context))),
            ],
          ),
        ),
      );
}
