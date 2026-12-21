import 'package:flutter/material.dart';

import '../main.dart';

/// The button of a heading, at the top of a page.
class TopicChip extends StatelessWidget {
  const TopicChip(this.label,
      {super.key, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          label: Text(label),
          labelStyle: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color:
                  selected ? onGold : Theme.of(context).colorScheme.onSurface),
          selected: selected,
          showCheckmark: false,
          selectedColor: gold,
          onSelected: (_) => onTap(),
        ),
      );
}

/// The name over some hadith or a rule, and how many they are.
class TopicHeading extends StatelessWidget {
  const TopicHeading(this.title, this.count, {super.key});
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Row(
          children: [
            Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                    color: gold, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            if (count case final n?) ...[
              const SizedBox(width: 8),
              CountBadge(n),
            ],
          ],
        ),
      );
}

class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          color: gold.withValues(alpha: .2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('$count',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: accent(context))),
      );
}
