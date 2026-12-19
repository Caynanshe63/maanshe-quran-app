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
import 'qibla_screen.dart';
import 'history_screen.dart';
import 'reader_common.dart';
import 'salah_screen.dart';
import 'search_screen.dart';
import 'wird_goal_sheet.dart';

const _side = 16.0; // margin of the page, and inside a card

/// Home: a greeting, the last place read, the plan, four ways in, the prayer
/// times, what is done today, the week and a dua.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller, this.onTab});
  final AppController controller;

  /// Opens a main section (1 Quran, 2 Adhkar).
  final ValueChanged<int>? onTab;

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
                        padding: const EdgeInsets.only(top: 4, bottom: 12),
                        children: [
                          _Greeting(controller: c),
                          _LastRead(controller: c),
                          _Plan(controller: c),
                          _Ways(controller: c, onTab: widget.onTab),
                          _Card(
                              color: strongColor(context),
                              child: const PrayerCard()),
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
                          _Card(
                              child: InkWell(
                                  onTap: () => openHistory(context, c),
                                  child: _Week(controller: c))),
                          _Card(child: _Today(controller: c)),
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
          padding: const EdgeInsets.fromLTRB(_side, 6, 6, 6),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.menu_book_rounded,
                    size: 20, color: accent(context)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Maanshe Quran',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 20,
                        color: onBar(context),
                        fontWeight: FontWeight.w700)),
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

/// Today's part, or the next one once today is done: a ring with how much
/// is read, the days in a row, and Read and Done.
class _Plan extends StatelessWidget {
  const _Plan({required this.controller});
  final AppController controller;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final w = c.wird;
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final muted = TextStyle(fontSize: 13, color: scheme.onSurfaceVariant);
    final open = w.isSet && w.isOpen;
    final done = w.isSet && !open;
    final part = !w.isSet ? 0.0 : (open ? w.progress : 1.0);

    final ring = SizedBox.square(
      dimension: 60,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: part,
            strokeWidth: 6,
            strokeCap: StrokeCap.round,
            color: done ? gold : (dark ? gold : brandGreen),
            backgroundColor: scheme.surfaceContainerHighest,
          ),
          Center(
            child: done
                ? Icon(Icons.check_rounded,
                    key: const Key('tick'), size: 32, color: accent(context))
                : Text('${(part * 100).floor()}%',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    final String small, title;
    String? pages;
    if (!w.isSet) {
      small = context.t('Daily plan');
      title = context.t('Set my daily plan');
    } else {
      final amount = context.lang.amount(w.unit!, w.count);
      small = done
          ? context.t('Today is done')
          : context.t('Today’s plan · {0}', [amount]);
      title = ayahRange(c, w.from!, w.to!);
      pages = [
        if (done) context.t('Next plan · {0}', [amount]),
        w.from!.page == w.endPage
            ? context.t('page {0}', [w.endPage])
            : context.t('pages {0}–{1}', [w.from!.page, w.endPage]),
      ].join(' · ');
    }

    final streak = InkWell(
      onTap: () => openHistory(context, c),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          children: [
            const Icon(Icons.local_fire_department_rounded,
                color: Color(0xFFE8833A), size: 26),
            const SizedBox(height: 2),
            Text(context.lang.days(w.streak),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );

    return _Card(
      child: InkWell(
        onTap: w.isSet ? null : () => showWirdGoal(context, c),
        child: Padding(
          padding: const EdgeInsets.all(_side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ring,
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(small,
                            style: done
                                ? TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: accent(context))
                                : muted),
                        const SizedBox(height: 2),
                        Text(title,
                            style: TextStyle(
                                fontSize: open ? 18 : 16,
                                height: 1.25,
                                fontWeight: FontWeight.w700)),
                        if (pages != null) ...[
                          const SizedBox(height: 2),
                          Text(pages, style: muted),
                        ],
                      ],
                    ),
                  ),
                  Container(
                      width: 1,
                      height: 44,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      color: scheme.outlineVariant),
                  streak,
                ],
              ),
              if (open) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48)),
                          onPressed: () => _readPlan(context, c),
                          child: Text(context.t('Read'))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('tick'),
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            backgroundColor: gold,
                            foregroundColor: onGold),
                        onPressed: () => completeWird(context, c),
                        icon: const Icon(Icons.check_rounded, size: 26),
                        label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(context.t('Done'))),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Assalaamu calaykum" and today's dates.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side + 4, 14, _side, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('Assalamu alaikum'),
              style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text(context.lang.date(c.wird.dayAgo(0)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          Text(context.lang.hijriDate(hijri(c.wird.dayAgo(0))),
              key: const Key('hijri'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, color: accent(context))),
        ],
      ),
    );
  }
}

/// Quran, Adhkar, Memorising and Qibla: four cards, two a row.
class _Ways extends StatefulWidget {
  const _Ways({required this.controller, this.onTab});
  final AppController controller;
  final ValueChanged<int>? onTab;

  @override
  State<_Ways> createState() => _WaysState();
}

class _WaysState extends State<_Ways> {
  @override
  void initState() {
    super.initState();
    Hifz.instance.loadOnce();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    Widget way(IconData icon, String name, String? note, VoidCallback onTap,
            {Key? key}) =>
        Expanded(
          child: Tile(
            onTap: onTap,
            child: Padding(
              key: key,
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 24, color: accent(context)),
                  ),
                  const SizedBox(height: 10),
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(note ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, 0, _side, 12),
      child: ListenableBuilder(
        listenable: Hifz.instance,
        builder: (context, _) {
          final due = Hifz.instance.dueOn(c.wird.dayAgo(0)).length;
          return Column(
            children: [
              Row(
                children: [
                  way(Icons.menu_book_rounded, context.t('Quran'),
                      context.t('Ad-Duri · Hafs'), () => widget.onTab?.call(1),
                      key: const Key('wayQuran')),
                  const SizedBox(width: 12),
                  way(Icons.nights_stay_outlined, context.t('Adhkar'),
                      context.t('Morning and evening'),
                      () => widget.onTab?.call(2)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  way(
                      Icons.event_note_outlined,
                      context.t('Memorising'),
                      due > 0
                          ? context.t('Review today: {0}', [
                              context.t(due == 1 ? '{0} ayah' : '{0} ayat',
                                  [due])
                            ])
                          : Hifz.instance.surahs.isEmpty
                              ? context.t('Start memorising')
                              : context.t('Nothing to review today'),
                      () => openHifz(context, c)),
                  const SizedBox(width: 12),
                  way(Icons.explore_outlined, context.t('Qibla'),
                      context.t('Direction of the Kaaba'),
                      () => openQibla(context)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _readPlan(BuildContext context, AppController c) async {
  final a = await c.wird.resumeAt();
  if (!context.mounted) return;
  await openReader(context, c, sura: a.sura, aya: a.aya, wird: true);
}

/// The last place read: a green card, how far in the mushaf, and Continue.
class _LastRead extends StatelessWidget {
  const _LastRead({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller, pos = controller.position;
    void read() => openReader(context, c, sura: pos.sura, aya: pos.aya);
    return _Card(
      color: deepCard(context),
      child: InkWell(
        onTap: read,
        child: Padding(
          padding: const EdgeInsets.all(_side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(context.t('Last read'),
                        style:
                            const TextStyle(fontSize: 14, color: onDeepSoft)),
                  ),
                  Text(context.t('page {0}', [pos.page]),
                      style: const TextStyle(fontSize: 13, color: onDeepSoft)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                        '${c.surah(pos.sura).nameEn} ${pos.sura}:${pos.aya}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: onDeep)),
                  ),
                  Text(c.surah(pos.sura).nameAr,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: arabicUiFont,
                          fontSize: 21,
                          color: gold)),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: pos.page / 604,
                  minHeight: 5,
                  color: gold,
                  backgroundColor: Colors.white.withValues(alpha: .18),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    backgroundColor: gold,
                    foregroundColor: onGold),
                onPressed: read,
                child: Text(context.t('Continue'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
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
