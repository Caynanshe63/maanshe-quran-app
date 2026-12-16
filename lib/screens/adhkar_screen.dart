import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../adhkar_progress.dart';
import '../data/arabic.dart';
import '../main.dart' show quranFont;
import '../l10n.dart';
import 'tasbih_screen.dart';

/// Adhkar from Hisn al-Muslim (assets/adhkar/adhkar.json, built by
/// tool/build_adhkar.py; its Quran passages are the As-Susi text).
class AdhkarGroup {
  AdhkarGroup.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        en = j['en'] as String,
        ar = j['ar'] as String,
        items = [
          for (final i in j['items'] as List)
            Dhikr.fromJson(i as Map<String, dynamic>),
        ];
  final String id;
  final String en;
  final String ar;
  final List<Dhikr> items;

  int left(Dhikr d) => AdhkarProgress.instance.left(id, d.id, d.repeat);
  int get finished => items.where((d) => left(d) == 0).length;
  bool get isDone => finished == items.length;
}

enum DhikrPart { text, note, quran }

class Dhikr {
  Dhikr.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        repeat = j['repeat'] as int,
        title = j['title'] as String,
        parts = [
          for (final p in j['parts'] as List)
            for (final e in (p as Map<String, dynamic>).entries)
              (
                switch (e.key) {
                  'q' => DhikrPart.quran,
                  'n' => DhikrPart.note,
                  _ => DhikrPart.text,
                },
                e.value as String
              ),
        ];
  final int id;
  final int repeat;

  /// Chapter name, only where a group joins several chapters.
  final String title;
  final List<(DhikrPart, String)> parts;
}

Future<List<AdhkarGroup>> loadAdhkar() async {
  final raw = await rootBundle.loadString('assets/adhkar/adhkar.json');
  return [
    for (final g in jsonDecode(raw) as List)
      AdhkarGroup.fromJson(g as Map<String, dynamic>),
  ];
}

const _icons = {
  'morning': Icons.wb_sunny_outlined,
  'evening': Icons.nights_stay_outlined,
  'after_salah': Icons.mosque_outlined,
  'sleep': Icons.bedtime_outlined,
  'waking': Icons.alarm,
  'wudu': Icons.water_drop_outlined,
  'home': Icons.home_outlined,
  'masjid': Icons.volume_up_outlined,
  'istikhara': Icons.alt_route,
  'food': Icons.restaurant,
  'travel': Icons.directions_car_outlined,
  'worry': Icons.favorite_border,
  'money': Icons.account_balance_wallet_outlined,
  'sick': Icons.healing_outlined,
};

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  final _groups = loadAdhkar();

  @override
  void initState() {
    super.initState();
    AdhkarProgress.instance.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AdhkarProgress.instance, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Adhkar'))),
      body: FutureBuilder<List<AdhkarGroup>>(
        future: _groups,
        builder: (context, snap) {
          final groups = snap.data;
          if (groups == null) return const SizedBox.shrink();
          void open(AdhkarGroup g) {
            // Morning and evening are said once a day and stay finished; the
            // others (after the prayer, …) begin again when opened again.
            if (g.isDone && g.id != 'morning' && g.id != 'evening') {
              AdhkarProgress.instance.restart(g.id);
            }
            Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => DhikrListScreen(group: g)));
          }

          Widget big(AdhkarGroup g) => Expanded(
                child: Material(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => open(g),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(_icons[g.id],
                                color: scheme.primary, size: 32),
                            const Spacer(),
                            if (g.isDone)
                              Icon(Icons.check_circle, color: scheme.primary)
                            else if (g.finished > 0)
                              Text('${g.finished} / ${g.items.length}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary)),
                          ]),
                          const SizedBox(height: 12),
                          Text(context.lang.adhkarGroup(g.id, g.en),
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w700)),
                          Text(g.ar,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                  fontSize: 18,
                                  color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                big(groups[0]),
                const SizedBox(width: 12),
                big(groups[1]),
              ]),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: Icon(Icons.touch_app_outlined, color: scheme.primary),
                title: Text(context.t('Tasbih'),
                    style: const TextStyle(fontWeight: FontWeight.w500)),
                trailing: Icon(Icons.chevron_right, color: scheme.primary),
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TasbihScreen())),
              ),
              Divider(height: 1, color: scheme.outlineVariant),
              for (final g in groups.skip(2)) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(_icons[g.id], color: scheme.primary),
                  title: Text(context.lang.adhkarGroup(g.id, g.en),
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  trailing: Text(g.ar,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 20, color: scheme.primary)),
                  onTap: () => open(g),
                ),
                Divider(height: 1, color: scheme.outlineVariant),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// One group; tapping a card counts its repetitions.
class DhikrListScreen extends StatelessWidget {
  const DhikrListScreen({super.key, required this.group});
  final AdhkarGroup group;

  @override
  Widget build(BuildContext context) {
    final items = group.items;
    final progress = AdhkarProgress.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.lang.adhkarGroup(group.id, group.en)),
        actions: [
          IconButton(
            tooltip: context.t('Start again'),
            icon: const Icon(Icons.refresh),
            onPressed: () => progress.restart(group.id),
          ),
        ],
      ),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => ListenableBuilder(
          listenable: progress,
          builder: (context, _) {
            final d = items[i], left = group.left(d);
            return _DhikrCard(
              dhikr: d,
              left: left,
              onTap: () {
                if (left == 0) return;
                HapticFeedback.selectionClick();
                progress.count(group.id, d.id, d.repeat);
              },
            );
          },
        ),
      ),
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard(
      {required this.dhikr, required this.left, required this.onTap});
  final Dhikr dhikr;
  final int left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = left == 0;
    return Material(
      color: done ? scheme.primaryContainer : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: done ? scheme.primaryContainer : scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (dhikr.title.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(dhikr.title,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: quranFont,
                          fontSize: 17,
                          color: scheme.primary)),
                ),
              for (final (kind, text) in dhikr.parts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    kind == DhikrPart.quran ? showWasl(text) : text,
                    textDirection: TextDirection.rtl,
                    style: switch (kind) {
                      DhikrPart.quran => TextStyle(
                          fontFamily: quranFont,
                          fontSize: 25,
                          height: 1.9,
                          color: scheme.primary),
                      DhikrPart.text => const TextStyle(
                          fontFamily: quranFont, fontSize: 23, height: 1.8),
                      DhikrPart.note => TextStyle(
                          fontFamily: quranFont,
                          fontSize: 17,
                          height: 1.7,
                          color: scheme.onSurfaceVariant),
                    },
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    dhikr.repeat == 1
                        ? context.t('Once')
                        : context.t('{0} times', [dhikr.repeat]),
                    style: TextStyle(
                        fontSize: 13, color: scheme.onSurfaceVariant),
                  ),
                  const Spacer(),
                  Container(
                    constraints: const BoxConstraints(minWidth: 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: done
                        ? Icon(Icons.check, size: 20, color: scheme.onPrimary)
                        : Text('$left',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimary)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
