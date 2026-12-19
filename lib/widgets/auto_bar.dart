import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n.dart';
import '../main.dart';

/// Shown while the Quran moves by itself: close, slower, the speed, faster,
/// and play or pause. [progress], when given, fills up until the next page.
class AutoBar extends StatelessWidget {
  const AutoBar({
    super.key,
    required this.playing,
    required this.speed,
    required this.speeds,
    required this.onPlay,
    required this.onSpeed,
    required this.onClose,
    this.label,
    this.progress,
  });

  final bool playing;
  final int speed, speeds;
  final VoidCallback onPlay, onClose;
  final ValueChanged<int> onSpeed;
  final String? label;
  final ValueListenable<double>? progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bar = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: context.t('Close'),
          onPressed: onClose,
          icon: const Icon(Icons.close),
        ),
        IconButton(
          tooltip: context.t('Slower'),
          onPressed: speed > 0 ? () => onSpeed(speed - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 76,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${speed + 1}',
                  key: const Key('autoSpeed'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, height: 1.1)),
              Text(label ?? context.t('Speed'),
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 11, color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
        IconButton(
          tooltip: context.t('Faster'),
          onPressed: speed < speeds - 1 ? () => onSpeed(speed + 1) : null,
          icon: const Icon(Icons.add),
        ),
        const SizedBox(width: 4),
        IconButton.filled(
          key: const Key('autoPlay'),
          tooltip: context.t(playing ? 'Pause' : 'Play'),
          style: IconButton.styleFrom(
              backgroundColor: gold, foregroundColor: onGold),
          iconSize: 30,
          onPressed: onPlay,
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
        ),
        const SizedBox(width: 6),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surfaceContainerHigh,
        elevation: 6,
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: progress == null
            ? Padding(padding: const EdgeInsets.all(4), child: bar)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(padding: const EdgeInsets.all(4), child: bar),
                  ValueListenableBuilder<double>(
                    valueListenable: progress!,
                    builder: (_, v, __) => LinearProgressIndicator(
                      value: v,
                      minHeight: 3,
                      color: gold,
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
