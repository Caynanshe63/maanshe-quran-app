import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../db/app_database.dart';
import '../models/surah.dart';
import 'reader_common.dart';
import '../l10n.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  late Future<List<Bookmark>> _items = AppDatabase.instance.bookmarks();

  void _reload() => setState(() => _items = AppDatabase.instance.bookmarks());

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Bookmarks'))),
      body: FutureBuilder<List<Bookmark>>(
        future: _items,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  context.t('No bookmarks yet.\nMushaf: tap the bookmark icon. Ayah by Ayah: long-press an ayah.'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final b = items[i];
              final s = c.surah(b.sura);
              return Dismissible(
                key: ValueKey(b.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Colors.red.shade400,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) async {
                  await AppDatabase.instance.deleteBookmark(b.id);
                  _reload();
                },
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.bookmark),
                    title: Text('${s.nameEn} ${b.sura}:${b.aya}'),
                    subtitle: Text(context.t('Page {0}', [b.page])),
                    trailing: Text(s.nameAr,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 20)),
                    onTap: () async {
                      await openReader(context, c, sura: b.sura, aya: b.aya);
                      _reload();
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
