import 'dart:math' as math;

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
                hintText: '${context.t('Search Surah')} · ابحث عن سورة',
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
                leading: StarNumber(s.number),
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

/// Surah number inside an eight-pointed star.
class StarNumber extends StatelessWidget {
  const StarNumber(this.number, {super.key});
  final int number;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget square(double turns) => Transform.rotate(
          angle: turns * 2 * math.pi,
          child: Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          square(0),
          square(1 / 8),
          Text('$number',
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary)),
        ],
      ),
    );
  }
}
