import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../main.dart' show brandFlame, quranFont;
import '../models/surah.dart';
import '../widgets/finish_wird.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'wird_goal_sheet.dart';
import '../l10n.dart';

/// Home: the streak, today's wird and the last place read.
class HomeScreen extends StatelessWidget {
  const HomeScreen(
      {super.key, required this.controller, required this.onOpenTab});
  final AppController controller;
  final ValueChanged<int> onOpenTab;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maanshe Quran'),
        actions: [
          IconButton(
            tooltip: context.t('Language'),
            icon: const Icon(Icons.language),
            onPressed: () => c.setLang(
                context.lang == AppLang.so ? AppLang.en : AppLang.so),
          ),
          IconButton(
            tooltip: context.t('Search the Quran'),
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SearchScreen(controller: c))),
          ),
          IconButton(
            tooltip: context.t('Dark mode'),
            icon: ValueListenableBuilder<bool>(
              valueListenable: c.dark,
              builder: (_, d, __) =>
                  Icon(d ? Icons.light_mode : Icons.dark_mode),
            ),
            onPressed: c.toggleDark,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([c, c.wird]),
        builder: (context, _) {
          final pos = c.position;
          final s = c.surah(pos.sura);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StreakCard(controller: c),
              const SizedBox(height: 12),
              _WirdCard(controller: c),
              const SizedBox(height: 12),
              _LastRead(
                title: '${s.nameEn} ${pos.sura}:${pos.aya}',
                nameAr: s.nameAr,
                page: pos.page,
                onTap: () =>
                    openReader(context, c, sura: pos.sura, aya: pos.aya),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Shortcut(
                      icon: Icons.menu_book_outlined,
                      label: context.t('All surahs'),
                      onTap: () => onOpenTab(1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Shortcut(
                      icon: Icons.wb_twilight_outlined,
                      label: context.t('Daily adhkar'),
                      onTap: () => onOpenTab(2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (c.wird.dayAgo(0).weekday == DateTime.friday)
                _KahfCard(
                  nameAr: c.surah(18).nameAr,
                  onTap: () => openReader(context, c, sura: 18),
                )
              else
                _DailyDua(controller: c),
            ],
          );
        },
      ),
    );
  }
}

BoxDecoration _box(ColorScheme scheme, [Color? color]) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      border: color == null ? Border.all(color: scheme.outlineVariant) : null,
    );

/// Days in a row, with the last seven days.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.wird;
    final scheme = Theme.of(context).colorScheme;
    final n = w.streak;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box(scheme),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department,
                  size: 44, color: n > 0 ? brandFlame : scheme.outlineVariant),
              const SizedBox(width: 10),
              Text('$n',
                  key: const Key('streak'),
                  style: const TextStyle(
                      fontSize: 36, fontWeight: FontWeight.w700, height: 1.1)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('Day streak'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(
                      w.doneToday
                          ? context.t('Today is done')
                          : n > 0
                              ? context.t('Read today to keep it')
                              : context.t('Read your plan to start'),
                      style: TextStyle(
                          fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (w.bestStreak > 0)
                Text(context.t('Best {0}', [w.bestStreak]),
                    style: TextStyle(
                        fontSize: 13, color: scheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 6; i >= 0; i--)
                Column(
                  children: [
                    Text(context.lang.weekdays[w.dayAgo(i).weekday - 1],
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                i == 0 ? FontWeight.w700 : FontWeight.w400,
                            color: i == 0
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant)),
                    const SizedBox(height: 5),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: w.doneDaysAgo(i)
                            ? brandFlame
                            : scheme.surfaceContainerHighest,
                        border: i == 0
                            ? Border.all(color: scheme.primary, width: 1.5)
                            : null,
                      ),
                      child: w.doneDaysAgo(i)
                          ? const Icon(Icons.check,
                              size: 18, color: Color(0xFF3A2410))
                          : null,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Today's part: from, to, progress and the buttons.
class _WirdCard extends StatelessWidget {
  const _WirdCard({required this.controller});
  final AppController controller;

  AppController get c => controller;

  String _place(Ayah a) => '${c.surah(a.sura).nameEn} ${a.sura}:${a.aya}';

  Future<void> _read(BuildContext context) async {
    final a = await c.wird.resumeAt();
    if (!context.mounted) return;
    await openReader(context, c, sura: a.sura, aya: a.aya, wird: true);
  }

  @override
  Widget build(BuildContext context) {
    final w = c.wird;
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 13, color: scheme.onSurfaceVariant);
    const strong = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final wide = FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48), shape: shape);

    final List<Widget> body;
    if (!w.isSet) {
      body = [
        Text(context.t('Daily plan'), style: strong),
        const SizedBox(height: 4),
        Text(
            context.t('Choose how much to read each day: ayat, pages, hizb or juz. Every day continues where you stopped.'),
            style: muted),
        const SizedBox(height: 14),
        FilledButton(
          style: wide,
          onPressed: () => showWirdGoal(context, c),
          child: Text(context.t('Set my daily plan')),
        ),
      ];
    } else {
      final from = w.from!, to = w.to!;
      final goal = context.lang.amount(w.unit!, w.count);
      final String range;
      if (from.sura != to.sura) {
        range = '${_place(from)} – ${_place(to)}';
      } else if (from.aya != to.aya) {
        range = '${_place(from)}–${to.aya}';
      } else {
        range = _place(from);
      }
      body = [
        Row(
          children: [
            Expanded(
              child: Text(
                  w.isOpen
                      ? context.t('Today’s plan · {0}', [goal])
                      : context.t('Next plan · {0}', [goal]),
                  style: muted),
            ),
            TextButton(
              style:
                  TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: () => showWirdGoal(context, c),
              child: Text(context.t('Change')),
            ),
          ],
        ),
        Text(range, style: strong),
        const SizedBox(height: 2),
        Text(
            from.page == w.endPage
                ? context.t('page {0}', [from.page])
                : context.t('pages {0}–{1}', [from.page, w.endPage]),
            style: muted),
        if (w.isOpen) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: w.progress,
              minHeight: 7,
              backgroundColor: scheme.surface,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: wide,
                  icon: const Icon(Icons.menu_book, size: 20),
                  label: Text(context.t(w.started ? 'Continue' : 'Read')),
                  onPressed: () => _read(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: BorderSide(color: scheme.primary),
                    shape: shape,
                  ),
                  icon: const Icon(Icons.check, size: 20),
                  label: Text(context.t('Done')),
                  onPressed: () => completeWird(context, c),
                ),
              ),
            ],
          ),
        ],
      ];
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box(scheme, scheme.primaryContainer),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: scheme.primary),
              const SizedBox(width: 10),
              Flexible(
                child: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card that continues reading from the last position.
class _LastRead extends StatelessWidget {
  const _LastRead({
    required this.title,
    required this.nameAr,
    required this.page,
    required this.onTap,
  });
  final String title;
  final String nameAr;
  final int page;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Icon(Icons.history, color: scheme.primary, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('Last read · page {0}', [page]),
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 3),
                    Text(title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(nameAr,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 22)),
            ],
          ),
        ),
      ),
    );
  }
}

/// On Fridays: Surah Al-Kahf.
class _KahfCard extends StatelessWidget {
  const _KahfCard({required this.nameAr, required this.onTap});
  final String nameAr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.mosque_outlined, color: scheme.primary, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('Today is Friday'),
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 3),
                    Text(context.t('Read Surah Al-Kahf'),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(nameAr,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 22)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One dua, another one each day.
class _DailyDua extends StatelessWidget {
  const _DailyDua({required this.controller});
  final AppController controller;
  static final _duas = loadDailyDuas();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<List<DailyDua>>(
      future: _duas,
      builder: (context, snap) {
        final all = snap.data;
        if (all == null) return const SizedBox.shrink();
        final dua = duaFor(controller.wird.dayAgo(0), all);
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: _box(scheme),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome, color: scheme.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(context.t('Dua of the day'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 10),
              Text(dua.sura == null ? dua.text : showWasl(dua.text),
                  key: const Key('dua'),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: quranFont,
                      fontSize: 23,
                      height: 1.85,
                      color: dua.sura == null ? null : scheme.primary)),
              const SizedBox(height: 6),
              Text(
                  dua.sura == null
                      ? context.t('From Hisn al-Muslim')
                      : '${controller.surah(dua.sura!).nameEn} '
                          '${dua.sura}:${dua.aya}',
                  style: TextStyle(
                      fontSize: 13, color: scheme.onSurfaceVariant)),
            ],
          ),
        );
      },
    );
  }
}
