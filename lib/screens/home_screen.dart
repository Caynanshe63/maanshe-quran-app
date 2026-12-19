import 'package:flutter/material.dart';

import '../adhkar_progress.dart';
import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../hifz.dart';
import '../l10n.dart';
import '../main.dart';
import '../ramadan.dart';
import '../salah.dart';
import '../widgets/finish_wird.dart';
import '../widgets/prayer_card.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'adhkar_screen.dart';
import 'hifz_screen.dart';
import 'history_screen.dart';
import 'reader_common.dart';
import 'salah_screen.dart';
import 'search_screen.dart';
import 'wird_goal_sheet.dart';

const _side = 16.0; // margin of the page, and inside a card

/// Home: the prayer times, the plan, the week, what is done today, the last place read and a dua.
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
        body: Column(
          children: [
            _Header(controller: c),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([c, c.wird]),
                builder: (context, _) => _last = !onTop && _last != null
                    ? _last!
                    : ListView(
                        padding: const EdgeInsets.only(top: 12, bottom: 12),
                        children: [
                          _Card(
                              color: strongColor(context),
                              child: const PrayerCard()),
                          _Plan(controller: c),
                          if (Ramadan.near(c.wird.dayAgo(0)))
                            _Card(child: _RamadanLine(controller: c)),
                          if (c.isNight && !c.mulkReadTonight)
                            _Card(
                              child: _Line(
                                small: context.t('Before sleep'),
                                title: context.t('Read Surah Al-Mulk'),
                                arabic: c.surah(67).nameAr,
                                onTap: () {
                                  c.markMulk();
                                  openReader(context, c, sura: 67);
                                },
                              ),
                            ),
                          _Card(child: _HifzLine(controller: c)),
                          _Card(
                              child: InkWell(
                                  onTap: () => openHistory(context, c),
                                  child: _Week(controller: c))),
                          _Card(child: _Today(controller: c)),
                          _Card(child: _LastRead(controller: c)),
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

class _Card extends StatelessWidget {
  const _Card({required this.child, this.color});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Tile(
      margin: const EdgeInsets.fromLTRB(_side, 0, _side, 12),
      color: color,
      child: child);
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Material(
      color: barColor(Theme.of(context).brightness),
      shape: Border(
          bottom:
              BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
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
                    Text('Maanshe Quran',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 22,
                            color: onBar(context),
                            fontWeight: FontWeight.w700)),
                    Text(context.lang.date(c.wird.dayAgo(0)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: onBarSoft(context))),
                    Text(context.lang.hijriDate(hijri(c.wird.dayAgo(0))),
                        key: const Key('hijri'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: accent(context))),
                  ],
                ),
              ),
              IconButton(
                color: onBar(context),
                tooltip: context.t('Language'),
                icon: const Icon(Icons.language),
                onPressed: () => c.setLang(
                    context.lang == AppLang.so ? AppLang.en : AppLang.so),
              ),
              IconButton(
                color: onBar(context),
                tooltip: context.t('Dark mode'),
                icon: ValueListenableBuilder<bool>(
                  valueListenable: c.dark,
                  builder: (_, d, __) => Icon(
                      d ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                ),
                onPressed: c.toggleDark,
              ),
              IconButton(
                color: onBar(context),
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
        child: _Line(
          small: context.t('Daily plan'),
          title: context.t('Set my daily plan'),
          onTap: () => showWirdGoal(context, c),
        ),
      );
    }
    final open = w.isOpen;
    final dark = scheme.brightness == Brightness.dark;
    final amount = context.lang.amount(w.unit!, w.count);
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final part = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                  context.t(open ? 'Today’s plan · {0}' : 'Next plan · {0}',
                      [amount]),
                  style: muted),
            ),
            const SizedBox(width: 10),
            Text(
                w.from!.page == w.endPage
                    ? context.t('page {0}', [w.endPage])
                    : context.t('pages {0}–{1}', [w.from!.page, w.endPage]),
                style: muted),
          ],
        ),
        const SizedBox(height: 6),
        Text(ayahRange(c, w.from!, w.to!),
            style: TextStyle(
                fontSize: open ? 23 : 18,
                height: 1.25,
                fontWeight: FontWeight.w700)),
      ],
    );
    // The plan itself is changed in the settings.
    return _Card(
      child: Padding(
        padding: const EdgeInsets.all(_side),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (open) ...[
              part,
              if (w.started) ...[
                const SizedBox(height: 14),
                LinearProgressIndicator(
                  value: w.progress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 54),
                            // The gold is for the tick beside it.
                            backgroundColor:
                                dark ? scheme.primaryContainer : null,
                            foregroundColor: dark ? scheme.onSurface : null),
                        onPressed: () => _readPlan(context, c),
                        child: Text(context.t('Read'))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('tick'),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 54),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          backgroundColor: gold,
                          foregroundColor: onGold),
                      onPressed: () => completeWird(context, c),
                      icon: const Icon(Icons.check_rounded, size: 30),
                      label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(context.t('Done'))),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Container(
                    key: const Key('tick'),
                    width: 54,
                    height: 54,
                    decoration: const BoxDecoration(
                        color: gold, shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded,
                        size: 36, color: onGold),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(context.t('Today is done'),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: scheme.outlineVariant),
              ),
              part,
            ],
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
            Icon(Icons.auto_stories_outlined, color: scheme.primary),
            const SizedBox(width: 14),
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

/// What is done today: the plan, the prayers and the adhkar.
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
    Salah.instance.loadOnce();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<AdhkarGroup>>(
        future: _groups,
        builder: (context, snap) => ListenableBuilder(
          listenable:
              Listenable.merge([AdhkarProgress.instance, Salah.instance]),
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

    final prayed = Salah.instance.prayedOn(w.dayAgo(0));
    final morning = group('morning'), evening = group('evening');
    final parts = [
      (
        context.t('Quran'),
        w.doneToday ? 1.0 : (w.isSet ? w.progress : 0.0),
        null,
        _openQuran
      ),
      (
        context.t('Prayers'),
        prayed / 5,
        '$prayed / 5',
        () => openSalah(context)
      ),
      (context.t('Morning adhkar'), said(morning), null, open(morning)),
      (context.t('Evening adhkar'), said(evening), null, open(evening)),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (name, part, text, open) in parts)
                Expanded(
                    child: InkWell(
                        onTap: open, child: _part(context, name, part, text))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _part(
      BuildContext context, String name, double part, String? text) {
    final scheme = Theme.of(context).colorScheme;
    final full = part >= 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
      child: Column(
        children: [
          SizedBox.square(
            dimension: 62,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: part,
                  strokeWidth: 6,
                  color: full ? gold : scheme.primary,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
                Center(
                  child: full
                      ? Icon(Icons.check_rounded,
                          size: 34, color: scheme.onSurface)
                      : Text(text ?? '${(part * 100).floor()}%',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.2)),
        ],
      ),
    );
  }
}

/// Memorising: what is to be reviewed today.
class _HifzLine extends StatefulWidget {
  const _HifzLine({required this.controller});
  final AppController controller;

  @override
  State<_HifzLine> createState() => _HifzLineState();
}

class _HifzLineState extends State<_HifzLine> {
  @override
  void initState() {
    super.initState();
    Hifz.instance.loadOnce();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Hifz.instance,
        builder: (context, _) {
          final c = widget.controller, h = Hifz.instance;
          final due = h.dueOn(c.wird.dayAgo(0)).length;
          return _Line(
            small: context.t('Memorising'),
            title: due > 0
                ? context.t('Review today: {0}',
                    [context.t(due == 1 ? '{0} ayah' : '{0} ayat', [due])])
                : h.surahs.isEmpty
                    ? context.t('Start memorising')
                    : context.t('Nothing to review today'),
            onTap: () => openHifz(context, c),
          );
        },
      );
}

/// The days until Ramadan, or the day of it; opens the plan, where a khatma
/// for Ramadan is chosen.
class _RamadanLine extends StatelessWidget {
  const _RamadanLine({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final today = controller.wird.dayAgo(0);
    final day = Ramadan.dayOf(today);
    return _Line(
      key: const Key('ramadan'),
      small: context.t('Khatma in Ramadan'),
      title: day > 0
          ? context.t('Day {0} of Ramadan', [day])
          : context.t('Ramadan in about {0}',
              [context.lang.days(Ramadan.daysUntil(today))]),
      arabic: 'رمضان',
      onTap: () => showWirdGoal(context, controller),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
      {super.key,
      required this.small,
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

/// Days in a row, and this week from Saturday to Friday as in a calendar: a
/// day that was read has a check mark, today has a gold ring.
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
                      fontSize: 30, height: 1.1, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(context.t('Day streak'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500)),
              ),
              if (w.bestStreak > 0)
                Text(context.t('Best {0}', [w.bestStreak]), style: muted),
              const SizedBox(width: 4),
              Baseline(
                  baseline: 18,
                  baselineType: TextBaseline.alphabetic,
                  child: Icon(Icons.chevron_right, color: scheme.primary)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = saturday; i > saturday - 7; i--)
                Expanded(
                  child: Column(
                    children: [
                      Text(context.lang.weekdays[w.dayAgo(i).weekday - 1],
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  i == 0 ? FontWeight.w700 : FontWeight.w400,
                              color: i == 0
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant)),
                      const SizedBox(height: 5),
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: w.doneDaysAgo(i) ? strongColor(context) : null,
                          border:
                              i == 0 ? Border.all(color: gold, width: 3) : null,
                        ),
                        child: w.doneDaysAgo(i)
                            ? Icon(Icons.check_rounded, size: 23, color: onBar(context))
                            : Text('${w.dayAgo(i).day}',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: i == 0
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: i < 0
                                        ? scheme.onSurfaceVariant
                                        : scheme.onSurface)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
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
    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    return FutureBuilder<List<DailyDua>>(
      future: _duas,
      builder: (context, snap) {
        final all = snap.data;
        if (all == null) return const SizedBox.shrink();
        final dua = duaFor(controller.wird.dayAgo(0), all);
        final style =
            quranStyle(context, size: 29, height: 2, color: scheme.onSurface);
        return _Card(
          color: scheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(_side, 14, _side, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.t('Dua of the day'),
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer)),
                const SizedBox(height: 12),
                Text.rich(
                    dua.sura == null
                        ? dhikrSpan(dua.text, style)
                        : TextSpan(text: showInDhikr(dua.text), style: style),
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
