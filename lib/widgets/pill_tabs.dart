import 'package:flutter/material.dart';

import 'tile.dart';

/// A few choices side by side in one rounded field; the chosen one is filled.
class PillTabs extends StatelessWidget {
  const PillTabs(
      {super.key,
      required this.names,
      required this.selected,
      required this.onSelected});
  final List<String> names;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Row(
          children: [
            for (final (i, name) in names.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  child: Material(
                    color: i == selected ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelected(i),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(name,
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: i == selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: i == selected
                                          ? scheme.onPrimary
                                          : scheme.onSurfaceVariant)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
