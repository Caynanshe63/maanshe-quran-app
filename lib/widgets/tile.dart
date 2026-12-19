import 'package:flutter/material.dart';

import '../main.dart';

/// A card on the page; all lists and cards are made of it. By day a white
/// card with a soft shadow, at night a dark one with a thin line.
class Tile extends StatelessWidget {
  const Tile(
      {super.key, required this.child, this.color, this.onTap, this.margin});
  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin ?? EdgeInsets.zero,
        child: Material(
          color: color ?? tileColor(context),
          elevation:
              Theme.of(context).brightness == Brightness.dark ? 0 : 1.5,
          shadowColor: Colors.black.withValues(alpha: .35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: Theme.of(context).brightness == Brightness.dark
                ? BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: onTap == null ? child : InkWell(onTap: onTap, child: child),
        ),
      );
}

/// The number of a surah or a chapter, or a check mark when it is done.
class NumberBox extends StatelessWidget {
  const NumberBox(this.number, {super.key, this.done = false});
  final String number;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? gold : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: done
          ? const Icon(Icons.check, color: onGold)
          : Text(number,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: scheme.onPrimaryContainer)),
    );
  }
}
