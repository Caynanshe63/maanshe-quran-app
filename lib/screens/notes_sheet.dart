import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../l10n.dart';
import '../models/surah.dart';
import '../notes.dart';
import '../riwaya.dart';
import '../widgets/quran_ink.dart';

/// A note as it was written: from the right when it begins in Arabic.
class NoteText extends StatelessWidget {
  const NoteText(this.text, {super.key, this.maxLines});
  final String text;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final letter = RegExp(r'\p{L}', unicode: true).stringMatch(text) ?? '';
    final arabic = RegExp('[\u0600-\u06FF]').hasMatch(letter);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
          border: Border(left: BorderSide(color: scheme.primary, width: 3))),
      child: Text(text,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(
              fontSize: 15, height: 1.4, color: scheme.onSurface)),
    );
  }
}

/// Writes, changes or deletes the note of one ayah.
Future<void> editNote(
    BuildContext context, AppController c, int sura, int aya,
    [Riwaya riwaya = Riwaya.doori]) async {
  await Notes.instance.loadOnce();
  if (!context.mounted) return;
  final old = Notes.instance.of(sura, aya, riwaya);
  final written = await showDialog<String>(
      context: context,
      barrierDismissible: false, // a touch beside it would lose the words
      builder: (context) => _NoteDialog(
          title: [
            '${c.surah(sura).nameEn} $sura:$aya',
            if (riwaya == Riwaya.hafs) context.t('Hafs'),
          ].join(' · '),
          old: old));
  if (written != null) await Notes.instance.save(sura, aya, written, riwaya);
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.title, required this.old});
  final String title;
  final String? old;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _text = TextEditingController(text: widget.old);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        scrollable: true,
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: _text,
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            maxLength: Notes.maxLength,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: context.t('Write your note')),
          ),
        ),
        actions: [
          if (widget.old != null)
            TextButton(
                onPressed: () => Navigator.pop(context, ''),
                child: Text(context.t('Delete'))),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.t('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, _text.text),
              child: Text(context.t('Save'))),
        ],
      );
}

/// The ayat of a mushaf page, to choose the one to write about.
Future<void> showPageNotes(
    BuildContext context, AppController c, int page,
    [Riwaya riwaya = Riwaya.doori]) async {
  final ayat = await riwaya.quran.ayahsOnPage(page);
  await Notes.instance.loadOnce();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .75),
      child: ListenableBuilder(
        listenable: Notes.instance,
        builder: (context, _) => ListView(
          shrinkWrap: true,
          padding: EdgeInsets.only(
              bottom: 12 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(context.t('Choose the ayah to write about'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            for (final a in ayat)
              RiwayaScope(
                  riwaya: riwaya,
                  child: _PageAyah(controller: c, ayah: a, riwaya: riwaya)),
          ],
        ),
      ),
    ),
  );
}

class _PageAyah extends StatelessWidget {
  const _PageAyah(
      {required this.controller, required this.ayah, required this.riwaya});
  final Riwaya riwaya;
  final AppController controller;
  final Ayah ayah;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final note = Notes.instance.of(ayah.sura, ayah.aya, riwaya);
    return InkWell(
      key: Key('note ${ayah.sura}:${ayah.aya}'),
      onTap: () => editNote(context, controller, ayah.sura, ayah.aya, riwaya),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 66,
                  child: Text('${ayah.sura}:${ayah.aya}',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary)),
                ),
                Expanded(
                  child: Text(riwaya.show(ayah.text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: quranStyle(context,
                          size: 21, height: 1.7, color: scheme.onSurface)),
                ),
                const SizedBox(width: 12),
                Icon(note == null ? Icons.edit_outlined : Icons.edit_note,
                    size: 22,
                    color: note == null
                        ? scheme.onSurfaceVariant
                        : scheme.primary),
              ],
            ),
            if (note != null) ...[
              const SizedBox(height: 4),
              NoteText(note, maxLines: 3),
            ],
          ],
        ),
      ),
    );
  }
}
