import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../main.dart' show brandFlame;

/// What the user wants after finishing the wird.
enum AfterWird { stop, carryOn, undo }

/// Congratulations after a finished wird: confetti, fireworks and the streak.
Future<AfterWird> celebrate(
  BuildContext context, {
  required String goal,
  required int streak,
  required bool khatma,
}) async {
  HapticFeedback.mediumImpact();
  final next = await showGeneralDialog<AfterWird>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: .6),
    transitionDuration: const Duration(milliseconds: 350),
    transitionBuilder: (_, a, __, child) =>
        FadeTransition(opacity: a, child: child),
    pageBuilder: (_, __, ___) =>
        _Celebration(goal: goal, streak: streak, khatma: khatma),
  );
  return next ?? AfterWird.stop;
}

/// The same after a whole group of adhkar, without the streak of the plan.
/// True when the user wants to say it again.
Future<bool> celebrateAdhkar(BuildContext context, String group) async {
  HapticFeedback.mediumImpact();
  return await showGeneralDialog<bool>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: .6),
        transitionDuration: const Duration(milliseconds: 350),
        transitionBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
        pageBuilder: (_, __, ___) =>
            _Celebration(goal: group, streak: null, khatma: false),
      ) ??
      false;
}

class _Celebration extends StatefulWidget {
  const _Celebration(
      {required this.goal, required this.streak, required this.khatma});
  final String goal;

  /// Null after adhkar.
  final int? streak;
  final bool khatma;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  static const _seconds = 6.0;
  late final _clock = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (_seconds * 1000).round()));
  final _pieces = _makePieces();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Phones set to "reduce motion" get the message without the animation.
    if (!MediaQuery.disableAnimationsOf(context) && !_clock.isAnimating) {
      _clock.forward();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Center(
          child: ScaleTransition(
            scale: CurvedAnimation(
              parent: ModalRoute.of(context)!.animation!,
              curve: Curves.easeOutBack,
            ),
            child: Container(
              margin: const EdgeInsets.all(28),
              constraints: const BoxConstraints(maxWidth: 380),
              child: Material(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(24),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 26, 24, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          widget.khatma
                              ? Icons.auto_stories
                              : Icons.emoji_events,
                          size: 68,
                          color: brandFlame),
                      const SizedBox(height: 10),
                      Text(context.t('Congratulations!'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary)),
                      const SizedBox(height: 8),
                      Text(
                        widget.streak == null
                            ? context.t(
                                'Masha Allah, you finished: {0}. May Allah accept it from you.',
                                [widget.goal])
                            : widget.khatma
                            ? context.t(
                                'Masha Allah, you have completed the whole Quran. May Allah accept it from you.')
                            : context.t(
                                'Masha Allah, you finished today’s plan: {0}. May Allah accept it from you.',
                                [widget.goal]),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, height: 1.45),
                      ),
                      const SizedBox(height: 16),
                      if (widget.streak != null) Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.local_fire_department,
                                color: brandFlame),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                context.t('Streak: {0}',
                                    [context.lang.days(widget.streak!)]),
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onPrimaryContainer),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (widget.streak == null) ...[
                        FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(50)),
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(context.t('Finish')),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(context.t('Start again')),
                        ),
                      ] else ...[
                      FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50)),
                        onPressed: () =>
                            Navigator.pop(context, AfterWird.carryOn),
                        child: Text(context.t('Continue')),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            side: BorderSide(color: scheme.primary)),
                        onPressed: () => Navigator.pop(context, AfterWird.stop),
                        child: Text(context.t('Stop')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, AfterWird.undo),
                        child: Text(context.t('Not finished yet')),
                      ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _ConfettiPainter(_clock, _pieces)),
            ),
          ),
        ),
      ],
    );
  }
}

/// One paper or spark. Places and speeds are fractions of the screen height
/// (x of the origin: of the width), times are seconds.
class _Piece {
  const _Piece(this.x, this.y, this.vx, this.vy, this.start, this.life,
      this.size, this.spin, this.color, this.spark);
  final double x, y, vx, vy, start, life, size, spin;
  final Color color;
  final bool spark;
}

const _colors = [
  brandFlame,
  Color(0xFFE4572E),
  Color(0xFF2FA58A),
  Color(0xFF4C8DD6),
  Color(0xFFF6D04D),
  Color(0xFFD86FA0),
];

List<_Piece> _makePieces() {
  final r = math.Random();
  Color color() => _colors[r.nextInt(_colors.length)];
  final out = <_Piece>[];
  // Paper shot from both bottom corners, twice.
  for (final (start, n) in [(0.15, 45), (2.2, 35)]) {
    for (final left in [true, false]) {
      for (var i = 0; i < n; i++) {
        final angle = math.pi * (.30 + r.nextDouble() * .18);
        final speed = .9 + r.nextDouble() * .8;
        out.add(_Piece(
            left ? 0 : 1,
            .95,
            math.cos(angle) * speed * (left ? .75 : -.75),
            -math.sin(angle) * speed,
            start + r.nextDouble() * .15,
            3.4,
            6 + r.nextDouble() * 6,
            (r.nextDouble() - .5) * 14,
            color(),
            false));
      }
    }
  }
  // Fireworks above the message.
  for (final (start, x, y) in [
    (.5, .25, .2),
    (1.1, .78, .15),
    (1.8, .5, .1),
    (2.8, .2, .14),
    (3.5, .8, .2),
  ]) {
    final c = color();
    for (var i = 0; i < 34; i++) {
      final angle = i / 34 * 2 * math.pi;
      final speed = .16 + r.nextDouble() * .12;
      out.add(_Piece(x, y, math.cos(angle) * speed, math.sin(angle) * speed,
          start, 1.5, 2.6, 0, i.isEven ? c : color(), true));
    }
  }
  return out;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.clock, this.pieces) : super(repaint: clock);
  final Animation<double> clock;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    if (clock.value == 0 || clock.value == 1) return;
    final now = clock.value * _CelebrationState._seconds;
    final paint = Paint();
    final h = size.height;
    for (final p in pieces) {
      final t = now - p.start;
      if (t < 0 || t > p.life) continue;
      // Air slows the piece down (drag), gravity pulls it.
      final drag = p.spark ? 2.2 : 1.5;
      final travel = (1 - math.exp(-drag * t)) / drag;
      final fall = p.spark ? .05 * t * t : .42 * (t - travel);
      final at = Offset(
          p.x * size.width + p.vx * travel * 1.6 * h * .6,
          (p.y + p.vy * travel * 1.6 + fall) * h);
      final fade = ((p.life - t) / (p.life * .35)).clamp(0.0, 1.0);
      paint.color = p.color.withValues(alpha: fade);
      if (p.spark) {
        canvas.drawCircle(at, p.size, paint);
      } else {
        canvas
          ..save()
          ..translate(at.dx, at.dy)
          ..rotate(p.spin * t)
          // turning paper looks narrower and wider
          ..scale(1, .35 + .65 * math.cos(p.spin * t * .8).abs())
          ..drawRect(
              Rect.fromCenter(
                  center: Offset.zero, width: p.size, height: p.size * 1.5),
              paint)
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
