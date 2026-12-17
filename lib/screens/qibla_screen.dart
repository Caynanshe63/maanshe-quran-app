import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n.dart';
import '../main.dart';
import '../place.dart';
import '../platform/phone.dart';
import '../prayer_place.dart';
import '../qibla.dart';
import '../widgets/prayer_card.dart';
import '../widgets/tile.dart';

Future<void> openQibla(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        settings: Place.route(Place.qibla),
        builder: (_) => const QiblaScreen()));

const _winds = [
  'North',
  'North-east',
  'East',
  'South-east',
  'South',
  'South-west',
  'West',
  'North-west',
];

/// "356° · North"
String qiblaText(BuildContext context, double degrees) =>
    '${degrees.round() % 360}° · '
    '${context.t(_winds[(degrees / 45).round() % 8])}';

/// The direction of the Kaaba from the chosen city. With the compass of the
/// phone the dial turns along; without it north is at the top.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  final _place = PrayerPlace.instance;
  double? _heading;
  double _shown = 0; // goes on past 360, so the dial takes the short way
  bool _refused = false;
  late final bool _asks = compassAsks;

  @override
  void initState() {
    super.initState();
    if (!_place.loaded) _place.load();
    if (!_asks) _start();
  }

  @override
  void dispose() {
    stopCompass();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _refused = false);
    final ok = await startCompass((h) {
      if (!mounted) return;
      setState(() {
        // Small trembles of the compass are evened out.
        _shown += turnTo(h, _shown) * (_heading == null ? 1 : .35);
        _heading = _shown % 360;
      });
    });
    if (!mounted) {
      if (ok) stopCompass();
      return;
    }
    if (!ok) setState(() => _refused = true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('Qibla'))),
        body: ListenableBuilder(
          listenable: _place,
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
            children: _place.city == null
                ? [
                    Tile(
                      onTap: () => showPrayerPlace(context),
                      child: ListTile(
                        title: Text(context.t('Choose your city')),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    ),
                  ]
                : _content(context),
          ),
        ),
      );

  List<Widget> _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(
        fontSize: 15, height: 1.4, color: scheme.onSurfaceVariant);
    final qibla = qiblaFrom(_place.lat, _place.lng);
    final heading = _heading;
    final facing = heading != null && turnTo(qibla, heading).abs() <= 5;
    return [
      Tile(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: Column(
            children: [
              Text(qiblaText(context, qibla),
                  key: const Key('qibla'),
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(context.t('From {0}', [_place.city]), style: muted),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(
                    painter: _Dial(
                      turn: heading ?? 0,
                      qibla: qibla,
                      facing: facing,
                      letters: [
                        for (final w in ['N', 'E', 'S', 'W']) context.t(w),
                      ],
                      line: scheme.outlineVariant,
                      ink: scheme.onSurface,
                      soft: scheme.onSurfaceVariant,
                      font: DefaultTextStyle.of(context).style.fontFamily,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                  context.t(facing
                      ? 'You are facing the Qibla'
                      : heading != null
                          ? 'Turn until the Kaaba is at the top'
                          : 'North is at the top here'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: facing ? scheme.primary : scheme.onSurface)),
              if (heading == null && _asks) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.explore_outlined),
                  label: Text(context.t('Use the compass')),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
            [
              if (_refused && _asks)
                context.t(
                    'The compass was not allowed. Close the app, open it again and allow it.'),
              if (heading == null && !_asks)
                context.t(
                    'This device gives no compass. Use the direction from north.'),
              if (heading != null || _asks)
                context.t(
                    'Hold the phone flat, away from metal and magnets. A phone compass can be some degrees off.'),
            ].join('\n'),
            style: muted),
      ),
    ];
  }
}

class _Dial extends CustomPainter {
  _Dial({
    required this.turn,
    required this.qibla,
    required this.facing,
    required this.letters,
    required this.line,
    required this.ink,
    required this.soft,
    required this.font,
  });
  final double turn, qibla;
  final bool facing;
  final List<String> letters;
  final Color line, ink, soft;
  final String? font;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.center(Offset.zero);
    final r = size.width / 2 - 14;
    Offset at(double degrees, double far) {
      final a = (degrees - turn - 90) * pi / 180;
      return mid + Offset(cos(a), sin(a)) * far;
    }

    canvas.drawCircle(
        mid,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = facing ? 5 : 2
          ..color = facing ? gold : line);
    for (var d = 0; d < 360; d += 15) {
      canvas.drawLine(
          at(d.toDouble(), r - 4),
          at(d.toDouble(), r - (d % 90 == 0 ? 16 : 10)),
          Paint()
            ..strokeWidth = d % 90 == 0 ? 3 : 1.5
            ..color = d % 90 == 0 ? ink : soft);
    }
    for (final (i, letter) in letters.indexed) {
      final t = TextPainter(
        text: TextSpan(
            text: letter,
            style: TextStyle(
                fontFamily: font,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: i == 0 ? ink : soft)),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, at(i * 90.0, r - 32) - t.size.center(Offset.zero));
      t.dispose();
    }

    // The way to the Kaaba, and the Kaaba at the end of it.
    final head = at(qibla, r - 66);
    canvas.drawLine(
        mid,
        head,
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = gold);
    canvas.drawCircle(mid, 8, Paint()..color = gold);
    final box = Rect.fromCenter(center: head, width: 38, height: 38);
    final shape = RRect.fromRectAndRadius(box, const Radius.circular(5));
    canvas.drawRRect(shape, Paint()..color = const Color(0xFF111111));
    canvas.drawRect(Rect.fromLTWH(box.left, box.top + 9, box.width, 6),
        Paint()..color = gold);
    canvas.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = gold);

    // The top of the phone.
    final top = mid - Offset(0, r + 2);
    canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy + 11)
          ..lineTo(top.dx - 10, top.dy - 8)
          ..lineTo(top.dx + 10, top.dy - 8)
          ..close(),
        Paint()..color = facing ? gold : ink);
  }

  @override
  bool shouldRepaint(_Dial old) =>
      old.turn != turn ||
      old.qibla != qibla ||
      old.facing != facing ||
      old.ink != ink ||
      old.letters.join() != letters.join();
}
