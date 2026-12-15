import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../main.dart' show quranFont;
import '../widgets/offline_badge.dart';
import 'quran_tab.dart';
import 'wird_goal_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    Widget heading(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
          child: Text(t,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary)),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: Listenable.merge([c, c.wird]),
        builder: (context, _) {
          final w = c.wird;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              heading('Daily wird'),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Daily goal and starting place'),
                subtitle: Text(w.isSet ? '${w.goal} every day' : 'Not set yet'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showWirdGoal(context, c),
              ),
              ListTile(
                leading: const Icon(Icons.local_fire_department_outlined),
                title: Text('Best streak: ${w.bestStreak}'),
                subtitle: Text('Days completed: ${w.daysTotal}'
                    ' · Khatmas: ${w.khatmas}'),
              ),
              heading('Reading'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ReadingModeButtons(controller: c),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text('Text size (Ayah by Ayah)',
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              ),
              Slider(
                value: c.ayahFontSize,
                min: 18,
                max: 44,
                divisions: 13,
                label: '${c.ayahFontSize.round()}',
                onChanged: c.setAyahFontSize,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(c.basmala,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: quranFont, fontSize: c.ayahFontSize)),
              ),
              heading('Appearance'),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark mode'),
                value: c.dark.value,
                onChanged: (_) => c.toggleDark(),
              ),
              heading('About'),
              const ListTile(
                leading: Icon(Icons.menu_book_outlined),
                title: Text('Quran text'),
                subtitle: Text("As-Susi from Abu 'Amr, text and font of the "
                    'King Fahd Glorious Quran Printing Complex'),
              ),
              const ListTile(
                leading: Icon(Icons.wb_twilight_outlined),
                title: Text('Adhkar'),
                subtitle: Text("Hisn al-Muslim by Sa'id al-Qahtani "
                    '(hisnmuslim.com). More to read and learn: '
                    'lifewithallah.com/dhikr-dua'),
              ),
              const OfflineBadge(),
            ],
          );
        },
      ),
    );
  }
}
