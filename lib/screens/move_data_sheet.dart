import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../backup.dart';
import '../l10n.dart';

/// Copies what the user has saved, and puts it back in a newly added app.
Future<void> showMoveData(BuildContext context, AppController c) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _MoveData(controller: c),
    );

class _MoveData extends StatefulWidget {
  const _MoveData({required this.controller});
  final AppController controller;

  @override
  State<_MoveData> createState() => _MoveDataState();
}

class _MoveDataState extends State<_MoveData> {
  final _text = TextEditingController();
  bool _copied = false;
  String? _result; // of putting back

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    final data = await Backup.write();
    widget.controller.markBackup();
    try {
      await Clipboard.setData(ClipboardData(text: data));
      if (mounted) setState(() => _copied = true);
    } catch (_) {
      // Not allowed by the browser: the user copies it from the field.
      _text.text = data;
      if (mounted) setState(() => _result = 'Copy all of the text below.');
    }
  }

  Future<void> _putBack() async {
    var text = _text.text;
    if (text.trim().isEmpty) {
      try {
        text = (await Clipboard.getData('text/plain'))?.text ?? '';
      } catch (_) {/* the field is there for it */}
    }
    if (!mounted) return;
    if (text.trim().isEmpty) {
      return setState(() => _result = 'Paste the copied text in the field.');
    }
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('Put the data here?')),
        content: Text(ctx.t('It takes the place of what this app has now.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.t('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.t('Put back'))),
        ],
      ),
    );
    if (sure != true) return;
    final done = await Backup.read(text, widget.controller);
    if (!mounted) return;
    if (done) _text.clear();
    setState(() => _result = done
        ? 'Done. Your plan, days and bookmarks are here.'
        : 'This is not a whole copy. Copy it again in the old app.');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const bold = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
    Widget step(int n, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                  width: 24,
                  child: Text('$n.',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: scheme.primary))),
              Expanded(child: Text(context.t(text))),
            ],
          ),
        );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.t('Save your data'),
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
              context.t(
                  'What you saved is only in this phone. Copy it and paste it in Notes, or move it to a newly added app.'),
              style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 18),
          Text(context.t('In the old app'), style: bold),
          const SizedBox(height: 10),
          step(1,
              'Open this address in Safari, tap Share, then “Add to Home Screen”. Do not delete the old app yet.'),
          // Typed, not copied: the copied data must stay on the clipboard.
          Padding(
            padding: const EdgeInsets.only(left: 24, bottom: 10),
            child: Text('caynanshe63.github.io/maanshe-quran-app',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: scheme.primary)),
          ),
          step(2, 'Come back here and tap “Copy my data”.'),
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: _copy,
            icon: Icon(_copied ? Icons.check : Icons.copy),
            label: Text(context.t(_copied ? 'Copied' : 'Copy my data')),
          ),
          const SizedBox(height: 22),
          Text(context.t('In the new app'), style: bold),
          const SizedBox(height: 10),
          step(3,
              'Open Settings, then this page, and tap “Put back”. If the iPhone asks, allow Paste.'),
          step(4, 'See that everything is there, then delete the old app.'),
          const SizedBox(height: 4),
          TextField(
            controller: _text,
            maxLines: 2,
            autocorrect: false,
            enableSuggestions: false,
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(
                hintText: context.t('Or paste the copied text here')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _putBack,
            icon: const Icon(Icons.download_done),
            label: Text(context.t('Put back')),
          ),
          if (_result != null)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(context.t(_result!),
                  textAlign: TextAlign.center, style: bold),
            ),
        ],
      ),
    );
  }
}
