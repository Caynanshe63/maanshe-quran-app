import 'package:flutter/material.dart';

import '../main.dart';

/// The bar with the main sections: brown, the open one on a light field.
class BottomBar extends StatelessWidget {
  const BottomBar(
      {super.key,
      required this.items,
      required this.selected,
      required this.onSelected});
  final List<(IconData, IconData, String)> items; // icon, when open, name
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: barColor(Theme.of(context).brightness),
      borderRadius: const BorderRadius.vertical(top: barCorners),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 7, 6, 7),
          child: Row(
            children: [
              for (final (i, (icon, open, name)) in items.indexed)
                Expanded(child: _item(i, i == selected ? open : icon, name)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData icon, String name) {
    final on = i == selected;
    final color = on ? const Color(0xFF4A3026) : const Color(0xFFEBD6C2);
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? brandPeach : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelected(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 23, color: color),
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
