import 'package:flutter/material.dart';

import '../data/translation.dart';
import '../l10n.dart';
import '../main.dart';
import '../version.dart';
import '../widgets/tile.dart';

/// Who made the app: the name on the GitHub profile, and the profile.
const _developer =
    'Abdirahman Mohamud Ahmed (Caynanshe)\ngithub.com/Caynanshe63';

/// What the app is for and what is in it, the two texts whose publishers ask
/// to be named, and who made it.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 13, color: scheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('About'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Tile(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: deepCard(context),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.menu_book_outlined,
                            size: 27, color: onDeep),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Maanshe Quran',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800)),
                            Text(versionText(context.lang), style: muted),
                          ],
                        ),
                      ),
                    ],
                  ),
                  for (final p in [
                    context.t(
                        'Maanshe Quran was made so that reading, understanding and memorising the Quran become easy every day, in Somali. Once it is in your phone it works without internet: at home, on a journey, and where there is no connection.'),
                    context.t(
                        'You can read the Quran in two riwayat, Ad-Duri from Abu ‘Amr and Hafs from ‘Asim, page by page as in a mushaf or ayah by ayah with its meaning in Somali. The words in which the two differ are coloured, and a tap shows how the other riwaya reads them. The search finds a Somali or an Arabic word, a surah, an ayah or a page.'),
                    context.t(
                        'The daily plan shares out the Quran in the amount you choose, remembers where you stopped, and counts the days you kept to it. Memorising goes in small lessons, and tells you when each ayah is to be reviewed, so that it is not forgotten. If you do not read Arabic yet, there are lessons from the first letter on.'),
                    context.t(
                        'For the rest of the day there are the prayer times, the Qibla and a record of your prayers, the adhkar of the morning and the evening, many duas, a tasbih, hadith in Somali with their explanation, and the rulings of purity, prayer, fasting and zakat in short. You can bookmark an ayah, write a note to it, and share it with others.'),
                    context.t(
                        'There are no advertisements, and no account is needed. Your plan, notes and bookmarks stay in your phone.'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(p,
                          style: const TextStyle(fontSize: 16, height: 1.55)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Tile(
            child: Column(
              children: [
                ListTile(
                  title: Text(context.t('Somali translation')),
                  subtitle: Text(context.t(
                      'Somali translation: Abdullah Hasan Yaqoub · QuranEnc.com · {0}',
                      [Translation.version])),
                ),
                ListTile(
                  title: Text(context.t('Hadith')),
                  subtitle: Text(context.t(
                      'Hadith in Somali, translated and explained: HadeethEnc.com')),
                ),
                ListTile(
                  title: Text(context.t('Rulings')),
                  subtitle: Text(context.t(
                      'After two books of the Shafi‘i school: Safinat an-Naja and Matn Abi Shuja')),
                ),
                ListTile(
                  key: const Key('developer'),
                  title: Text(context.t('Developer')),
                  subtitle: const Text(_developer),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // The licence of the list of towns asks for this line.
          Text(context.t('Places from GeoNames (geonames.org), CC BY 4.0'),
              textAlign: TextAlign.center,
              style: muted.copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}

/// What cannot be seen at a glance: where to touch, and what it does.
class HowToScreen extends StatelessWidget {
  const HowToScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final parts = [
      (
        context.t('Reading'),
        [
          (
            Icons.touch_app_outlined,
            context.t('Tap an ayah'),
            context.t('Bookmark it, write a note, copy its meaning or share it.')
          ),
          (
            Icons.format_color_text,
            context.t('Tap a coloured word'),
            context.t('It shows how the other riwaya reads it.')
          ),
          (
            Icons.arrow_drop_down_circle_outlined,
            context.t('Tap the name of the surah'),
            context.t('Choose another surah without going back.')
          ),
          (
            Icons.more_vert,
            context.t('The three dots'),
            context.t('Read the same ayah in the other riwaya, search, or see your notes.')
          ),
          (
            Icons.format_size,
            context.t('The letters at the top'),
            context.t('Text size, full screen, and page by page or ayah by ayah.')
          ),
          (
            Icons.play_circle_outline,
            context.t('The play button'),
            context.t('The pages turn by themselves, at the speed you choose.')
          ),
        ]
      ),
      (
        context.t('Home'),
        [
          (
            Icons.check_circle_outline,
            context.t('Tap a prayer time'),
            context.t('It is marked as prayed. Another tap takes the mark away.')
          ),
          (
            Icons.schedule_rounded,
            context.t('The small time under it'),
            context.t('The iqama. Tap the prayer card, then Adhan and iqama, to make the times those of your mosque.')
          ),
          (
            Icons.local_fire_department_outlined,
            context.t('Tap the days in a row'),
            context.t('The calendar of what you read each day.')
          ),
          (
            Icons.search,
            context.t('Search the Quran'),
            context.t('Write a word in Somali or Arabic, the name of a surah, an ayah or a page.')
          ),
        ]
      ),
      (
        context.t('Your data'),
        [
          (
            Icons.save_outlined,
            context.t('Save your data'),
            context.t('Once a month copy your data in Settings and paste it in Notes. If the phone is lost, it is not.')
          ),
        ]
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.t('How to use the app'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 8, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          for (final (name, tips) in parts) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
              child: Text(name,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: accent(context))),
            ),
            Tile(
              child: Column(
                children: [
                  for (final (icon, title, text) in tips)
                    ListTile(
                      leading: Icon(icon, color: accent(context)),
                      title: Text(title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      subtitle: Text(text,
                          style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: scheme.onSurfaceVariant)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
