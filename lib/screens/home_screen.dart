import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../data/quran_repository.dart' show totalPages;
import '../l10n.dart';
import '../main.dart' show brandFlame, brandPeach, brandTan, quranFont;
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
                const SizedBox(height: 14),
                _Second(controller: c),
                const SizedBox(height: 14),
                _Streak(controller: c),
                const SizedBox(height: 22),
                _Shortcuts(onOpenTab: onOpenTab),
                const SizedBox(height: 22),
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
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Maanshe Quran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              Text(
                  context.lang.date(c.wird.dayAgo(0)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
        IconButton(
          tooltip: context.t('Language'),
          icon: const Icon(Icons.language),
          onPressed: () =>
              c.setLang(context.lang == AppLang.so ? AppLang.en : AppLang.so),
        ),
        IconButton(
          tooltip: context.t('Dark mode'),
          icon: ValueListenableBuilder<bool>(
            valueListenable: c.dark,
            builder: (_, d, __) =>
                Icon(d ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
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
      label = context
          .t('Today’s plan · {0}', [context.lang.amount(w.unit!, w.count)]);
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
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF543629), Color(0xFF3A251C)]
              : const [Color(0xFF70483A), Color(0xFF4A2D22)],
        ),
        boxShadow: [
          if (!dark)
            const BoxShadow(
                color: Color(0x404A2D22), blurRadius: 20, offset: Offset(0, 8)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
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
                            color: Color(0xFFFFE9CF))),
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
                                  fontSize: 17, fontWeight: FontWeight.w700),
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
      ),
    );
  }
}

/// A star behind the name of the surah and a pattern of stars over the card,
/// as on the covers of printed mushafs.
class _Stars extends CustomPainter {
  const _Stars();

  @override
  void paint(Canvas canvas, Size size) {
    Path star(Offset at, double r) {
      // Two squares, one turned by an eighth: sixteen corners.
      final path = Path();
      for (var k = 0; k < 16; k++) {
        final a = k * math.pi / 8;
        final d = k.isEven ? r : r * .765;
        final p = at + Offset(math.cos(a), math.sin(a)) * d;
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path..close();
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: .05);
    const step = 46.0;
    for (var y = 0.0; y < size.height + step; y += step) {
      for (var x = size.width / 2 % step - step;
          x < size.width + step;
          x += step) {
        canvas.drawPath(star(Offset(x, y), step / 2), line);
      }
    }

    final middle = Offset(size.width / 2, 97);
    canvas.drawPath(
        star(middle, 80),
        Paint()
          ..shader = RadialGradient(colors: [
            brandFlame.withValues(alpha: .22),
            brandFlame.withValues(alpha: .04),
          ]).createShader(Rect.fromCircle(center: middle, radius: 80)));
    for (final r in [80.0, 74.0]) {
      canvas.drawPath(
          star(middle, r),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = const Color(0xFFE3B88F).withValues(alpha: .28));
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
      small:
          context.t('Next plan · {0}', [context.lang.amount(w.unit!, w.count)]),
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
    return _Panel(
      child: Column(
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
                        height: 34,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(11),
                          color: w.doneDaysAgo(i)
                              ? brandFlame
                              : scheme.surfaceContainerHighest,
                          border: i == 0
                              ? Border.all(color: scheme.primary, width: 1.5)
                              : null,
                        ),
                        child: w.doneDaysAgo(i)
                            ? const Center(
                                child: Icon(Icons.check,
                                    size: 19, color: Color(0xFF3A2410)))
                            : null,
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
      ),
    );
  }
}

/// A quiet card: a thin border on the colour of the page.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.color});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: color ?? (dark ? scheme.surfaceContainer : Colors.white),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  String _name(BuildContext context, String id) =>
      context.lang.adhkarGroup(id, '${id[0].toUpperCase()}${id.substring(1)}');

  Future<void> _adhkar(BuildContext context, String id) async {
    final group = (await loadAdhkar()).firstWhere((g) => g.id == id);
    if (!context.mounted) return;
    await openAdhkar(context, group);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget item(IconData icon, Color color, String label, VoidCallback onTap) =>
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Column(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: color.withValues(alpha: dark ? .22 : .28),
                  ),
                  child: Icon(icon,
                      size: 28, color: dark ? color : const Color(0xFF5E3B2E)),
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
        item(Icons.menu_book_outlined, brandTan, context.t('All surahs'),
            () => onOpenTab(1)),
        item(Icons.wb_sunny_outlined, const Color(0xFFF4BE5A),
            _name(context, 'morning'), () => _adhkar(context, 'morning')),
        item(Icons.nights_stay_outlined, const Color(0xFFA9A0C8),
            _name(context, 'evening'), () => _adhkar(context, 'evening')),
        item(
            Icons.touch_app_outlined,
            const Color(0xFF9DB58C),
            context.t('Tasbih'),
            () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const TasbihScreen()))),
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
        final style =
            quranStyle(context, size: 26, height: 1.9, color: scheme.onSurface);
        final rule = scheme.primary.withValues(alpha: .25);
        return _Panel(
          color: scheme.primaryContainer,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Divider(color: rule)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(context.t('Dua of the day'),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary)),
                  ),
                  Expanded(child: Divider(color: rule)),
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
          ),
        );
      },
    );
  }
}
