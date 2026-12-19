import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import '../main.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'surah_picker.dart';
import '../l10n.dart';

/// The 114 surahs of one riwaya.
class RiwayaSurahsScreen extends StatefulWidget {
  const RiwayaSurahsScreen(
      {super.key, required this.controller, required this.riwaya});
  final AppController controller;
  final Riwaya riwaya;

  @override
  State<RiwayaSurahsScreen> createState() => _RiwayaSurahsScreenState();
}

class _RiwayaSurahsScreenState extends State<RiwayaSurahsScreen> {
  AppController get c => widget.controller;
  late final Future<void> _ready =
      widget.riwaya == Riwaya.hafs ? c.loadHafs() : Future.value();

  @override
  Widget build(BuildContext context) {
    final r = widget.riwaya;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(r.name)),
        actions: [
          // Search reads As-Susi's text only.
          if (r == Riwaya.soosi)
            IconButton(
              tooltip: context.t('Search the Quran'),
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SearchScreen(controller: c))),
            ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final pos = c.positionOf(r);
          final last = c.surahOf(r, pos.sura);
          return SurahList(
            header: r == Riwaya.hafs
                ? Tile(
                    margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    color: strongColor(context),
                    child: InkWell(
                      key: const Key('hafsLast'),
                      onTap: () => openReader(context, c,
                          sura: pos.sura, aya: pos.aya, riwaya: r),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.t('Continue'),
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: onBarSoft(context))),
                                  Text('${last.nameEn} ${pos.sura}:${pos.aya}',
                                      style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: onBar(context))),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, color: accent(context)),
                          ],
                        ),
                      ),
                    ),
                  )
                : null,
            surahs: c.surahsOf(r),
            onPick: (s) => openReader(context, c, sura: s.number, riwaya: r),
          );
        },
      ),
    );
  }
}

/// Where As-Susi and Hafs are written differently: the surahs first.
class DifferencesScreen extends StatefulWidget {
  const DifferencesScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<DifferencesScreen> createState() => _DifferencesScreenState();
}

class _DifferencesScreenState extends State<DifferencesScreen> {
  AppController get c => widget.controller;
  late final _counts = () async {
    await c.loadHafs();
    return QuranRepository.hafs.differenceCounts();
  }();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Where they differ'))),
      body: FutureBuilder<Map<int, int>>(
        future: _counts,
        builder: (context, snap) {
          final counts = snap.data;
          if (counts == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final total = counts.values.fold(0, (a, b) => a + b);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  context.t(
                      'Words written or read differently in As-Susi and Hafs: {0} places in {1} surahs. Tap a surah to see them.',
                      [total, counts.length]),
                  style:
                      TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
                ),
              ),
              for (final s in c.surahs)
                ListTile(
                  key: Key('diff${s.number}'),
                  enabled: counts.containsKey(s.number),
                  leading: SizedBox(
                    width: 30,
                    child: Text('${s.number}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  ),
                  title: Text(s.nameEn),
                  subtitle: Text(counts[s.number] == null
                      ? context.t('No difference')
                      : context.t('{0} places', [counts[s.number]])),
                  trailing: Text(s.nameAr,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: arabicUiFont, fontSize: 20)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          _SurahDifferences(controller: c, surah: s))),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SurahDifferences extends StatelessWidget {
  const _SurahDifferences({required this.controller, required this.surah});
  final AppController controller;
  final Surah surah;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('${surah.nameEn} · ${surah.nameAr}')),
      body: FutureBuilder<List<Difference>>(
        future: QuranRepository.hafs.differences(surah.number),
        builder: (context, snap) {
          final all = snap.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            itemCount: all.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(context.t(Riwaya.hafs.name),
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurfaceVariant))),
                      Expanded(
                          child: Text(context.t(Riwaya.soosi.name),
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: accent(context)))),
                    ],
                  ),
                );
              }
              final d = all[i - 1];
              return Tile(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: _Side(
                              controller: c,
                              riwaya: Riwaya.hafs,
                              sura: surah.number,
                              aya: d.hafsAya,
                              text: d.hafs)),
                      Container(
                          width: 1,
                          height: 64,
                          color: scheme.outlineVariant),
                      Expanded(
                          child: _Side(
                              controller: c,
                              riwaya: Riwaya.soosi,
                              sura: surah.number,
                              aya: d.soosiAya,
                              text: d.soosi)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// One riwaya's words; a tap reads them there.
class _Side extends StatelessWidget {
  const _Side(
      {required this.controller,
      required this.riwaya,
      required this.sura,
      required this.aya,
      required this.text});
  final AppController controller;
  final Riwaya riwaya;
  final int sura, aya;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final soosi = riwaya == Riwaya.soosi;
    return InkWell(
      onTap: () =>
          openReader(context, controller, sura: sura, aya: aya, riwaya: riwaya),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        child: Column(
          children: [
            Text('$sura:$aya',
                style: TextStyle(
                    fontSize: 12,
                    color: soosi ? accent(context) : scheme.onSurfaceVariant)),
            const SizedBox(height: 2),
            RiwayaScope(
              riwaya: riwaya,
              child: Builder(
                builder: (context) => Text(
                  // A word only one of them has.
                  text.isEmpty ? '—' : riwaya.show(text),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: quranStyle(context,
                      size: 26, color: scheme.onSurface, height: 1.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
