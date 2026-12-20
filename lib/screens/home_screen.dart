import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../data/hadith.dart';
import '../hifz.dart';
import '../l10n.dart';
import '../main.dart';
import '../ramadan.dart';
import '../salah.dart';
import '../widgets/finish_wird.dart';
import '../widgets/prayer_card.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'hadith_screen.dart';
import 'hifz_screen.dart';
import 'history_screen.dart';
import 'reader_common.dart';
import 'salah_screen.dart';
import 'search_screen.dart';
import 'wird_goal_sheet.dart';

const _side = 16.0; // margin of the page, and inside a card

/// Home, kept short: a greeting, one large card with the last place read,
/// then cards in pairs (the plan and the days in a row, prayers and
/// memorising), the prayer times and a dua. What has a tab of its own
/// (Quran, Adhkar) is not repeated here.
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
                        padding: const EdgeInsets.only(top: 4, bottom: 12),
                        children: [
                          _Greeting(controller: c),
                          _LastRead(controller: c),
                          _Pair(
                            first: _Plan(controller: c),
                            second: _Streak(controller: c),
                          ),
                          _Ways(controller: c),
                          _Card(
                              color: strongColor(context),
                              child: const PrayerCard()),
                          if (Ramadan.near(c.wird.dayAgo(0)))
                            _Card(child: _RamadanLine(controller: c)),
                          if (c.isNight && !c.mulkReadTonight)
                            _Card(
                              child: _Line(
                                icon: Icons.bedtime_rounded,
                                small: context.t('Before sleep'),
                                title: context.t('Read Surah Al-Mulk'),
                                arabic: c.surah(67).nameAr,
                                onTap: () {
                                  c.markMulk();
                                  openReader(context, c, sura: 67);
                                },
                              ),
                            ),
                          if (c.wird.dayAgo(0).weekday == DateTime.friday)
                            _Card(
                              child: _Line(
                                icon: Icons.mosque_rounded,
                                small: context.t('Today is Friday'),
                                title: context.t('Read Surah Al-Kahf'),
                                arabic: c.surah(18).nameAr,
                                onTap: () => openReader(context, c, sura: 18),
                              ),
                            ),
                          if (c.wird.dayAgo(0).weekday != DateTime.friday)
                            _DailyDua(controller: c),
                          _DailyHadith(controller: c),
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

/// Two cards side by side, of the same height.
class _Pair extends StatelessWidget {
  const _Pair({required this.first, required this.second});
  final Widget first, second;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(_side, 0, _side, 12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: first),
              const SizedBox(width: 12),
              Expanded(child: second),
            ],
          ),
        ),
      );
}

/// A small round sign at the top of a half card.
class _Badge extends StatelessWidget {
  const _Badge(this.icon, {this.color});
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconBadge(icon, color: color);
}

/// Today's part, or the next one once today is done: a ring with how much
/// is read, the part, and Read and Done.
class _Plan extends StatelessWidget {
  const _Plan({required this.controller});
  final AppController controller;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final w = c.wird;
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    final open = w.isSet && w.isOpen;
    final done = w.isSet && !open;
    final part = !w.isSet ? 0.0 : (open ? w.progress : 1.0);

    final ring = SizedBox.square(
      dimension: 46,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: part,
            strokeWidth: 5,
            strokeCap: StrokeCap.round,
            color: accent(context),
            backgroundColor: scheme.surfaceContainerHighest,
          ),
          Center(
            child: done
                ? Icon(Icons.check_rounded,
                    key: const Key('tick'), size: 26, color: accent(context))
                : Text('${(part * 100).floor()}%',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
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

    return Tile(
      onTap: !w.isSet
          ? () => showWirdGoal(context, c)
          : open
              ? () => _readPlan(context, c)
              : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ring,
            const SizedBox(height: 10),
            Text(small,
                style: done
                    ? TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accent(context))
                    : muted),
            const SizedBox(height: 2),
            Text(title,
                style: const TextStyle(
                    fontSize: 15, height: 1.25, fontWeight: FontWeight.w700)),
            if (pages != null) ...[
              const SizedBox(height: 2),
              Text(pages, style: muted),
            ],
            if (open) ...[
              const Spacer(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 6)),
                        onPressed: () => _readPlan(context, c),
                        child: Text(context.t('Read'))),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('tick'),
                    tooltip: context.t('Done'),
                    style: IconButton.styleFrom(
                        minimumSize: const Size(44, 40),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        backgroundColor: gold,
                        foregroundColor: onGold),
                    onPressed: () => completeWird(context, c),
                    icon: const Icon(Icons.check_rounded, size: 24),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The days in a row the plan was read; opens the history.
class _Streak extends StatelessWidget {
  const _Streak({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.wird;
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      onTap: () => openHistory(context, controller),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Badge(Icons.local_fire_department_rounded,
                color: Color(0xFFE07B39)),
            const SizedBox(height: 10),
            Text(context.t('Day streak'),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            Text('${w.streak}',
                key: const Key('streak'),
                style: const TextStyle(
                    fontSize: 30, height: 1.2, fontWeight: FontWeight.w700)),
            const Spacer(),
            Row(
              children: [
                // the last seven days: filled when the plan was read
                for (var i = 6; i >= 0; i--)
                  Expanded(
                    child: Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: w.doneOn(w.dayAgo(i))
                            ? accent(context)
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ],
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
    final night = c.isNight;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _Card(
        color: strongColor(context),
        child: Stack(
          children: [
            // a large faint moon or sun in the corner
            PositionedDirectional(
              end: -14,
              top: -10,
              child: Icon(
                  night ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                  size: 120,
                  color: gold.withValues(alpha: .13)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(_side + 2, 16, _side, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('Assalamu alaikum'),
                      style: TextStyle(
                          fontSize: 15, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(context.lang.date(c.wird.dayAgo(0)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.calendar_month_rounded,
                            size: 15, color: accent(context)),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                              context.lang.hijriDate(hijri(c.wird.dayAgo(0))),
                              key: const Key('hijri'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: accent(context))),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two cards: today's prayers (the check list) and memorising.
class _Ways extends StatefulWidget {
  const _Ways({required this.controller});
  final AppController controller;

  @override
  State<_Ways> createState() => _WaysState();
}

class _WaysState extends State<_Ways> {
  @override
  void initState() {
    super.initState();
    Hifz.instance.loadOnce();
    Salah.instance.loadOnce();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    Widget way(IconData icon, String name, String note, VoidCallback onTap,
            {Key? key}) =>
        Expanded(
          child: Tile(
            onTap: onTap,
            child: Padding(
              key: key,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Badge(icon),
                  const SizedBox(height: 10),
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(note,
                      maxLines: 2,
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
        listenable: Listenable.merge([Hifz.instance, Salah.instance]),
        builder: (context, _) {
          final today = c.wird.dayAgo(0);
          final due = Hifz.instance.dueOn(today).length;
          final prayed = Salah.instance.prayedOn(today);
          return IntrinsicHeight(
              child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              way(
                  Icons.check_circle_outline,
                  context.t('Prayers'),
                  context.t('{0} of 5 today', [prayed]),
                  () => openSalah(context),
                  key: const Key('wayPrayers')),
              const SizedBox(width: 12),
              way(
                  Icons.event_note_outlined,
                  context.t('Memorising'),
                  due > 0
                      ? context.t('Review today: {0}', [
                          context.t(due == 1 ? '{0} ayah' : '{0} ayat', [due])
                        ])
                      : Hifz.instance.surahs.isEmpty
                          ? context.t('Start memorising')
                          : context.t('Nothing to review today'),
                  () => openHifz(context, c)),
            ],
          ));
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

/// The last place read: one large deep brown card, the surah's name in the
/// middle, how far in the mushaf, and Continue.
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
          padding: const EdgeInsets.fromLTRB(_side + 4, 18, _side + 4, _side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.bookmark_rounded, size: 18, color: gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(context.t('Last read'),
                        style:
                            const TextStyle(fontSize: 14, color: onDeepSoft)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(c.surah(pos.sura).nameAr,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                      fontFamily: arabicUiFont,
                      fontSize: 38,
                      height: 1.4,
                      color: gold)),
              Text('${c.surah(pos.sura).nameEn} · ${pos.sura}:${pos.aya}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: onDeep)),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: pos.page / 604,
                  minHeight: 6,
                  color: gold,
                  backgroundColor: Colors.white.withValues(alpha: .16),
                ),
              ),
              const SizedBox(height: 6),
              Text('${context.t('page {0}', [pos.page])} / 604',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 12, color: onDeepSoft)),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: gold,
                    foregroundColor: onGold),
                onPressed: read,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(context.t('Continue'),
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
      icon: Icons.nights_stay_rounded,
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
      required this.icon,
      this.arabic});
  final IconData icon;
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
            IconBadge(icon),
            const SizedBox(width: 12),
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
                  style: TextStyle(
                      fontFamily: arabicUiFont,
                      fontSize: 24,
                      color: accent(context)))
            else
              Icon(Icons.chevron_right, color: scheme.primary),
          ],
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
                CardHeading(Icons.volunteer_activism_rounded,
                    context.t('Dua of the day')),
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

/// One hadith of HadeethEnc.com, another one each day; opens it, or all.
class _DailyHadith extends StatelessWidget {
  const _DailyHadith({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<Hadith>(
      future: Hadiths.instance.ofDay(controller.wird.dayAgo(0)),
      builder: (context, snap) {
        final h = snap.data;
        if (h == null) return const SizedBox.shrink();
        return _Card(
          child: InkWell(
            key: const Key('dailyHadith'),
            onTap: () => openHadith(context, h),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(_side, 14, _side, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CardHeading(Icons.format_quote_rounded,
                      context.t('Hadith of the day')),
                  const SizedBox(height: 12),
                  if (h.arabic.isNotEmpty) ...[
                    Text(h.arabic,
                        key: const Key('dailyHadithArabic'),
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: arabicUiFont,
                            fontSize: 22,
                            height: 1.85,
                            color: scheme.onSurface)),
                    Divider(
                        height: 22,
                        indent: 40,
                        endIndent: 40,
                        color: gold.withValues(alpha: .35)),
                  ],
                  Text(h.title,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, height: 1.5)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(h.grade,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant)),
                      ),
                      TextButton(
                        onPressed: () => openHadiths(context),
                        child: Text(context.t('All hadith')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
