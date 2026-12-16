import 'package:flutter/material.dart';

import '../adhkar_progress.dart';
import '../data/arabic.dart';
import '../l10n.dart';
import 'adhkar_screen.dart';

/// All 132 chapters of Hisn al-Muslim, with a search in names and texts.
class HisnScreen extends StatefulWidget {
  const HisnScreen({super.key});

  @override
  State<HisnScreen> createState() => _HisnScreenState();
}

class _HisnScreenState extends State<HisnScreen> {
  List<AdhkarGroup> _book = const [];
  List<String> _search = const []; // the words of each chapter
  String _query = '';

  @override
  void initState() {
    super.initState();
    loadAdhkar('hisn').then((book) {
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final words = normalizeArabic(_query).trim();
    final found = [
      for (var i = 0; i < _book.length; i++)
        if (words.isEmpty ||
            _search[i].contains(words) ||
            _query.trim() == '${i + 1}')
          i,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Hisn al-Muslim'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              textDirection: _query.isEmpty ? null : TextDirection.rtl,
              onChanged: (q) => setState(() => _query = q),
              decoration: InputDecoration(
                hintText: context.t('Search in Arabic'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: scheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: _book.isNotEmpty && found.isEmpty
                ? Center(child: Text(context.t('No matches')))
                : ListenableBuilder(
                    listenable: AdhkarProgress.instance,
                    builder: (context, _) => ListView.separated(
                      padding: EdgeInsets.fromLTRB(16, 0, 16,
                          24 + MediaQuery.viewPaddingOf(context).bottom),
                      itemCount: found.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: scheme.outlineVariant),
                      itemBuilder: (context, k) {
                        final i = found[k], g = _book[i];
                        return Directionality(
                          textDirection: TextDirection.rtl,
                          child: ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            leading: SizedBox(
                              width: 34,
                              child: g.isDone
                                  ? Icon(Icons.check_circle,
                                      color: scheme.primary)
                                  : Text(arabicDigits(i + 1),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 18,
                                          color: scheme.primary)),
                            ),
                            title: Text(g.ar,
                                style: const TextStyle(
                                    fontSize: 20, height: 1.5)),
                            onTap: () => openAdhkar(context, g),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
