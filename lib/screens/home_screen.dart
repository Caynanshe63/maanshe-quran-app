import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/daily_dua.dart';
import '../data/quran_repository.dart';
import '../l10n.dart';
import '../models/surah.dart';
import '../widgets/finish_wird.dart';
import '../widgets/quran_ink.dart';
import 'adhkar_screen.dart';
import 'reader_common.dart';
import 'search_screen.dart';
import 'wird_goal_sheet.dart';

const _side = 16.0; // margin of the page, and inside a card

/// Home in cards: the ayah where reading goes on, the plan, the week, the
/// adhkar and the dua of the day.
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: Listenable.merge([c, c.wird]),
            builder: (context, _) => _last = !onTop && _last != null
                ? _last!
                : ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      _Header(controller: c),
                      _Now(controller: c),
                      _Card(child: _Second(controller: c)),
                      _Card(child: _Week(controller: c)),
                      if (c.wird.dayAgo(0).weekday == DateTime.friday)
                        _Card(
                          child: _Line(
                            small: context.t('Today is Friday'),
                            title: context.t('Read Surah Al-Kahf'),
                            arabic: c.surah(18).nameAr,
                            onTap: () => openReader(context, c, sura: 18),
                          ),
                        ),
                      const _Card(child: _Adhkar()),
                      if (c.wird.dayAgo(0).weekday != DateTime.friday)
                        _DailyDua(controller: c),
                    ],
                  ),
          ),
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
        color: color ?? (dark ? scheme.surfaceContainer : Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant),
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
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, 6, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Maanshe Quran',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                Text(context.lang.date(c.wird.dayAgo(0)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: muted)),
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
      ),
    );
  }
}

/// "Al-Baqarah 2:24–36".
String _range(AppController c, Ayah from, Ayah to) {
  String place(Ayah a) => '${c.surah(a.sura).nameEn} ${a.sura}:${a.aya}';
  if (from.sura != to.sura) return '${place(from)} – ${place(to)}';
  return from.aya == to.aya ? place(from) : '${place(from)}–${to.aya}';
}

/// The ayah where reading goes on: in today's part while it is open,
/// otherwise the last place read.
class _Now extends StatelessWidget {
  const _Now({required this.controller});
  final AppController controller;

  AppController get c => controller;

  @override
  Widget build(BuildContext context) {
    final w = c.wird;
    final scheme = Theme.of(context).colorScheme;
    final plan = w.isOpen;
    final pos = c.position;

    final String label, title, pages;
    if (plan) {
      label = context
          .t('Today’s plan · {0}', [context.lang.amount(w.unit!, w.count)]);
      title = _range(c, w.from!, w.to!);
      pages = w.from!.page == w.endPage
          ? context.t('page {0}', [w.endPage])
          : context.t('pages {0}–{1}', [w.from!.page, w.endPage]);
    } else {
      label = context.t('Where you stopped');
      title = '${c.surah(pos.sura).nameEn} ${pos.sura}:${pos.aya}';
      pages = context.t('page {0}', [pos.page]);
    }

    Future<void> read() async {
      if (!plan) return openReader(context, c, sura: pos.sura, aya: pos.aya);
      final a = await w.resumeAt();
      if (!context.mounted) return;
      await openReader(context, c, sura: a.sura, aya: a.aya, wird: true);
    }

    final muted = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final ayah =
        quranStyle(context, size: 27, height: 1.95, color: scheme.onSurface);
    return _Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_side, 10, _side, _side),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 36,
              child: Row(
                children: [
                  Expanded(child: Text(label, style: muted)),
                  if (plan)
                    TextButton(
                      style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact),
                      onPressed: () => showWirdGoal(context, c),
                      child: Text(context.t('Change')),
                    ),
                ],
              ),
            ),
            InkWell(
              onTap: read,
              child: FutureBuilder<Ayah?>(
                future: plan
                    ? w.resumeAt()
                    : QuranRepository.instance.ayah(pos.sura, pos.aya),
                // Two lines are kept free until it is read.
                builder: (context, snap) => Container(
                  alignment: Alignment.centerRight,
                  constraints: BoxConstraints(
                      minHeight: snap.data == null ? 2 * 27 * 1.95 : 0),
                  child: Text(
                    snap.data == null ? '' : showWasl(snap.data!.text),
                    key: const Key('ayah'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    style: ayah,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(pages, style: muted),
            if (plan && w.started) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: w.progress,
                minHeight: 3,
                backgroundColor: scheme.primary.withValues(alpha: .18),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: read,
                    child: Text(
                        context.t(plan && !w.started ? 'Read' : 'Continue')),
                  ),
                ),
                if (plan) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => completeWird(context, c),
                      child: Text(context.t('Done')),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the part above does not show itself.
class _Second extends StatelessWidget {
  const _Second({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final w = c.wird;
    if (!w.isSet) {
      return _Line(
        small: context.t('Daily plan'),
        title: context.t('Set my daily plan'),
        onTap: () => showWirdGoal(context, c),
      );
    }
    if (w.isOpen) {
      final pos = c.position;
      final s = c.surah(pos.sura);
      return _Line(
        small: context.t('Last read · page {0}', [pos.page]),
        title: '${s.nameEn} ${pos.sura}:${pos.aya}',
        arabic: s.nameAr,
        onTap: () => openReader(context, c, sura: pos.sura, aya: pos.aya),
      );
    }
    return _Line(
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
      {required this.small,
      required this.title,
      required this.onTap,
      this.arabic,
      this.action});
  final String small, title;
  final String? arabic, action;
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
            else if (action != null)
              Text(action!,
                  style: TextStyle(
                      fontWeight: FontWeight.w500, color: scheme.primary))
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

/// The adhkar of this time of day first.
class _Adhkar extends StatelessWidget {
  const _Adhkar();

  Future<void> _open(BuildContext context, String id) async {
    final group = (await loadAdhkar()).firstWhere((g) => g.id == id);
    if (context.mounted) await openAdhkar(context, group);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final hour = DateTime.now().hour;
    final late = hour >= 13 || hour < 3;
    Widget group(String id, String en, String ar) => IndexLine(
        name: lang.adhkarGroup(id, en),
        arabic: ar,
        onTap: () => _open(context, id));
    final morning = group('morning', 'Morning', 'أذكار الصباح');
    final evening = group('evening', 'Evening', 'أذكار المساء');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _side),
      child: Column(
        children: [
          late ? evening : morning,
          late ? morning : evening,
          IndexLine(
            name: context.t('Tasbih'),
            arabic: 'تسبيح',
            last: true,
            onTap: () => openTasbih(context),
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
        final style = quranStyle(context,
            size: 26, height: 1.95, color: scheme.onSurface);
        return _Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(_side, 14, _side, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.t('Dua of the day'), style: muted),
                const SizedBox(height: 6),
                Text.rich(
                    dua.sura == null
                        ? dhikrSpan(dua.text, style)
                        : TextSpan(text: showWasl(dua.text), style: style),
                    key: const Key('dua'),
                    textDirection: TextDirection.rtl),
                const SizedBox(height: 6),
                Text(
                    dua.sura == null
                        ? context.t('From Hisn al-Muslim')
                        : '${controller.surah(dua.sura!).nameEn} '
                            '${dua.sura}:${dua.aya}',
                    style: muted),
              ],
            ),
          ),
        );
      },
    );
  }
}
