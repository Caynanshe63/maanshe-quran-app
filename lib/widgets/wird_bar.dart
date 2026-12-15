import 'package:flutter/material.dart';

import '../app_controller.dart';

/// Marks today's wird as read and offers to take it back.
Future<void> completeWird(BuildContext context, AppController c) async {
  final messenger = ScaffoldMessenger.of(context);
  final undo = await c.wird.complete();
  final n = c.wird.streak;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Wird done · streak: $n ${n == 1 ? 'day' : 'days'}'),
      action: SnackBarAction(label: 'Undo', onPressed: undo),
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
                  '${w.reachedEnd ? 'Wird ends here' : 'Wird ends at'}: '
                  '${controller.surah(to.sura).nameEn} ${to.sura}:${to.aya}'
                  ' · page ${w.endPage}',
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
                  label: const Text('Done'),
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
