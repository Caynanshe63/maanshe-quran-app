import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../l10n.dart';

/// Marks today's wird as read and offers to take it back.
Future<void> completeWird(BuildContext context, AppController c) async {
  final lang = context.lang;
  final messenger = ScaffoldMessenger.of(context);
  final undo = await c.wird.complete();
  final n = c.wird.streak;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(lang.t('Wird done · streak: {0}', [lang.days(n)])),
      action: SnackBarAction(label: lang.t('Undo'), onPressed: undo),
      persist: false,
    ));
}

/// Strip above the reader's bottom edge while today's wird is being read:
/// where it ends, and a Done button.
class WirdBar extends StatelessWidget {
  const WirdBar({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final w = controller.wird;
    return ListenableBuilder(
      listenable: w,
      builder: (context, _) {
        if (!w.reading || !w.isOpen || w.to == null) {
          return const SizedBox.shrink();
        }
        final scheme = Theme.of(context).colorScheme;
        final to = w.to!;
        return Container(
          color: scheme.primaryContainer,
          padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.t(
                      w.reachedEnd
                          ? 'Wird ends here: {0} · page {1}'
                          : 'Wird ends at: {0} · page {1}',
                      [
                        '${controller.surah(to.sura).nameEn} ${to.sura}:${to.aya}',
                        w.endPage,
                      ]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13, color: scheme.onPrimaryContainer),
                ),
              ),
              if (w.reachedEnd)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(context.t('Done')),
                  onPressed: () => completeWird(context, controller),
                )
              else
                const SizedBox(height: 36),
            ],
          ),
        );
      },
    );
  }
}
