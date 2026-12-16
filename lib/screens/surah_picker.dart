import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models/surah.dart';
import '../l10n.dart';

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
  });
  final List<Surah> surahs;
  final ValueChanged<Surah> onPick;
  final ScrollController? scrollController;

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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: scheme.outlineVariant),
            itemBuilder: (context, i) {
              final s = list[i];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                onTap: () => widget.onPick(s),
                horizontalTitleGap: 8,
                leading: SizedBox(
                  width: 34,
                  child: Text('${s.number}',
                      style: TextStyle(
                          fontSize: 16, color: scheme.onSurfaceVariant)),
                ),
                title: Text(s.nameEn,
                    style: const TextStyle(fontWeight: FontWeight.w500)),
                subtitle: Text('${context.t('{0} ayat', [s.ayahCount])}'
                    ' · ${context.t('page {0}', [s.page])}',
                    style: TextStyle(color: scheme.onSurfaceVariant)),
                trailing: Text(
                  s.nameAr,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontSize: 22, color: scheme.primary),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
