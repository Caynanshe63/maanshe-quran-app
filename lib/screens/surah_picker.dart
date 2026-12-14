import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models/surah.dart';

/// Bottom sheet listing all 114 surahs; returns the chosen number.
Future<int?> pickSurah(BuildContext context, AppController c) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      maxChildSize: .95,
      builder: (ctx, scroll) => SurahList(
        surahs: c.surahs,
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
        if (widget.header != null) SliverToBoxAdapter(child: widget.header),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search Surah · ابحث عن سورة',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
        if (list.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('No Surah found')),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverList.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final s = list[i];
              return Material(
                color: scheme.surfaceContainerHighest.withValues(alpha: .5),
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  onTap: () => widget.onPick(s),
                  leading: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.primary),
                    ),
                    child: Text('${s.number}',
                        style: TextStyle(fontSize: 13, color: scheme.primary)),
                  ),
                  title: Text(s.nameEn),
                  subtitle: Text('${s.ayahCount} ayat · page ${s.page}'),
                  trailing: Text(
                    s.nameAr,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
