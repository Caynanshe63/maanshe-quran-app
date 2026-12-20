import 'package:flutter/material.dart';

import '../adhkar_progress.dart';
import '../data/arabic.dart';
import '../l10n.dart';
import '../widgets/tile.dart';
import 'adhkar_screen.dart';

/// The chapters of Hisn al-Muslim that the groups of the Adhkar page already
/// hold (GROUPS in tool/build_adhkar.py): not listed again.
const _inGroups = {
  1, 9, 10, 11, 12, 13, 14, 15, 25, 26, 27, 28, 34, 35, 41, 43, 49, 69, 70, //
  95, 96, 97, 98, 105,
};

/// The Others page of Adhkar: [above] (Tasbih and the groups), then the
/// other duas of Hisn al-Muslim with a search in their names and texts.
class MoreDuas extends StatefulWidget {
  const MoreDuas({super.key, required this.above});
  final List<Widget> above;

  @override
  State<MoreDuas> createState() => _MoreDuasState();
}

class _MoreDuasState extends State<MoreDuas> {
  List<AdhkarGroup> _book = const [];
  List<String> _search = const []; // the words of each chapter
  String _query = '';

  @override
  void initState() {
    super.initState();
    loadAdhkar('hisn').then((all) {
      if (!mounted) return;
      final book = [
        for (final g in all)
          if (!_inGroups.contains(_number(g))) g,
      ];
      setState(() {
        _book = book;
        _search = [
          for (final g in book)
            normalizeArabic([
              g.ar,
              for (final d in g.items)
                for (final (_, text) in d.parts) text,
            ].join(' ')),
        ];
      });
    });
  }

  static int _number(AdhkarGroup g) => int.parse(g.id.substring(5));

  @override
  Widget build(BuildContext context) {
    final words = normalizeArabic(_query).trim();
    final found = [
      for (var i = 0; i < _book.length; i++)
        if (words.isEmpty ||
            _search[i].contains(words) ||
            _query.trim() == '${_number(_book[i])}')
          i,
    ];
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: AdhkarProgress.instance,
      builder: (context, _) => ListView(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          ...widget.above,
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
            child: Text(context.t('More duas'),
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface)),
          ),
          TextField(
            textDirection: _query.isEmpty ? null : TextDirection.rtl,
            onChanged: (q) => setState(() => _query = q),
            decoration: InputDecoration(
              hintText: context.t('Search in Arabic'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          if (_book.isNotEmpty && found.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(context.t('No matches'))),
            ),
          for (final i in found)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Tile(
                    child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(14, 2, 10, 2),
                  leading: NumberBox(arabicDigits(_number(_book[i])),
                      done: _book[i].isDone),
                  title: Text(_book[i].ar,
                      style: const TextStyle(fontSize: 20, height: 1.5)),
                  onTap: () => openAdhkar(context, _book[i]),
                )),
              ),
            ),
          const SizedBox(height: 8),
          Text(
              context.t(
                  'Hisn al-Muslim by Sa‘id al-Qahtani (hisnmuslim.com). More to read and learn: lifewithallah.com/dhikr-dua'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
