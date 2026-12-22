import 'package:flutter/material.dart';

import '../adhkar_progress.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets/tile.dart';
import 'adhkar_screen.dart';

/// All the adhkar of a group on one page, read from the top down. Each has
/// how many times it is said and one button that marks it said: nothing has
/// to be counted.
class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key, required this.group, this.at});
  final AdhkarGroup group;
  final Dhikr? at;

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  late final _keys = {for (final d in widget.group.items) d.id: GlobalKey()};

  @override
  void initState() {
    super.initState();
    final at = widget.at;
    if (at == null || at == widget.group.items.first) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place = _keys[at.id]?.currentContext;
      if (place != null && place.mounted) {
        Scrollable.ensureVisible(place, alignment: .02);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    return Scaffold(
      backgroundColor: readingPage(context),
      appBar: AppBar(title: Text(context.lang.adhkarGroup(g.id, g.en))),
      body: ListenableBuilder(
        listenable: AdhkarProgress.instance,
        // a Column, not a lazy list, so that any dhikr can be scrolled to
        builder: (context, _) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              12, 8, 12, 24 + MediaQuery.viewPaddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                    context.t('{0} of {1} done', [g.finished, g.items.length]),
                    key: const Key('page done'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              for (final d in g.items)
                Padding(
                  key: _keys[d.id],
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DhikrCard(group: g, dhikr: d),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({required this.group, required this.dhikr});
  final AdhkarGroup group;
  final Dhikr dhikr;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = dhikr, done = group.left(d) == 0;
    return Tile(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...dhikrWords(context, d, 25),
            Row(
              children: [
                Text(
                    d.repeat == 1
                        ? context.t('Once')
                        : context.t('{0} times', [d.repeat]),
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant)),
                const Spacer(),
                Semantics(
                  button: true,
                  checked: done,
                  label: context.t('Said'),
                  child: Material(
                    key: Key('said ${d.id}'),
                    color: done ? gold : scheme.primary,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => markSaid(context, group, d, undo: done),
                      child: SizedBox.square(
                        dimension: 48,
                        child: Icon(Icons.check_rounded,
                            size: 28,
                            color: done
                                ? onGold
                                : scheme.onPrimary.withValues(alpha: .55)),
                      ),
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
