import 'package:flutter/material.dart';

import '../main.dart';

/// The bar with the main sections: the open one has its icon on a pill.
class BottomBar extends StatelessWidget {
  const BottomBar(
      {super.key,
      required this.items,
      required this.selected,
      required this.onSelected,
      this.dots = const {}});
  final List<(IconData, IconData, String)> items; // icon, when open, name
  final int selected;
  final ValueChanged<int> onSelected;

  /// Sections with something waiting: a small dot on the icon.
  final Set<int> dots;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: navColor(Theme.of(context).brightness),
      shape: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (final (i, (icon, open, name)) in items.indexed)
                Expanded(child: _item(context, i, i == selected ? open : icon, name)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int i, IconData icon, String name) {
    final on = i == selected;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = on ? (dark ? gold : brandGreen) : onBarSoft(context);
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelected(i),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  decoration: BoxDecoration(
                    color: on
                        ? color.withValues(alpha: dark ? .16 : .11)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Badge(
                    isLabelVisible: dots.contains(i),
                    smallSize: 9,
                    backgroundColor: accent(context),
                    child: Icon(icon, size: 23, color: color),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(name,
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: 12,
                          color: color,
                          fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
