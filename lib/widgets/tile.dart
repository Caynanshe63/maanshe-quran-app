import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../main.dart';

/// A card on the page; all lists and cards are made of it. By day a warm
/// white card with a soft shadow and a fine line, at night a dark one that
/// is a shade lighter at the top, with a thin golden line.
class Tile extends StatelessWidget {
  const Tile(
      {super.key, required this.child, this.color, this.onTap, this.margin});
  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  static const radius = 18.0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = color ?? tileColor(context);
    final shape = BorderRadius.circular(radius);
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          // a coloured card is flat; the plain one a shade lighter on top
          color: color != null ? base : null,
          gradient: color != null
              ? null
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(base, Colors.white, dark ? .035 : .3)!,
                    base,
                  ],
                ),
          border: Border.all(
              color: dark
                  ? gold.withValues(alpha: .13)
                  : const Color(0xFFE9DCC6).withValues(alpha: .9)),
          boxShadow: dark
              ? null
              : [
                  BoxShadow(
                      color: const Color(0xFF6F4521).withValues(alpha: .08),
                      blurRadius: 14,
                      offset: const Offset(0, 4)),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: shape,
          clipBehavior: Clip.antiAlias,
          child: onTap == null ? child : InkWell(onTap: onTap, child: child),
        ),
      ),
    );
  }
}

/// A rounded square with an icon in gold, at the start of a card or a row.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 42});
  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? accent(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.withValues(alpha: .26), c.withValues(alpha: .12)],
        ),
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Icon(icon, size: size * .55, color: c),
    );
  }
}

/// The name at the top of a card: an icon and a title.
class CardHeading extends StatelessWidget {
  const CardHeading(this.icon, this.title, {super.key, this.trailing});
  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IconBadge(icon, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          if (trailing != null) trailing!,
        ],
      );
}

/// The number of a surah or a chapter in an eight-pointed star, as the
/// ayah signs of a mushaf; a check mark when it is done.
class NumberBox extends StatelessWidget {
  const NumberBox(this.number, {super.key, this.done = false});
  final String number;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = accent(context);
    Widget square(double turn) => Transform.rotate(
          angle: turn,
          child: Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: done ? gold : scheme.primaryContainer,
              border: Border.all(
                  color: done ? gold : line.withValues(alpha: .7), width: 1.3),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        );
    return SizedBox.square(
      dimension: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          square(0),
          square(math.pi / 4),
          // the second square covers the first one's line in the middle
          Container(
            width: 27,
            height: 27,
            decoration: BoxDecoration(
              color: done ? gold : scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
          ),
          done
              ? const Icon(Icons.check, size: 20, color: onGold)
              : Text(number,
                  style: TextStyle(
                      fontSize: number.length > 2 ? 12 : 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer)),
        ],
      ),
    );
  }
}
