import 'package:flutter/material.dart';

import '../main.dart';

/// The bar with the main sections: the open one is gold, with a line above.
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
    final color = on ? accent(context) : onBarSoft(context);
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelected(i),
          child: Container(
            padding: const EdgeInsets.fromLTRB(0, 9, 0, 9),
            decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(
                      color: on ? accent(context) : Colors.transparent, width: 3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Badge(
                  isLabelVisible: dots.contains(i),
                  smallSize: 9,
                  backgroundColor: accent(context),
                  child: Icon(icon, size: 23, color: color),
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
