import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/quran_repository.dart';
import '../data/translation.dart';
import '../hifz.dart';
import '../l10n.dart';
import '../main.dart';
import '../models/surah.dart';
import '../place.dart';
import '../riwaya.dart';
import '../widgets/pill_tabs.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'hifz_lesson.dart';
import 'hifz_review.dart';
import 'reader_common.dart';
import 'surah_picker.dart';

Future<void> openHifz(BuildContext context, AppController c) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.hifz),
        builder: (_) => HifzScreen(controller: c)));

// Every answer is saved at once: after a new version the list is shown.
Future<void> _practise(
        BuildContext context, AppController c, List<(int, int)> ayat) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.hifz),
        builder: (_) => HifzReview(controller: c, ayat: ayat)));

Future<void> _learn(
        BuildContext context, AppController c, List<(int, int)> ayat) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.hifz),
        builder: (_) => HifzLesson(controller: c, ayat: ayat)));

/// What is to be reviewed today, and the surahs that are being memorised.
class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  AppController get c => widget.controller;
  bool _map = false; // the map of the surahs is open

  @override
  void initState() {
    super.initState();
    Hifz.instance.loadOnce();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('Memorising'))),
        body: ListenableBuilder(
          listenable: Listenable.merge([Hifz.instance, c.wird]),
          builder: (context, _) {
            final today = c.wird.dayAgo(0);
            final due = Hifz.instance.dueOn(today);
            final surahs = Hifz.instance.surahs;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 12, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                if (surahs.isEmpty)
                  _Welcome(onStart: () => _choose(context, c))
                else ...[
                  // first what is to be done today
                  if (due.isNotEmpty) ...[
                    _review(context, due),
                    const SizedBox(height: 12),
                  ],
                  _lesson(context, today),
                  const SizedBox(height: 12),
                  _summary(context, surahs),
                  const SizedBox(height: 20),
                  _heading(context, context.t('My surahs'),
                      trailing: TextButton.icon(
                        onPressed: () => _choose(context, c),
                        icon: const Icon(Icons.add, size: 20),
                        label: Text(context.t('Add')),
                      )),
                  for (final MapEntry(key: n, value: s) in surahs.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Tile(
                        key: Key('surah $n'),
                        onTap: () => _choose(context, c, sura: n),
                        child: _SurahLine(
                            number: n,
                            surah: c.surah(n),
                            known: s.known,
                            weak: s.weak,
                            inDays: _daysTo(s.next, today)),
                      ),
                    ),
                  Tile(
                    child: ListTile(
                      key: const Key('map'),
                      leading: const IconBadge(Icons.grid_view_rounded),
                      title: Text(context.t('Surah map')),
                      trailing:
                          Icon(_map ? Icons.expand_less : Icons.expand_more),
                      onTap: () => setState(() => _map = !_map),
                    ),
                  ),
                  if (_map) ...[
                    const SizedBox(height: 10),
                    _SurahMap(
                        controller: c,
                        surahs: surahs,
                        onTap: (n) => _choose(context, c, sura: n)),
                  ],
                ],
              ],
            );
          },
        ),
      );

  static int _daysTo(String day, DateTime today) {
    final d = DateTime.parse(day);
    return DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
  }

  /// A name in capitals over a part of the page, as in the settings.
  Widget _heading(BuildContext context, String title, {Widget? trailing}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 0, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(title.toUpperCase(),
                  style: TextStyle(
                      fontSize: 12.5,
                      letterSpacing: .9,
                      fontWeight: FontWeight.w800,
                      color: accent(context))),
            ),
            if (trailing != null) trailing,
          ],
        ),
      );

  /// How much of the Quran is known: a large ring, and three numbers.
  Widget _summary(BuildContext context,
      Map<int, ({int known, int weak, String next})> surahs) {
    final known = Hifz.instance.known;
    final whole = surahs.entries
        .where((s) => s.value.known == c.surah(s.key).ayahCount)
        .length;
    final weak = surahs.values.fold(0, (n, s) => n + s.weak);
    final part = known / totalAyat;
    Widget chip(String key, int n, String name) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text('$n',
                    key: Key(key),
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: onDeep)),
                const SizedBox(height: 2),
                Text(name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(
                        fontSize: 11.5, height: 1.2, color: onDeepSoft)),
              ],
            ),
          ),
        );
    return Tile(
      color: deepCard(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox.square(
                  dimension: 104,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: part == 0 ? 0 : part.clamp(.02, 1.0),
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        color: gold,
                        backgroundColor: Colors.white.withValues(alpha: .14),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                part >= .1 || part == 0
                                    ? '${(part * 100).floor()}%'
                                    : part < .001
                                        ? '< 0.1%'
                                        : '${(part * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: onDeep)),
                            Text(context.t('of the Quran'),
                                style: const TextStyle(
                                    fontSize: 11, color: onDeepSoft)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t('Your memorising'),
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: gold)),
                      const SizedBox(height: 6),
                      const _Easy(size: 19, centre: false),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                chip('known', known, context.t('ayat known')),
                const SizedBox(width: 8),
                chip('whole', whole, context.t('whole surahs')),
                const SizedBox(width: 8),
                chip('weak', weak, context.t('mistakes left')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The new ayat of today, or that they are done.
  Widget _lesson(BuildContext context, DateTime today) {
    final h = Hifz.instance;
    final scheme = Theme.of(context).colorScheme;
    final next = h.nextLesson(today, (n) => c.surah(n).ayahCount);
    final done = h.learnedOn(today) >= h.daily;
    return Tile(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (done)
                  const _Medal(size: 46)
                else
                  const IconBadge(Icons.menu_book_rounded, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t('Today’s new lesson'),
                          style: TextStyle(
                              fontSize: 13, color: scheme.onSurfaceVariant)),
                      Text(
                          done
                              ? context.t('Done for today')
                              : next.isEmpty
                                  ? context.t('You know the whole Quran')
                                  : '${c.surah(next.first.$1).nameEn} '
                                      '${next.first.$2}–${next.last.$2}',
                          key: const Key('lesson'),
                          style: const TextStyle(
                              fontSize: 18,
                              height: 1.3,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('daily'),
                onPressed: _chooseDaily,
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(context.t('New ayat each day: {0}', [h.daily])),
              ),
            ),
            if (!done && next.isNotEmpty) ...[
              const SizedBox(height: 6),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    backgroundColor: gold,
                    foregroundColor: onGold),
                onPressed: () => _learn(context, c, next),
                icon: const Icon(Icons.play_arrow_rounded, size: 26),
                label: Text(context.t('Start the lesson'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _chooseDaily() async {
    final n = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('How many new ayat each day?')),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in const [1, 2, 3, 5, 7, 10, 15, 20])
              ChoiceChip(
                label: Text('$n', style: const TextStyle(fontSize: 18)),
                selected: Hifz.instance.daily == n,
                onSelected: (_) => Navigator.pop(context, n),
              ),
          ],
        ),
      ),
    );
    if (n != null) await Hifz.instance.setDaily(n);
  }

  /// What is to be said today.
  Widget _review(BuildContext context, List<(int, int)> due) {
    final scheme = Theme.of(context).colorScheme;
    final names = {for (final a in due) a.$1}.map((n) => c.surah(n).nameEn);
    return Tile(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const IconBadge(Icons.replay_rounded, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t('Today’s review'),
                          style: TextStyle(
                              fontSize: 13, color: scheme.onSurfaceVariant)),
                      Text(_count(context, due.length),
                          key: const Key('due'),
                          style: const TextStyle(
                              fontSize: 24,
                              height: 1.2,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final n in names)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: strongColor(context),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(n,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: accent(context))),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  backgroundColor: gold,
                  foregroundColor: onGold),
              onPressed: () => _practise(context, c, due),
              icon: const Icon(Icons.play_arrow_rounded, size: 26),
              label: Text(context.t('Start the review'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

String _count(BuildContext context, int n) =>
    context.t(n == 1 ? '{0} ayah' : '{0} ayat', [n]);

/// A gold circle with a check mark.
class _Medal extends StatelessWidget {
  const _Medal({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: gold, shape: BoxShape.circle),
        child: Icon(Icons.check_rounded, size: size * .66, color: onGold),
      );
}

/// All 114 surahs as small squares: the more of a surah is known, the
/// stronger its colour; a whole one is gold. A square opens its surah.
class _SurahMap extends StatelessWidget {
  const _SurahMap(
      {required this.controller, required this.surahs, required this.onTap});
  final AppController controller;
  final Map<int, ({int known, int weak, String next})> surahs;
  final void Function(int sura) onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget legend(Color color, String name) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 5),
            Text(name,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          ],
        );
    return Tile(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(builder: (context, box) {
              const perRow = 12, gap = 4.0;
              final size = (box.maxWidth - gap * (perRow - 1)) / perRow;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var n = 1; n <= 114; n++)
                    _square(context, n, size),
                ],
              );
            }),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                legend(strongColor(context), context.t('Not started')),
                legend(accent(context).withValues(alpha: .5),
                    context.t('Memorising')),
                legend(gold, context.t('Whole')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _square(BuildContext context, int n, double size) {
    final s = surahs[n];
    final all = controller.surah(n).ayahCount;
    final part = s == null ? 0.0 : s.known / all;
    final whole = part >= 1;
    final color = s == null
        ? strongColor(context)
        : whole
            ? gold
            : accent(context).withValues(alpha: .25 + .6 * part);
    return Tooltip(
      message: '${controller.surah(n).nameEn} · ${s?.known ?? 0}/$all',
      child: InkWell(
        key: Key('map $n'),
        borderRadius: BorderRadius.circular(6),
        onTap: () => onTap(n),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text('$n',
              style: TextStyle(
                  fontSize: size * .34,
                  fontWeight: FontWeight.w700,
                  color: s == null
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : whole
                          ? onGold
                          : Colors.white)),
        ),
      ),
    );
  }
}

/// Al-Qamar 54:17, "We have made the Quran easy to remember", from the
/// Ad-Duri text of the app and its Somali translation (not written here).
class _Easy extends StatelessWidget {
  const _Easy({required this.size, required this.centre});
  final double size;
  final bool centre;

  static final _ayah = QuranRepository.instance.ayah(54, 17);
  static final _meaning = Translation.instance.surah(Riwaya.doori, 54);

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Future.wait([_ayah, _meaning]),
        builder: (context, snap) {
          final ayah = snap.data?[0] as Ayah?;
          final meaning =
              (snap.data?[1] as Map<int, List<Meaning>>?)?[17]?.firstOrNull;
          if (ayah == null) return SizedBox(height: size * 1.7);
          final align = centre ? TextAlign.center : TextAlign.start;
          return Column(
            crossAxisAlignment:
                centre ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              Text.rich(
                  quranSpan(
                      Riwaya.doori.show(ayah.text),
                      quranStyle(context,
                          size: size,
                          height: 1.7,
                          color: const Color(0xFFF0D3A8)),
                      gold),
                  key: const Key('easyAyah'),
                  textAlign: centre ? TextAlign.center : TextAlign.right,
                  textDirection: TextDirection.rtl),
              if (meaning != null)
                Text(meaning.text,
                    textAlign: align,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: centre ? 13 : 12,
                        height: 1.35,
                        color: onDeepSoft)),
            ],
          );
        },
      );
}

/// Before anything is memorised: how it goes, in three steps.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget step(int n, IconData icon, String title, String text,
            {bool last = false}) =>
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 30,
                child: Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: deepCard(context), shape: BoxShape.circle),
                      child: Text('$n',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: onDeep)),
                    ),
                    Expanded(
                      child: last
                          ? const SizedBox()
                          : Container(width: 2, color: strongColor(context)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Tile(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconBadge(icon),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(text,
                                  style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: scheme.onSurfaceVariant)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Tile(
          color: deepCard(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
            child: Column(
              children: [
                const _Easy(size: 26, centre: true),
                const SizedBox(height: 14),
                Text(context.t('Start your memorising'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: onDeep)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        step(1, Icons.touch_app_outlined, context.t('Choose'),
            context.t('A surah, some ayat of it, or a page.')),
        step(
            2,
            Icons.school_outlined,
            context.t('Learn it in four steps'),
            context.t(
                'Read it, fill in the missing words, say it by heart, then join it to the ones before.')),
        step(
            3,
            Icons.event_repeat_outlined,
            context.t('Come back'),
            context.t(
                'What you know returns less often, a mistake returns the same day.'),
            last: true),
        const SizedBox(height: 6),
        FilledButton.icon(
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 54),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              backgroundColor: gold,
              foregroundColor: onGold),
          onPressed: onStart,
          icon: const Icon(Icons.add_rounded),
          label: Text(context.t('Memorise a surah or a page'),
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _SurahLine extends StatelessWidget {
  const _SurahLine(
      {required this.number,
      required this.surah,
      required this.known,
      required this.weak,
      required this.inDays});
  final int number;
  final Surah surah;
  final int known, weak, inDays;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final part = known / surah.ayahCount;
    final whole = part >= 1;
    final when = inDays <= 0
        ? context.t('Today')
        : inDays == 1
            ? context.t('Tomorrow')
            : context.t('in {0} days', [inDays]);
    Widget pill(IconData icon, String text, {bool strong = false}) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: strong ? accent(context) : strongColor(context),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 13, color: strong ? scheme.surface : accent(context)),
              const SizedBox(width: 4),
              Text(text,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: strong ? scheme.surface : accent(context))),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              NumberBox('$number', done: whole),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(surah.nameEn,
                        style: const TextStyle(
                            fontSize: 16.5, fontWeight: FontWeight.w700)),
                    Text(context.t('{0} of {1} ayat', [known, surah.ayahCount]),
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(surah.nameAr,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: arabicUiFont,
                      fontSize: 24,
                      color: accent(context))),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: part,
              minHeight: 7,
              color: whole ? gold : accent(context),
              backgroundColor: strongColor(context),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              pill(Icons.event_repeat_rounded, context.t('Review: {0}', [when]),
                  strong: inDays <= 0),
              if (weak > 0)
                pill(Icons.error_outline_rounded,
                    context.t('{0} with mistakes', [weak])),
            ],
          ),
        ],
      ),
    );
  }
}

typedef _Chosen = ({List<(int, int)> ayat, bool learn});

/// Which ayat: a part of a surah, or a page of the mushaf.
Future<void> _choose(BuildContext context, AppController c,
    {int? sura}) async {
  final chosen = await showModalBottomSheet<_Chosen>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _ChooseSheet(controller: c, sura: sura),
  );
  if (chosen == null || !context.mounted) return;
  final (:ayat, :learn) = chosen;
  if (learn) {
    await Hifz.instance.setSura(ayat.first.$1);
    if (context.mounted) await _learn(context, c, ayat);
  } else {
    await _practise(context, c, ayat);
  }
}

class _ChooseSheet extends StatefulWidget {
  const _ChooseSheet({required this.controller, this.sura});
  final AppController controller;
  final int? sura;

  @override
  State<_ChooseSheet> createState() => _ChooseSheetState();
}

class _ChooseSheetState extends State<_ChooseSheet> {
  AppController get c => widget.controller;
  bool _byPage = false;
  late int _sura, _from, _to;
  late int _page = c.position.page;
  List<(int, int)> _ayat = const []; // the chosen ones

  @override
  void initState() {
    super.initState();
    // the surah that is being learned, not the one being read
    _setSura(widget.sura ??
        (Hifz.instance.surahs.isEmpty
            ? c.position.sura
            : Hifz.instance.nextSura((n) => c.surah(n).ayahCount) ?? 1));
  }

  /// Goes on after what is on the list already, with the ayat of a day.
  void _setSura(int n) {
    final count = c.surah(n).ayahCount;
    var first = 1;
    while (first <= count && Hifz.instance.of(n, first) != null) {
      first++;
    }
    _sura = n;
    _from = first > count ? 1 : first;
    _to = first > count ? count : Hifz.instance.lessonEnd(_from, count);
    _fill();
  }

  Future<void> _fill() async {
    if (!_byPage) {
      setState(() => _ayat = [for (var a = _from; a <= _to; a++) (_sura, a)]);
      return;
    }
    final page = _page;
    final all = await QuranRepository.instance.ayahsOnPage(page);
    if (!mounted || !_byPage || page != _page) return;
    // An ayah belongs to the page on which it begins.
    final own = all.where((a) => a.page == page).toList();
    setState(() =>
        _ayat = [for (final a in own.isEmpty ? all : own) (a.sura, a.aya)]);
  }

  Future<void> _ask(String title, int initial, int low, int high,
      void Function(int) set) async {
    final n = await askNumber(context,
        title: title, initial: initial, min: low, max: high);
    if (n == null || n < low || n > high || !mounted) return;
    set(n);
    _fill();
  }

  Future<void> _known() async {
    final messenger = ScaffoldMessenger.of(context);
    final said = context.t('Added to what you know');
    final undo = context.t('Undo');
    final fresh = await Hifz.instance.addKnown(_ayat, c.wird.dayAgo(0));
    if (!mounted) return;
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(said),
        persist: false,
        action: SnackBarAction(
            label: undo,
            onPressed: () =>
                Hifz.instance.put({for (final a in fresh) a: null})),
      ));
  }

  Future<void> _remove(List<(int, int)> listed) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('Take off the list?')),
        content: Text(
            context.t('What you marked in {0} is removed.',
                [_count(context, listed.length)])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.t('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.t('Delete'))),
        ],
      ),
    );
    if (sure != true) return;
    await Hifz.instance.put({for (final a in listed) a: null});
    if (mounted) Navigator.pop(context);
  }

  /// A field with its name above the chosen value.
  Widget _field(String name, String value, VoidCallback onTap,
      {String? arabic}) {
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: TextStyle(
                          fontSize: 14, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (arabic != null)
              Text(arabic,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 23, color: scheme.primary)),
            const SizedBox(width: 8),
            Icon(Icons.expand_more, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = c.surah(_sura).ayahCount;
    final listed = [
      for (final a in _ayat)
        if (Hifz.instance.of(a.$1, a.$2) != null) a,
    ];
    final fresh = [
      for (final a in _ayat)
        if (!listed.contains(a)) a,
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 16 + MediaQuery.viewPaddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PillTabs(
            names: [context.t('Surah'), context.t('Page')],
            selected: _byPage ? 1 : 0,
            onSelected: (i) {
              setState(() => _byPage = i == 1);
              _fill();
            },
          ),
          const SizedBox(height: 12),
          if (_byPage)
            _field(
                context.t('Page'),
                '$_page',
                () => _ask(context.t('Go to page'), _page, 1, totalPages,
                    (n) => _page = n))
          else ...[
            _field(context.t('Surah'), c.surah(_sura).nameEn, () async {
              final n = await pickSurah(context, c);
              if (n != null && mounted) _setSura(n);
            }, arabic: c.surah(_sura).nameAr),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _field(
                      context.t('From ayah'),
                      '$_from',
                      () =>
                          _ask(context.t('From ayah'), _from, 1, count, (n) {
                            _from = n;
                            if (_to < n) _to = Hifz.instance.lessonEnd(n, count);
                          })),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                      context.t('To ayah'),
                      '$_to',
                      () => _ask(context.t('To ayah'), _to, _from, count,
                          (n) => _to = n)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (fresh.isNotEmpty) ...[
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
              onPressed: () =>
                  Navigator.pop(context, (ayat: fresh, learn: true)),
              child: Text(
                  '${context.t('Start the lesson')} · ${_count(context, fresh.length)}',
                  style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
            onPressed: _ayat.isEmpty
                ? null
                : () => Navigator.pop(context, (ayat: _ayat, learn: false)),
            child: Text(context.t('Say it by heart'),
                style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(height: 4),
          if (listed.length < _ayat.length)
            TextButton(
              onPressed: _known,
              child: Text(context.t('I know them already')),
            ),
          if (listed.isNotEmpty)
            TextButton(
              onPressed: () => _remove(listed),
              child: Text(context.t('Take off the list')),
            ),
        ],
      ),
    );
  }
}
