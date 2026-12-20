import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models/surah.dart';
import '../riwaya.dart';
import '../l10n.dart';
import '../main.dart' show accent, arabicUiFont;
import '../widgets/tile.dart';

/// Bottom sheet listing all 114 surahs; returns the chosen number.
Future<int?> pickSurah(BuildContext context, AppController c,
    {Riwaya riwaya = Riwaya.doori}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      maxChildSize: .95,
      builder: (ctx, scroll) => SurahList(
        surahs: c.surahsOf(riwaya),
        scrollController: scroll,
        onPick: (s) => Navigator.pop(ctx, s.number),
      ),
    ),
  );
}

/// Searchable surah list, shared by the home screen and the picker.
class SurahList extends StatefulWidget {
  const SurahList({
    super.key,
    required this.surahs,
    required this.onPick,
    this.scrollController,
    this.header,
  });
  final List<Surah> surahs;
  final ValueChanged<Surah> onPick;
  final ScrollController? scrollController;

  /// Above the search field, while nothing is searched.
  final Widget? header;

  @override
  State<SurahList> createState() => _SurahListState();
}

class _SurahListState extends State<SurahList> {
  String _query = '';

  static String _simpleAr(String s) => s
      .replaceAll(RegExp('[ً-ٰٟـ]'), '')
      .replaceAll(RegExp('[آأإٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');

  List<Surah> get _filtered {
    final q = _query.trim();
    if (q.isEmpty) return widget.surahs;
    final ar = _simpleAr(q);
    final en = q.toLowerCase().replaceAll(RegExp(r"[-'’ ]"), '');
    return widget.surahs
        .where((s) =>
            _simpleAr(s.nameAr).contains(ar) ||
            s.nameEn
                .toLowerCase()
                .replaceAll(RegExp(r"[-'’ ]"), '')
                .contains(en) ||
            '${s.number}' == q)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final list = _filtered;
    return CustomScrollView(
      controller: widget.scrollController,
      slivers: [
        if (widget.header != null && _query.isEmpty)
          SliverToBoxAdapter(child: widget.header),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: '${context.t('Search Surah')} · ابحث عن سورة',
              ),
            ),
          ),
        ),
        if (list.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text(context.t('No Surah found'))),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverList.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final s = list[i];
              return Tile(
                  child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                onTap: () => widget.onPick(s),
                horizontalTitleGap: 12,
                leading: NumberBox('${s.number}'),
                title: Text(s.nameEn,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  // a text, so that a narrow phone wraps it
                  child: Text.rich(
                    TextSpan(children: [
                      WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(Icons.format_list_numbered_rtl_rounded,
                              size: 14, color: scheme.onSurfaceVariant)),
                      TextSpan(
                          text: ' ${context.t('{0} ayat', [s.ayahCount])}   '),
                      WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(Icons.auto_stories_outlined,
                              size: 14, color: scheme.onSurfaceVariant)),
                      TextSpan(text: ' ${context.t('page {0}', [s.page])}'),
                    ]),
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
                trailing: Text(
                  s.nameAr,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: arabicUiFont,
                      fontSize: 26,
                      color: accent(context)),
                ),
              ));
            },
          ),
        ),
      ],
    );
  }
}
