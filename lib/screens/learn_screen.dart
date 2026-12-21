import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../l10n.dart';
import '../learn.dart';
import '../learn_progress.dart';
import '../main.dart';
import '../widgets/quran_ink.dart';
import '../widgets/tile.dart';
import 'reader_common.dart';

Future<void> openLearn(BuildContext context, AppController c) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => LearnScreen(controller: c)));

/// Arabic of the lessons, which is not Quran text.
TextStyle _arabic(double size, Color color) => TextStyle(
    fontFamily: arabicUiFont, fontSize: size, height: 1.5, color: color);

/// Text with the Arabic in it larger, in the Arabic font, so that a mark
/// such as بَ can be seen.
Widget _explained(String text, Color arabic) {
  final spans = <TextSpan>[];
  text.splitMapJoin(RegExp('[\u0600-\u06FF]+'),
      onMatch: (m) {
        spans.add(TextSpan(
            text: m[0], style: _arabic(26, arabic).copyWith(height: 1.2)));
        return '';
      },
      onNonMatch: (s) {
        spans.add(TextSpan(text: s));
        return '';
      });
  return Text.rich(TextSpan(children: spans),
      style: const TextStyle(fontSize: 16, height: 1.5));
}

class _Lesson {
  const _Lesson(this.title, this.subtitle, this.icon);
  final String title, subtitle, icon;
}

const _lessons = [
  _Lesson('The letters', '28 letters and their shapes', 'ب'),
  _Lesson('Short vowels', 'Fatha, kasra, damma', 'بَ'),
  _Lesson('Sukun', 'A letter without a vowel', 'بْ'),
  _Lesson('Long vowels', 'Madd: aa, ii, uu', 'بَا'),
  _Lesson('Tanween', 'an, in, un at the end of a word', 'بٌ'),
  _Lesson('Shadda', 'A doubled letter', 'بّ'),
  _Lesson('Practice', 'Read and choose', '✓'),
];

/// Lesson [i] of [_lessons]; the last one is practice of everything.
Route<void> _lessonRoute(AppController c, int i) => MaterialPageRoute<void>(
    builder: (_) => i == 0
        ? _LettersScreen(controller: c)
        : i == _lessons.length - 1
            ? PracticeScreen(controller: c, lesson: i, make: mixedQuiz)
            : _LessonScreen(controller: c, lesson: i));

/// At the end of a lesson: it is done, and the next one opens in its place.
class _NextLesson extends StatelessWidget {
  const _NextLesson({required this.controller, required this.lesson});
  final AppController controller;
  final int lesson;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: OutlinedButton.icon(
          key: const Key('nextLesson'),
          style:
              OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          onPressed: () {
            LearnProgress.instance.finish(lesson);
            Navigator.of(context)
                .pushReplacement(_lessonRoute(controller, lesson + 1));
          },
          icon: const Icon(Icons.arrow_forward_rounded),
          label: Text(context.t(
              'Next lesson: {0}', [context.t(_lessons[lesson + 1].title)])),
        ),
      );
}

/// The lessons in order, from the letters to practice.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  AppController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    LearnProgress.instance.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: LearnProgress.instance,
      builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final done = LearnProgress.instance.done;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Learn to read Arabic'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Text(
              context.t(
                  'Step by step, to read the Quran yourself. The examples are from the Quran in this app.'),
              style: TextStyle(
                  fontSize: 15, height: 1.4, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          // the lessons as steps: a numbered round on a line, and a card
          for (final (i, l) in _lessons.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 30,
                    child: Column(
                      children: [
                        if (i > 0)
                          Container(
                              width: 2, height: 4, color: strongColor(context))
                        else
                          const SizedBox(height: 4),
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color:
                                  done.contains(i) ? gold : deepCard(context),
                              shape: BoxShape.circle),
                          child: done.contains(i)
                              ? Icon(Icons.check,
                                  key: Key('done$i'), size: 18, color: onGold)
                              : Text('${i + 1}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: onDeep)),
                        ),
                        Expanded(
                          child: i == _lessons.length - 1
                              ? const SizedBox()
                              : Container(
                                  width: 2, color: strongColor(context)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _step(context, i, l),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Text(
              context.t(
                  'The Latin letters only show the sound roughly. Learn the true sound from a teacher.'),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _step(BuildContext context, int i, _Lesson l) {
    final scheme = Theme.of(context).colorScheme;
    // where to go on; nothing before the first lesson was finished
    final here = LearnProgress.instance.done.isNotEmpty &&
        LearnProgress.instance.at(_lessons.length) == i;
    return Tile(
              color: here ? strongColor(context) : null,
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                key: Key('lesson$i'),
                onTap: () =>
                    Navigator.of(context).push(_lessonRoute(controller, i)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: here ? tileColor(context) : strongColor(context),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(l.icon,
                            textDirection: TextDirection.rtl,
                            style: _arabic(24, accent(context))),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (here)
                              Text(context.t('Continue here'),
                                  key: const Key('here'),
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: accent(context))),
                            Text(context.t(l.title),
                                style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(context.t(l.subtitle),
                                style: TextStyle(
                                    fontSize: 14,
                                    color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right,
                          color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            );
  }
}

// ---- the letters ----

class _LettersScreen extends StatelessWidget {
  const _LettersScreen({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final en = context.lang == AppLang.en;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('The letters'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Text(
              context.t(
                  'Arabic has 28 letters and is read from right to left. Tap a letter to see its shapes.'),
              style: TextStyle(fontSize: 15, height: 1.4, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 14),
          Directionality(
            textDirection: TextDirection.rtl,
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: .9,
              children: [
                for (final l in letters)
                  Tile(
                    child: InkWell(
                      key: Key('letter ${l.char}'),
                      onTap: () => _showLetter(context, l),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(l.char, style: _arabic(36, scheme.onSurface)),
                          Text(l.nameIn(en),
                              style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _NextLesson(controller: controller, lesson: 0),
        ],
      ),
    );
  }
}

void _showLetter(BuildContext context, Letter l) {
  final en = context.lang == AppLang.en;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      Widget shape(String text, String name) => Expanded(
            child: Column(
              children: [
                Text(text,
                    textDirection: TextDirection.rtl,
                    style: _arabic(40, scheme.onSurface)),
                Text(context.t(name),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: scheme.onSurfaceVariant)),
              ],
            ),
          );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.char, style: _arabic(72, accent(context))),
              Text(l.nameIn(en),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              if (l.sound.isNotEmpty)
                Text(context.t('Sound: “{0}”', [l.soundIn(en)]),
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 18),
              // From the right, as it is read.
              Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  children: [
                    shape(l.alone, 'Alone'),
                    shape(l.first, 'Start'),
                    shape(l.middle, 'Middle'),
                    shape(l.last, 'End'),
                  ],
                ),
              ),
              if (!l.joins) ...[
                const SizedBox(height: 12),
                Text(
                    context.t(
                        'This letter does not join the letter after it.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14, color: scheme.onSurfaceVariant)),
              ],
            ],
          ),
        ),
      );
    },
  );
}

// ---- a lesson on marks ----

class _LessonScreen extends StatefulWidget {
  const _LessonScreen({required this.controller, required this.lesson});
  final AppController controller;
  final int lesson; // 1..5

  @override
  State<_LessonScreen> createState() => _LessonScreenState();
}

/// A mark, shown on a letter, with what it sounds like.
typedef _Sample = (String arabic, String sound);

class _LessonScreenState extends State<_LessonScreen> {
  late final _Lesson l = _lessons[widget.lesson];

  List<String> get _text => switch (widget.lesson) {
        1 => [
            'A vowel is a small mark above or below a letter.',
            'Fatha (بَ) is a small line above the letter: “a”.',
            'Kasra (بِ) is a small line below the letter: “i”.',
            'Damma (بُ) is a small waw above the letter: “u”.',
          ],
        2 => [
            'Sukun (بْ) means the letter has no vowel: it is stopped on.',
            'In the mushaf of this app sukun is a small head: بۡ',
          ],
        3 => [
            'A long vowel is held for two counts.',
            'Fatha with alif after it: “aa”. Kasra with yaa after it: “ii”. Damma with waw after it: “uu”.',
            'In the mushaf a small alif above a letter (بٰ) is also a long “aa”.',
          ],
        4 => [
            'Tanween is a doubled vowel at the end of a word. It adds an “n” sound.',
            'Two fathas (بً): “an”. Two kasras (بٍ): “in”. Two dammas (بٌ): “un”.',
          ],
        _ => [
            'Shadda (بّ) doubles the letter: once without a vowel, then with its vowel.',
            'The vowel is written with the shadda.',
          ],
      };

  List<_Sample> _samples(bool en) {
    final b = letters[1];
    List<_Sample> on(List<Mark> marks) =>
        [for (final m in marks) (syllable(b, m), reading(b, m, english: en))];
    return switch (widget.lesson) {
      1 => on(Mark.short),
      2 => const [('أَبْ', 'ab'), ('إِبْ', 'ib'), ('أُبْ', 'ub')],
      3 => on(Mark.long),
      4 => on(Mark.tanween),
      _ => const [('أَبَّ', 'abba'), ('أَبِّ', 'abbi'), ('أَبُّ', 'abbu')],
    };
  }

  Feature get _feature => switch (widget.lesson) {
        1 => Feature.fatha,
        2 => Feature.sukun,
        3 => Feature.madd,
        4 => Feature.tanween,
        _ => Feature.shadda,
      };

  List<Question> _questions({bool english = false}) => switch (widget.lesson) {
        1 => quiz(Mark.short, english: english),
        2 => sukunQuiz(english: english),
        3 => quiz([...Mark.short, ...Mark.long], english: english),
        4 => quiz([...Mark.short, ...Mark.tanween], english: english),
        _ => shaddaQuiz(english: english),
      };

  late final Future<List<Example>> _examples = () async {
    if (widget.lesson != 1) return examples(_feature);
    // One for each vowel, each another word.
    final found = <Example>[];
    for (final f in [Feature.fatha, Feature.kasra, Feature.damma]) {
      found.addAll(await examples(f,
          count: 1, skip: {for (final e in found) e.word}));
    }
    return found;
  }();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final en = context.lang == AppLang.en;
    final c = widget.controller;
    Widget heading(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Text(context.t(t),
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary)),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.t(l.title))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Tile(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final t in _text)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _explained(context.t(t), accent(context)),
                    ),
                ],
              ),
            ),
          ),
          heading('See and say'),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              children: [
                for (final (i, (arabic, sound)) in _samples(en).indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Tile(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          children: [
                            Text(arabic,
                                textDirection: TextDirection.rtl,
                                style: _arabic(40, scheme.onSurface)),
                            Text(sound,
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: accent(context))),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.lesson == 1) ...[
            heading('With every letter'),
            _AllLetters(marks: Mark.short, english: en),
          ],
          heading('In the Quran'),
          FutureBuilder<List<Example>>(
            future: _examples,
            builder: (context, snap) {
              final list = snap.data;
              if (list == null) {
                return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()));
              }
              return Column(
                children: [
                  for (final e in list)
                    Tile(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () =>
                            openReader(context, c, sura: e.sura, aya: e.aya),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                    '${c.surah(e.sura).nameEn} ${e.sura}:${e.aya}',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onSurfaceVariant)),
                              ),
                              Text(showWasl(e.word),
                                  textDirection: TextDirection.rtl,
                                  style: quranStyle(context,
                                      size: 34, color: scheme.onSurface)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('practice'),
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: gold,
                foregroundColor: onGold),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => PracticeScreen(
                    controller: c, lesson: widget.lesson, make: _questions))),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(context.t('Practise this')),
          ),
          _NextLesson(controller: c, lesson: widget.lesson),
        ],
      ),
    );
  }
}

/// Every letter with each of [marks], three to a card.
class _AllLetters extends StatelessWidget {
  const _AllLetters({required this.marks, required this.english});
  final List<Mark> marks;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.9,
        children: [
          for (final l in letters.skip(1))
            Tile(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text([for (final m in marks) syllable(l, m)].join('  '),
                      textDirection: TextDirection.rtl,
                      style: _arabic(26, scheme.onSurface)),
                  Text(
                      [for (final m in marks) reading(l, m, english: english)]
                          .join('  '),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: 14, color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---- practice ----

/// Ten syllables to read: choose how each one sounds. With seven right the
/// lesson is done.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen(
      {super.key,
      required this.controller,
      required this.lesson,
      required this.make});
  final AppController controller;
  final int lesson;
  final List<Question> Function({bool english}) make;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  List<Question>? _questions;
  var _at = 0, _right = 0;
  String? _chosen;

  List<Question> _make(BuildContext context) =>
      widget.make(english: context.lang == AppLang.en);

  void _choose(String choice) {
    if (_chosen != null) return;
    setState(() {
      _chosen = choice;
      if (choice == _questions![_at].answer) _right++;
    });
  }

  bool get _passed => _right >= _questions!.length * .7;
  bool get _isLast => widget.lesson == _lessons.length - 1;

  void _next() {
    setState(() {
      _at++;
      _chosen = null;
    });
    if (_at == _questions!.length && _passed) {
      LearnProgress.instance.finish(widget.lesson);
    }
  }

  /// This screen lies on its lesson, except the last one.
  void _toLessons() {
    final nav = Navigator.of(context)..pop();
    if (!_isLast) nav.pop();
  }

  void _toNext() => Navigator.of(context)
    ..pop()
    ..pushReplacement(_lessonRoute(widget.controller, widget.lesson + 1));

  void _again() => setState(() {
        _questions = _make(context);
        _at = 0;
        _right = 0;
        _chosen = null;
      });

  @override
  Widget build(BuildContext context) {
    final qs = _questions ??= _make(context);
    final scheme = Theme.of(context).colorScheme;
    final done = _at >= qs.length;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Practice'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: done ? _result(context) : _question(context, qs, scheme),
        ),
      ),
    );
  }

  Widget _question(
      BuildContext context, List<Question> qs, ColorScheme scheme) {
    final q = qs[_at];
    const red = Color(0xFFC96A5B);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: LinearProgressIndicator(
                value: _at / qs.length,
                minHeight: 6,
                color: accent(context),
                borderRadius: BorderRadius.circular(3),
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(width: 12),
            Text('${_at + 1} / ${qs.length}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const Spacer(),
        Text(context.t('How is this read?'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        Text(q.text,
            key: const Key('syllable'),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: _arabic(96, scheme.onSurface)),
        const Spacer(),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.4,
          children: [
            for (final choice in q.choices)
              () {
                final isAnswer = choice == q.answer;
                final shown = _chosen != null;
                final Color? fill = !shown
                    ? null
                    : isAnswer
                        ? gold
                        : choice == _chosen
                            ? red
                            : null;
                return OutlinedButton(
                  key: Key('choice $choice'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: fill ?? tileColor(context),
                    foregroundColor: fill != null ? onGold : scheme.onSurface,
                    side: BorderSide(color: scheme.outlineVariant),
                    textStyle: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => _choose(choice),
                  child: Text(choice),
                );
              }(),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton(
          key: const Key('next'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          onPressed: _chosen == null ? null : _next,
          child: Text(context.t('Next')),
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = _questions!.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: SizedBox.square(
            dimension: 160,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: _right / total,
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  color: gold,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
                Center(
                  child: Text('$_right / $total',
                      key: const Key('score'),
                      style: const TextStyle(
                          fontSize: 34, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
            context.t(_right == total
                ? 'All right. Well done!'
                : _passed
                    ? 'Good. Practise once more.'
                    : 'Read the lesson again, then try once more.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18)),
        const Spacer(),
        if (_passed && !_isLast) ...[
          FilledButton(
            key: const Key('nextLesson'),
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: gold,
                foregroundColor: onGold),
            onPressed: _toNext,
            child: Text(context.t('Next lesson: {0}',
                [context.t(_lessons[widget.lesson + 1].title)])),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(54)),
            onPressed: _again,
            child: Text(context.t('Again')),
          ),
        ] else
          FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: gold,
                foregroundColor: onGold),
            onPressed: _again,
            child: Text(context.t('Again')),
          ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('toLessons'),
          onPressed: _toLessons,
          child: Text(context.t('Back to the lessons')),
        ),
      ],
    );
  }
}
