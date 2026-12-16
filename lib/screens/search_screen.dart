import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../data/quran_repository.dart';
import '../widgets/quran_ink.dart';
import '../models/surah.dart';
import 'reader_common.dart';
import '../l10n.dart';
import '../main.dart';

/// Searches the local As-Susi text (works offline).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _input = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<SearchHit>? _hits;
  bool _busy = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _query = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _run);
  }

  Future<void> _run() async {
    final q = _query;
    if (normalizeArabic(q).length < 2) {
      setState(() => _hits = null);
      return;
    }
    setState(() => _busy = true);
    final hits = await QuranRepository.instance.search(q);
    if (!mounted || q != _query) return;
    setState(() {
      _hits = hits;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hits = _hits;
    return Scaffold(
      backgroundColor: readingPage(context),
      appBar: AppBar(
        title: TextField(
          controller: _input,
          autofocus: true,
          textDirection: TextDirection.rtl,
          onChanged: _onChanged,
          cursorColor: Theme.of(context).appBarTheme.foregroundColor,
          style: TextStyle(
              color: Theme.of(context).appBarTheme.foregroundColor,
              fontSize: 20),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'ابحث في القرآن',
            hintTextDirection: TextDirection.rtl,
            hintStyle: TextStyle(
                color: Theme.of(context)
                    .appBarTheme
                    .foregroundColor
                    ?.withValues(alpha: .6)),
          ),
        ),
        // Always present (only its content changes), so the AppBar keeps the
        // same structure and the search field is never rebuilt/cleared.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: _busy
              ? const LinearProgressIndicator(minHeight: 2)
              : const SizedBox(height: 2),
        ),
      ),
      body: hits == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  context.t('Type at least two Arabic letters.\nDiacritics and alif/hamza spelling are ignored.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          : hits.isEmpty
              ? Center(child: Text(context.t('No matches')))
              : ListView.separated(
                  itemCount: hits.length + 1,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        child: Text(
                          hits.length >= 300
                              ? context.t('First 300 ayat')
                              : context.t('{0} ayat', [hits.length]),
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      );
                    }
                    final h = hits[i - 1];
                    return ListTile(
                      onTap: () => openReader(context, widget.controller,
                          sura: h.ayah.sura, aya: h.ayah.aya),
                      title: Text(
                        showWasl(h.ayah.text),
                        textDirection: TextDirection.rtl,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: quranStyle(context,
                            size: 22, height: 1.7, color: scheme.onSurface),
                      ),
                      subtitle: Text(
                        '${h.surahName} · ${h.ayah.sura}:${h.ayah.aya}'
                        ' · ${context.t('page {0}', [h.ayah.page])}',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(color: scheme.primary),
                      ),
                    );
                  },
                ),
    );
  }
}
