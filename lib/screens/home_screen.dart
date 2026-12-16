import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../data/quran_repository.dart' show totalPages;
import '../l10n.dart';
import '../main.dart' show brandFlame, brandPeach, quranFont;
import '../models/surah.dart';
import '../widgets/finish_wird.dart';
import '../widgets/quran_ink.dart';
import 'adhkar_screen.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'tasbih_screen.dart';
import 'wird_goal_sheet.dart';

/// Home: what to read now comes first, large; then the days in a row, the
/// shortcuts and the dua of the day.
class HomeScreen extends StatelessWidget {
  const HomeScreen(
      {super.key, required this.controller, required this.onOpenTab});
  final AppController controller;
  final ValueChanged<int> onOpenTab;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([c, c.wird]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              _Header(controller: c),
              const SizedBox(height: 12),
              _Hero(controller: c),
              const SizedBox(height: 10),
              _Second(controller: c),
              const SizedBox(height: 22),
              _Streak(controller: c),
              const SizedBox(height: 22),
              _Shortcuts(onOpenTab: onOpenTab),
              const SizedBox(height: 26),
              if (c.wird.dayAgo(0).weekday == DateTime.friday)
                _Line(
                  icon: Icons.mosque_outlined,
                  small: context.t('Today is Friday'),
                  title: context.t('Read Surah Al-Kahf'),
                  onTap: () => openReader(context, c, sura: 18),
                )
              else
                _DailyDua(controller: c),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Row(
      children: [
        const Expanded(
          child: Text('Maanshe Quran',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        ),
        IconButton(
          tooltip: context.t('Language'),
          icon: const Icon(Icons.language),
          onPressed: () => c
              .setLang(context.lang == AppLang.so ? AppLang.en : AppLang.so),
        ),
        IconButton(
          tooltip: context.t('Dark mode'),
          icon: ValueListenableBuilder<bool>(
            valueListenable: c.dark,
            builder: (_, d, __) => Icon(
                d ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          onPressed: c.toggleDark,
        ),
        IconButton(
          tooltip: context.t('Search the Quran'),
          icon: const Icon(Icons.search),
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SearchScreen(controller: c))),
        ),
      ],
    );
  }
}

/// "Al-Baqarah 2:24–36".
String _range(AppController c, Ayah from, Ayah to) {
  String place(Ayah a) => '${c.surah(a.sura).nameEn} ${a.sura}:${a.aya}';
  if (from.sura != to.sura) return '${place(from)} – ${place(to)}';
  return from.aya == to.aya ? place(from) : '${place(from)}–${to.aya}';
}

/// The large brown card: today's part while it is open, otherwise the last
/// place read.
class _Hero extends StatelessWidget {
  const _Hero({required this.controller});
  final AppController controller;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final w = c.wird;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final plan = w.isOpen;
    final pos = c.position;
    final surah = c.surah(plan ? w.from!.sura : pos.sura);

    final String label, title, pages;
    final double done;
    if (plan) {
      label = context.t('Today’s plan · {0}',
          [context.lang.amount(w.unit!, w.count)]);
      title = _range(c, w.from!, w.to!);
      pages = w.from!.page == w.endPage
          ? context.t('page {0}', [w.endPage])
          : context.t('pages {0}–{1}', [w.from!.page, w.endPage]);
      done = w.progress;
    } else {
      label = context.t('Continue reading');
      title = '${surah.nameEn} ${pos.sura}:${pos.aya}';
      pages = context.t('page {0}', [pos.page]);
      done = pos.page / totalPages;
    }

    Future<void> read() async {
      if (!plan) return openReader(context, c, sura: pos.sura, aya: pos.aya);
      final a = await w.resumeAt();
      if (!context.mounted) return;
      await openReader(context, c, sura: a.sura, aya: a.aya, wird: true);
    }

    const soft = TextStyle(fontSize: 14, color: Color(0xFFE9D3C0));
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return Material(
      color: dark ? const Color(0xFF4A3026) : const Color(0xFF5E3B2E),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: const _Stars(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 40,
                child: Row(
                  children: [
                    Expanded(child: Text(label, style: soft)),
                    if (plan)
                      TextButton(
                        style: TextButton.styleFrom(
                            foregroundColor: brandPeach,
                            visualDensity: VisualDensity.compact),
                        onPressed: () => showWirdGoal(context, c),
                        child: Text(context.t('Change')),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 92,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(surah.nameUthmani,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: quranFont,
                          fontSize: 56,
                          height: 1.5,
                          color: Colors.white)),
                ),
              ),
              const SizedBox(height: 4),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 2),
              Text(pages, textAlign: TextAlign.center, style: soft),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: done,
                  minHeight: 5,
                  color: brandFlame,
                  backgroundColor: Colors.white.withValues(alpha: .18),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: brandPeach,
                        foregroundColor: const Color(0xFF3A241B),
                        minimumSize: const Size.fromHeight(52),
                        shape: shape,
                        textStyle: Theme.of(context)
                            .textTheme
                            .labelLarge!
                            .copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700),
                      ),
                      icon: const Icon(Icons.menu_book, size: 21),
                      label: Text(context
                          .t(plan && !w.started ? 'Read' : 'Continue')),
                      onPressed: read,
                    ),
                  ),
                  if (plan) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size.fromHeight(52),
                          side: BorderSide(
                              color: Colors.white.withValues(alpha: .5)),
                          shape: shape,
                        ),
                        onPressed: () => completeWird(context, c),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(context.t('Done'))),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Eight-pointed stars, as on the covers of printed mushafs.
class _Stars extends CustomPainter {
  const _Stars();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: .07);
    void star(Offset at, double r) {
      for (final turn in [0.0, math.pi / 4]) {
        canvas
          ..save()
          ..translate(at.dx, at.dy)
          ..rotate(turn)
          ..drawRect(
              Rect.fromCircle(center: Offset.zero, radius: r), line)
          ..restore();
      }
    }

    for (final at in [Offset(0, size.height * .3), Offset(size.width, size.height * .3)]) {
      for (final r in [34.0, 52.0, 70.0, 88.0]) {
        star(at, r);
      }
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}

/// Under the large card: what it does not show itself.
class _Second extends StatelessWidget {
  const _Second({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final w = c.wird;
    if (!w.isSet) {
      return _Line(
        icon: Icons.flag_outlined,
        small: context.t('Daily plan'),
        title: context.t('Set my daily plan'),
        onTap: () => showWirdGoal(context, c),
      );
    }
    if (w.isOpen) {
      final pos = c.position;
      return _Line(
        icon: Icons.history,
        small: context.t('Last read · page {0}', [pos.page]),
        title: '${c.surah(pos.sura).nameEn} ${pos.sura}:${pos.aya}',
        onTap: () => openReader(context, c, sura: pos.sura, aya: pos.aya),
      );
    }
    return _Line(
      icon: Icons.check_circle,
      small: context
          .t('Next plan · {0}', [context.lang.amount(w.unit!, w.count)]),
      title: _range(c, w.from!, w.to!),
      action: context.t('Change'),
      onTap: () => showWirdGoal(context, c),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
      {required this.icon,
      required this.small,
      required this.title,
      required this.onTap,
      this.action});
  final IconData icon;
  final String small, title;
  final String? action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Row(
            children: [
              Icon(icon, color: scheme.primary, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(small,
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (action != null)
                Text(action!,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: scheme.primary))
              else
                Icon(Icons.chevron_right, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Days in a row and this week, from Saturday to Friday.
class _Streak extends StatelessWidget {
  const _Streak({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.wird;
    final scheme = Theme.of(context).colorScheme;
    final n = w.streak;
    final saturday = (w.dayAgo(0).weekday + 1) % 7; // days since then
    final muted = TextStyle(fontSize: 13, color: scheme.onSurfaceVariant);
    return Column(
      children: [
        Row(
          children: [
            Icon(Icons.local_fire_department,
                size: 30, color: n > 0 ? brandFlame : scheme.outlineVariant),
            const SizedBox(width: 6),
            Text('$n',
                key: const Key('streak'),
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(context.t('Day streak'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            if (w.bestStreak > 0)
              Text(context.t('Best {0}', [w.bestStreak]), style: muted),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = saturday; i > saturday - 7; i--)
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: w.doneDaysAgo(i)
                            ? brandFlame
                            : scheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(context.lang.weekdays[w.dayAgo(i).weekday - 1],
                        style: i == 0
                            ? TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary)
                            : muted),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          w.doneToday
              ? context.t('Today is done')
              : n > 0
                  ? context.t('Read today to keep it')
                  : context.t('Read your plan to start'),
          style: muted,
        ),
      ],
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  String _name(BuildContext context, String id) => context.lang
      .adhkarGroup(id, '${id[0].toUpperCase()}${id.substring(1)}');

  Future<void> _adhkar(BuildContext context, String id) async {
    final group = (await loadAdhkar()).firstWhere((g) => g.id == id);
    if (!context.mounted) return;
    await openAdhkar(context, group);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 29,
                  backgroundColor: scheme.surfaceContainerHighest,
                  foregroundColor: scheme.primary,
                  child: Icon(icon, size: 27),
                ),
                const SizedBox(height: 7),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        );
    return Row(
      children: [
        item(Icons.menu_book_outlined, context.t('All surahs'),
            () => onOpenTab(1)),
        item(
            Icons.wb_sunny_outlined,
            _name(context, 'morning'),
            () => _adhkar(context, 'morning')),
        item(
            Icons.nights_stay_outlined,
            _name(context, 'evening'),
            () => _adhkar(context, 'evening')),
        item(
            Icons.touch_app_outlined,
            context.t('Tasbih'),
            () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TasbihScreen()))),
      ],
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
        final style = quranStyle(context,
            size: 26, height: 1.9, color: scheme.onSurface);
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: Divider(color: scheme.outlineVariant)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(context.t('Dua of the day'),
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary)),
                ),
                Expanded(child: Divider(color: scheme.outlineVariant)),
              ],
            ),
            const SizedBox(height: 8),
            Text.rich(
                dua.sura == null
                    ? dhikrSpan(dua.text, style)
                    : TextSpan(text: showWasl(dua.text), style: style),
                key: const Key('dua'),
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl),
            const SizedBox(height: 8),
            Text(
                dua.sura == null
                    ? context.t('From Hisn al-Muslim')
                    : '${controller.surah(dua.sura!).nameEn} '
                        '${dua.sura}:${dua.aya}',
                style:
                    TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
          ],
        );
      },
    );
  }
}
