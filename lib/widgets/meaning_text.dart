import 'package:flutter/material.dart';

import '../data/translation.dart';
import '../l10n.dart';

/// The Somali meaning of an ayah, and its footnotes in smaller letters. With
/// [sura] each meaning starts with the Hafs ayah it belongs to: Ad-Duri
/// counts the ayat differently.
class MeaningText extends StatelessWidget {
  const MeaningText(this.meanings, {super.key, this.sura});
  final List<Meaning> meanings;
  final int? sura;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final soft =
        TextStyle(fontSize: 13, height: 1.45, color: scheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in meanings) ...[
          Text.rich(
            TextSpan(children: [
              if (sura != null)
                TextSpan(
                    text: '(${context.t('Hafs')} $sura:${m.aya}) ',
                    style: TextStyle(
                        fontSize: 13, color: scheme.onSurfaceVariant)),
              TextSpan(text: m.text),
            ]),
            style:
                TextStyle(fontSize: 16, height: 1.55, color: scheme.onSurface),
          ),
          if (m.footnotes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Text(m.footnotes.trim(), style: soft),
            ),
        ],
      ],
    );
  }
}

/// Who translated, from where, which version: QuranEnc asks for it.
class MeaningCredit extends StatelessWidget {
  const MeaningCredit({super.key});

  @override
  Widget build(BuildContext context) => Text(
        context.t(
            'Somali translation: Abdullah Hasan Yaqoub · QuranEnc.com · {0}',
            [Translation.version]),
        textAlign: TextAlign.center,
        style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
}
