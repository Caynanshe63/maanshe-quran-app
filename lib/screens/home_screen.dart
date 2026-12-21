import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../data/hadith.dart';
import '../hifz.dart';
import '../l10n.dart';
import '../main.dart';
import '../prayer_place.dart';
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

/// Home, kept short: a greeting, the prayer times, one large card with the
/// last place read, one card with today's plan, the days in a row and
/// memorising, and a dua and a hadith. What has a tab of its own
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
                        padding: const EdgeInsets.only(top: 2, bottom: 12),
                        children: [
                          _Greeting(controller: c),
                          _Card(
                              color: strongColor(context),
                              child: const PrayerCard()),
                          _LastRead(controller: c),
                          _Today(controller: c),
                          if (Ramadan.near(c.wird.dayAgo(0)))
                            _Card(
                                color: _night(context),
                                child: _RamadanLine(controller: c)),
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

/// The very dark card of Ramadan.
Color _night(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF2E2419)
        : const Color(0xFF2B2219);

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

/// A button of the top bar: an icon in a soft rounded square.
class _SquareButton extends StatelessWidget {
  const _SquareButton(
      {required this.icon, required this.tooltip, required this.onPressed});
  final Widget icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 8),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: icon,
          color: onBar(context),
          style: IconButton.styleFrom(
            fixedSize: const Size(44, 44),
            backgroundColor: strongColor(context),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Material(
      color: barColor(Theme.of(context).brightness),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_side, 10, _side, 8),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: deepCard(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.menu_book_outlined,
                    size: 23, color: onDeep),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Maanshe Quran',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 19,
                        height: 1.15,
                        color: onBar(context),
                        fontWeight: FontWeight.w800)),
              ),
              _SquareButton(
                tooltip: context.t('Language'),
                icon: const Icon(Icons.language, size: 22),
                onPressed: () => c.setLang(
                    context.lang == AppLang.so ? AppLang.en : AppLang.so),
              ),
              _SquareButton(
                tooltip: context.t('Dark mode'),
                icon: ValueListenableBuilder<bool>(
                  valueListenable: c.dark,
                  builder: (_, d, __) => Icon(
                      d ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                      size: 22),
                ),
                onPressed: c.toggleDark,
              ),
              _SquareButton(
                tooltip: context.t('Search the Quran'),
                icon: const Icon(Icons.search, size: 22),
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

/// "Assalaamu calaykum", today's date, and the Hijri date beside it.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, 12, _side, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('Assalamu alaikum'),
                    style: TextStyle(
                        fontSize: 15, color: scheme.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(context.lang.date(c.wird.dayAgo(0)),
                    maxLines: 2,
                    style: const TextStyle(
                        fontSize: 26,
                        height: 1.15,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: strongColor(context),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.nightlight_outlined,
                    size: 16, color: accent(context)),
                const SizedBox(width: 6),
                Text(context.lang.hijriDate(hijri(c.wird.dayAgo(0))),
                    key: const Key('hijri'),
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: accent(context))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The last place read: a deep brown card, the surah's name under an arch,
/// how far in the mushaf, and Continue.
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
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.bookmark_border_rounded,
                      size: 18, color: gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(context.t('Last read'),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: gold)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // the name under an arch, as the door of a mosque
              Center(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 200),
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .16),
                    border: Border.all(color: gold.withValues(alpha: .25)),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(140), bottom: Radius.circular(18)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(c.surah(pos.sura).nameAr,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                              fontFamily: arabicUiFont,
                              fontSize: 36,
                              height: 1.3,
                              color: Color(0xFFF0D3A8))),
                      const SizedBox(height: 4),
                      Text('${c.surah(pos.sura).nameEn} · ${pos.sura}:${pos.aya}',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: onDeep)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: pos.page / 604,
                        minHeight: 6,
                        color: onDeep,
                        backgroundColor: Colors.white.withValues(alpha: .18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('${context.t('page {0}', [pos.page])} / 604',
                      style: const TextStyle(fontSize: 13, color: onDeepSoft)),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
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

/// The days in a row the plan was read, and this week from Sunday as rounds
/// with their initials, today ringed; opens the history. A part of the card
/// of today.
class _Streak extends StatelessWidget {
  const _Streak({required this.controller});
  final AppController controller;

  /// Initials of the days, Sunday first.
  static const _so = ['A', 'I', 'S', 'A', 'K', 'J', 'S'];
  static const _en = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final w = controller.wird;
    final scheme = Theme.of(context).colorScheme;
    final letters = context.lang == AppLang.so ? _so : _en;
    // how many days this week has had before today (Sunday: none)
    final past = w.dayAgo(0).weekday % 7;
    return InkWell(
        onTap: () => openHistory(context, controller),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_side + 2, 12, _side + 2, 14),
          child: Column(
            children: [
              Row(
                children: [
                  const IconBadge(Icons.local_fire_department_outlined,
                      size: 46),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(context.t('Day streak'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  Text('${w.streak}',
                      key: const Key('streak'),
                      style: const TextStyle(
                          fontSize: 26,
                          height: 1.1,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: Builder(builder: (context) {
                        // days ago; below 0 a day still to come
                        final i = past - d;
                        final done = i >= 0 && w.doneOn(w.dayAgo(i));
                        return Column(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done
                                    ? accent(context)
                                    : i == 0
                                        ? Colors.transparent
                                        : strongColor(context),
                                border: i == 0 && !done
                                    ? Border.all(
                                        color: accent(context), width: 2)
                                    : null,
                              ),
                              child: done
                                  ? Icon(Icons.check_rounded,
                                      size: 18, color: scheme.surface)
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            Text(letters[d],
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: i == 0
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: i == 0
                                        ? scheme.onSurface
                                        : scheme.onSurfaceVariant)),
                          ],
                        );
                      }),
                    ),
                ],
              ),
            ],
          ),
        ),
    );
  }
}

/// One card of today: the plan with the days in a row, and memorising. The
/// prayers are in the card of the prayer times; until a city is chosen, here.
class _Today extends StatefulWidget {
  const _Today({required this.controller});
  final AppController controller;

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> {
  @override
  void initState() {
    super.initState();
    Hifz.instance.loadOnce();
    Salah.instance.loadOnce();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final divider = Divider(
        height: 1,
        thickness: 1,
        color:
            Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .6));
    return _Card(
      child: ListenableBuilder(
        listenable: Listenable.merge(
            [Hifz.instance, Salah.instance, PrayerPlace.instance]),
        builder: (context, _) {
          final today = c.wird.dayAgo(0);
          final due = Hifz.instance.dueOn(today).length;
          return Column(
            children: [
              _PlanRow(controller: c),
              divider,
              _Streak(controller: c),
              divider,
              if (PrayerPlace.instance.city == null) ...[
              _Row(
                key: const Key('wayPrayers'),
                leading: const IconBadge(Icons.check_circle_outline, size: 46),
                title: context.t('Prayers'),
                note: context
                    .t('{0} of 5 today', [Salah.instance.prayedOn(today)]),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final p in fivePrayers)
                      Container(
                        width: 11,
                        height: 11,
                        margin: const EdgeInsets.only(left: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Salah.instance.prayed(today, p)
                              ? accent(context)
                              : null,
                          border: Border.all(
                              color: accent(context).withValues(alpha: .6),
                              width: 1.3),
                        ),
                      ),
                  ],
                ),
                onTap: () => openSalah(context),
              ),
              divider,
              ],
              _Row(
                leading: const IconBadge(Icons.event_note_outlined, size: 46),
                title: context.t('Memorising'),
                note: due > 0
                    ? context.t('Review today: {0}', [
                        context.t(due == 1 ? '{0} ayah' : '{0} ayat', [due])
                      ])
                    : Hifz.instance.surahs.isEmpty
                        ? context.t('Start memorising')
                        : context.t('Nothing to review today'),
                onTap: () => openHifz(context, c),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A row of the card of today: a sign, a name and a note, and a chevron.
class _Row extends StatelessWidget {
  const _Row(
      {super.key,
      required this.leading,
      required this.title,
      required this.note,
      required this.onTap,
      this.small,
      this.trailing,
      this.below});
  final Widget leading;
  final String title, note;
  final String? small;
  final Widget? trailing, below;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_side + 2, 14, 14, 14),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (small != null)
                    Text(small!,
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16,
                          height: 1.3,
                          fontWeight: FontWeight.w700)),
                  if (note.isNotEmpty)
                    Text(note,
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                  if (below != null) ...[const SizedBox(height: 10), below!],
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : Icon(Icons.chevron_right,
                        color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Today's part, or the next one once today is done: a ring with how much
/// is read, the part, and Read and Done.
class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.controller});
  final AppController controller;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final w = c.wird;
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
            strokeWidth: 4.5,
            strokeCap: StrokeCap.round,
            color: accent(context),
            backgroundColor: strongColor(context),
          ),
          Center(
            child: done
                ? Icon(Icons.check_rounded,
                    key: const Key('tick'), size: 26, color: accent(context))
                : Text('${(part * 100).floor()}%',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    final String small, title;
    var note = '';
    if (!w.isSet) {
      small = context.t('Daily plan');
      title = context.t('Set my daily plan');
    } else {
      final amount = context.lang.amount(w.unit!, w.count);
      small = done
          ? context.t('Today is done')
          : context.t('Today’s plan · {0}', [amount]);
      title = ayahRange(c, w.from!, w.to!);
      note = [
        if (done) context.t('Next plan · {0}', [amount]),
        w.from!.page == w.endPage
            ? context.t('page {0}', [w.endPage])
            : context.t('pages {0}–{1}', [w.from!.page, w.endPage]),
      ].join(' · ');
    }

    return _Row(
      leading: ring,
      small: small,
      title: title,
      note: note,
      onTap: !w.isSet
          ? () => showWirdGoal(context, c)
          : open
              ? () => _readPlan(context, c)
              : null,
      trailing: open ? const SizedBox.shrink() : null,
      below: !open
          ? null
          : Row(
              children: [
                OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14)),
                    onPressed: () => _readPlan(context, c),
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: Text(context.t('Read'))),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const Key('tick'),
                  tooltip: context.t('Done'),
                  style: IconButton.styleFrom(
                      minimumSize: const Size(44, 38),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      backgroundColor: gold,
                      foregroundColor: onGold),
                  onPressed: () => completeWird(context, c),
                  icon: const Icon(Icons.check_rounded, size: 22),
                ),
              ],
            ),
    );
  }
}

Future<void> _readPlan(BuildContext context, AppController c) async {
  final a = await c.wird.resumeAt();
  if (!context.mounted) return;
  await openReader(context, c, sura: a.sura, aya: a.aya, wird: true);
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
      dark: true,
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
      this.icon,
      this.dark = false,
      this.arabic});
  final IconData? icon;
  final String small, title;
  final String? arabic;
  final VoidCallback onTap;

  /// On the very dark card: light letters.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: _side + 2, vertical: 18),
        child: Row(
          children: [
            if (icon != null) ...[IconBadge(icon!), const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(small,
                      style: TextStyle(
                          fontSize: 14,
                          color: dark ? onDeepSoft : scheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(title,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: dark ? onDeep : null)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (arabic != null)
              Text(arabic!,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: arabicUiFont,
                      fontSize: dark ? 32 : 24,
                      color: dark ? gold : accent(context)))
            else
              Icon(Icons.chevron_right, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

/// A name in the middle of a card, between two short golden lines.
class _CentredHeading extends StatelessWidget {
  const _CentredHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final line =
        Container(width: 56, height: 1.2, color: gold.withValues(alpha: .7));
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        line,
        const SizedBox(width: 12),
        Flexible(
          child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: accent(context))),
        ),
        const SizedBox(width: 12),
        line,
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(_side, 18, _side, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CentredHeading(context.t('Dua of the day')),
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
              padding: const EdgeInsets.fromLTRB(_side + 2, 18, _side + 2, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.format_quote_rounded,
                          size: 22, color: accent(context)),
                      const SizedBox(width: 8),
                      Text(context.t('Hadith of the day'),
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: accent(context))),
                    ],
                  ),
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
                    const SizedBox(height: 10),
                  ],
                  Text(h.title,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, height: 1.6)),
                  const SizedBox(height: 10),
                  Divider(height: 1, color: scheme.outlineVariant),
                  Row(
                    children: [
                      Expanded(
                        child: Text(h.grade,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant)),
                      ),
                      TextButton(
                        onPressed: () => openHadiths(context),
                        child: Text(context.t('All hadith'),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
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
