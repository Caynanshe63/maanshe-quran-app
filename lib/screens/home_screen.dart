import 'package:flutter/material.dart';

import '../adhkar_progress.dart';
import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../widgets/finish_wird.dart';
import '../widgets/prayer_card.dart';
import '../widgets/quran_ink.dart';
import 'adhkar_screen.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'wird_goal_sheet.dart';

const _side = 16.0; // margin of the page, and inside a card

/// The page behind the cards of Home; null is the usual page colour.
Color? homePage(Brightness b) =>
    b == Brightness.dark ? null : const Color(0xFFF6EADB);

/// Home in cards: the days in a row, the plan, the last place read, what is
/// done today, the prayer times and the dua of the day.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppController get c => widget.controller;

  /// Kept while another screen is open over Home: the position changes with
  /// every ayah read there, and nobody sees Home.
  Widget? _last;

  @override
  Widget build(BuildContext context) {
    final bright = Theme.of(context).brightness;
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    return AnnotatedRegion(
      value: barStyle(bright),
      child: Scaffold(
        // A little darker than the cards.
        backgroundColor: homePage(bright),
        body: Column(
          children: [
            _Header(controller: c),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([c, c.wird]),
                builder: (context, _) => _last = !onTop && _last != null
                    ? _last!
                    : ListView(
                        padding: const EdgeInsets.only(top: 14, bottom: 12),
                        children: [
                          _Card(child: _Week(controller: c)),
                          _Plan(controller: c),
                          _Card(child: _LastRead(controller: c)),
                          _Card(child: _Today(controller: c)),
                          const _Card(child: PrayerCard()),
                          if (c.wird.dayAgo(0).weekday == DateTime.friday)
                            _Card(
                              child: _Line(
                                small: context.t('Today is Friday'),
                                title: context.t('Read Surah Al-Kahf'),
                                arabic: c.surah(18).nameAr,
                                onTap: () => openReader(context, c, sura: 18),
                              ),
                            ),
                          if (c.wird.dayAgo(0).weekday != DateTime.friday)
                            _DailyDua(controller: c),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flat, with a thin border.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.color});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, 0, _side, 12),
      child: Material(
        color:
            color ?? (dark ? const Color(0xFF2A1F19) : const Color(0xFFFFFDFA)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
              color: dark ? scheme.outlineVariant : const Color(0xFFE5D0B9)),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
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
    return Material(
      color: barColor(Theme.of(context).brightness),
      borderRadius: const BorderRadius.vertical(bottom: barCorners),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_side, 8, 6, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Maanshe Quran',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 22,
                            color: onBar,
                            fontWeight: FontWeight.w700)),
                    Text(context.lang.date(c.wird.dayAgo(0)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14, color: onBar.withValues(alpha: .8))),
                  ],
                ),
              ),
              IconButton(
                color: onBar,
                tooltip: context.t('Language'),
                icon: const Icon(Icons.language),
                onPressed: () => c.setLang(
                    context.lang == AppLang.so ? AppLang.en : AppLang.so),
              ),
              IconButton(
                color: onBar,
                tooltip: context.t('Dark mode'),
                icon: ValueListenableBuilder<bool>(
                  valueListenable: c.dark,
                  builder: (_, d, __) => Icon(
                      d ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                ),
                onPressed: c.toggleDark,
              ),
              IconButton(
                color: onBar,
                tooltip: context.t('Search the Quran'),
                icon: const Icon(Icons.search),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SearchScreen(controller: c))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Al-Baqarah 2:24–36", or two lines for two surahs.
String _range(AppController c, Ayah from, Ayah to) {
  String place(Ayah a) => '${c.surah(a.sura).nameEn} ${a.sura}:${a.aya}';
  if (from.sura != to.sura) {
    return '${place(from)} –\n${place(to)}';
  }
  return from.aya == to.aya ? place(from) : '${place(from)}–${to.aya}';
}

/// Today's part, or the next one once today is done, with a large tick.
class _Plan extends StatelessWidget {
  const _Plan({required this.controller});
  final AppController controller;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final w = c.wird;
    final scheme = Theme.of(context).colorScheme;
    if (!w.isSet) {
      return _Card(
        color: scheme.primaryContainer,
        child: _Line(
          small: context.t('Daily plan'),
          title: context.t('Set my daily plan'),
          onTap: () => showWirdGoal(context, c),
        ),
      );
    }
    final open = w.isOpen;
    final amount = context.lang.amount(w.unit!, w.count);
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    return _Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(_side),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          open
                              ? context.t('Today’s plan · {0}', [amount])
                              : context.t('Next plan · {0}', [amount]),
                          style: muted),
                      const SizedBox(height: 3),
                      Text(_range(c, w.from!, w.to!),
                          style: const TextStyle(
                              fontSize: 20,
                              height: 1.25,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                          w.from!.page == w.endPage
                              ? context.t('page {0}', [w.endPage])
                              : context.t(
                                  'pages {0}–{1}', [w.from!.page, w.endPage]),
                          style: muted),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _Tick(
                    done: !open,
                    onTap: open ? () => completeWird(context, c) : null),
              ],
            ),
            if (open && w.started) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: w.progress,
                minHeight: 5,
                borderRadius: BorderRadius.circular(3),
                backgroundColor: scheme.primary.withValues(alpha: .18),
              ),
            ],
            const SizedBox(height: 12),
            // The plan itself is changed in the settings.
            if (open)
              FilledButton(
                  onPressed: () => _readPlan(context, c),
                  child: Text(context.t('Read')))
            else
              Text(context.t('Today is done'),
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary)),
          ],
        ),
      ),
    );
  }
}

Future<void> _readPlan(BuildContext context, AppController c) async {
  final a = await c.wird.resumeAt();
  if (!context.mounted) return;
  await openReader(context, c, sura: a.sura, aya: a.aya, wird: true);
}

/// A ring to tap when the part is read; full once it is done.
class _Tick extends StatelessWidget {
  const _Tick({required this.done, required this.onTap});
  final bool done;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Semantics(
          button: !done,
          checked: done,
          label: context.t('Done'),
          child: Material(
            key: const Key('tick'),
            color: done ? scheme.primary : Colors.transparent,
            shape: CircleBorder(
                side: BorderSide(color: scheme.primary, width: 2.5)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox.square(
                dimension: 62,
                child: Icon(Icons.check_rounded,
                    size: 40,
                    color: done
                        ? scheme.onPrimary
                        : scheme.primary.withValues(alpha: .45)),
              ),
            ),
          ),
        ),
        if (!done) ...[
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: Text(context.t('Done'),
                style: TextStyle(fontSize: 13, color: scheme.primary)),
          ),
        ],
      ],
    );
  }
}

/// The last place read, in one line.
class _LastRead extends StatelessWidget {
  const _LastRead({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller, pos = controller.position;
    final scheme = Theme.of(context).colorScheme;
    void read() => openReader(context, c, sura: pos.sura, aya: pos.aya);
    return InkWell(
      onTap: read,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_side, 10, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('Last read · page {0}', [pos.page]),
                      style: TextStyle(
                          fontSize: 14, color: scheme.onSurfaceVariant)),
                  Text('${c.surah(pos.sura).nameEn} ${pos.sura}:${pos.aya}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16)),
              onPressed: read,
              child: Text(context.t('Continue')),
            ),
          ],
        ),
      ),
    );
  }
}

/// What is done today: the plan and the adhkar of morning and evening.
class _Today extends StatefulWidget {
  const _Today({required this.controller});
  final AppController controller;

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> {
  final _groups = loadAdhkar();

  @override
  void initState() {
    super.initState();
    AdhkarProgress.instance.load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<AdhkarGroup>>(
        future: _groups,
        builder: (context, snap) => ListenableBuilder(
          listenable: AdhkarProgress.instance,
          builder: (context, _) => _content(context, snap.data),
        ),
      );

  void _openQuran() {
    final c = widget.controller;
    if (!c.wird.isSet) {
      showWirdGoal(context, c);
    } else if (c.wird.isOpen) {
      _readPlan(context, c);
    } else {
      openReader(context, c, sura: c.position.sura, aya: c.position.aya);
    }
  }

  Widget _content(BuildContext context, List<AdhkarGroup>? groups) {
    final w = widget.controller.wird;
    AdhkarGroup? group(String id) =>
        groups?.where((g) => g.id == id).firstOrNull;
    double said(AdhkarGroup? g) => g == null ? 0 : g.finished / g.items.length;
    void Function()? open(AdhkarGroup? g) =>
        g == null ? null : () => openAdhkar(context, g);

    final morning = group('morning'), evening = group('evening');
    final parts = [
      (
        context.t('Quran'),
        w.doneToday ? 1.0 : (w.isSet ? w.progress : 0.0),
        _openQuran
      ),
      (context.t('Morning adhkar'), said(morning), open(morning)),
      (context.t('Evening adhkar'), said(evening), open(evening)),
    ];
    const bold = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(_side, 0, _side, 4),
            child: Row(
              children: [
                Expanded(
                    child: Text(context.t('Today’s progress'), style: bold)),
                Text(
                    '${parts.where((p) => p.$2 >= 1).length}'
                    ' / ${parts.length}',
                    key: const Key('today'),
                    style: bold),
              ],
            ),
          ),
          for (final (name, part, open) in parts)
            InkWell(onTap: open, child: _part(context, name, part)),
        ],
      ),
    );
  }

  Widget _part(BuildContext context, String name, double part) {
    final scheme = Theme.of(context).colorScheme;
    final full = part >= 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _side, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(name, style: const TextStyle(fontSize: 14)),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: part,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
          SizedBox(
            width: 48,
            child: Text('${(part * 100).floor()}%',
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: full ? FontWeight.w700 : FontWeight.w400,
                    color: full ? scheme.primary : scheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
      {required this.small,
      required this.title,
      required this.onTap,
      this.arabic});
  final String small, title;
  final String? arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _side, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(small,
                      style: TextStyle(
                          fontSize: 14, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (arabic != null)
              Text(arabic!,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 21, color: scheme.primary))
            else
              Icon(Icons.chevron_right, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

/// Days in a row, and this week from Saturday to Friday: a day that was read
/// is a full circle, today has a ring.
class _Week extends StatelessWidget {
  const _Week({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.wird;
    final scheme = Theme.of(context).colorScheme;
    final saturday = (w.dayAgo(0).weekday + 1) % 7; // days since then
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, 12, _side, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('${w.streak}',
                  key: const Key('streak'),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(width: 7),
              Expanded(
                child: Text(context.t('Day streak'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500)),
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
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: w.doneDaysAgo(i)
                            ? scheme.primary
                            : i == 0
                                ? null
                                : scheme.surfaceContainerHighest,
                        border: i == 0
                            ? Border.all(color: scheme.primary, width: 2)
                            : null,
                      ),
                      child: Text(
                        context.lang.weekdays[w.dayAgo(i).weekday - 1],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: w.doneDaysAgo(i) || i == 0
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: w.doneDaysAgo(i)
                              ? scheme.onPrimary
                              : i == 0
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One dua, another one each day, in a frame like the opening of a surah.
class _DailyDua extends StatelessWidget {
  const _DailyDua({required this.controller});
  final AppController controller;
  static final _duas = loadDailyDuas();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    return FutureBuilder<List<DailyDua>>(
      future: _duas,
      builder: (context, snap) {
        final all = snap.data;
        if (all == null) return const SizedBox.shrink();
        final dua = duaFor(controller.wird.dayAgo(0), all);
        final style =
            quranStyle(context, size: 29, height: 2, color: scheme.onSurface);
        const edge = brandTan;
        const rule = Expanded(child: Divider(height: 1, color: edge));
        return _Card(
          child: Container(
            margin: const EdgeInsets.all(6),
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
            decoration: BoxDecoration(
              border: Border.all(color: edge),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    rule,
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(context.t('Dua of the day'),
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary)),
                    ),
                    rule,
                  ],
                ),
                const SizedBox(height: 12),
                Text.rich(
                    dua.sura == null
                        ? dhikrSpan(dua.text, style)
                        : TextSpan(text: showWasl(dua.text), style: style),
                    key: const Key('dua'),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl),
                const SizedBox(height: 10),
                Text(
                    dua.sura == null
                        ? context.t('From Hisn al-Muslim')
                        : '${controller.surah(dua.sura!).nameEn} '
                            '${dua.sura}:${dua.aya}',
                    textAlign: TextAlign.center,
                    style: muted),
              ],
            ),
          ),
        );
      },
    );
  }
}
