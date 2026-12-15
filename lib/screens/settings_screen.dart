import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../main.dart' show quranFont;
import '../widgets/offline_badge.dart';
import 'quran_tab.dart';
import 'wird_goal_sheet.dart';
import '../l10n.dart';

/// Asks for the interface language (from the globe on the home page).
Future<void> pickLanguage(BuildContext context, AppController c) async {
  final l = await showDialog<AppLang>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Luqadda · Language'),
      children: [
        for (final l in AppLang.values)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: Text(l.label, style: const TextStyle(fontSize: 18)),
            trailing: l == c.lang.value ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(ctx, l),
          ),
      ],
    ),
  );
  if (l != null) await c.setLang(l);
}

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
      appBar: AppBar(title: Text(context.t('Settings'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([c, c.wird]),
        builder: (context, _) {
          final w = c.wird;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              heading(context.t('Language')),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<AppLang>(
                  segments: [
                    for (final l in AppLang.values)
                      ButtonSegment(value: l, label: Text(l.label)),
                  ],
                  selected: {context.lang},
                  onSelectionChanged: (v) => c.setLang(v.first),
                ),
              ),
              heading(context.t('Daily wird')),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(context.t('Daily goal and starting place')),
                subtitle: Text(w.isSet
                    ? context.t('{0} every day',
                        [context.lang.amount(w.unit!, w.count)])
                    : context.t('Not set yet')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showWirdGoal(context, c),
              ),
              ListTile(
                leading: const Icon(Icons.local_fire_department_outlined),
                title: Text(context.t('Best streak: {0}', [w.bestStreak])),
                subtitle: Text(context.t('Days completed: {0} · Khatmas: {1}',
                    [w.daysTotal, w.khatmas])),
              ),
              heading(context.t('Reading')),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ReadingModeButtons(controller: c),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(context.t('Text size (Ayah by Ayah)'),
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
              heading(context.t('Appearance')),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(context.t('Dark mode')),
                value: c.dark.value,
                onChanged: (_) => c.toggleDark(),
              ),
              heading(context.t('About')),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(context.t('Quran text')),
                subtitle: Text(context.t('As-Susi from Abu ‘Amr, text and font of the King Fahd Glorious Quran Printing Complex')),
              ),
              ListTile(
                leading: const Icon(Icons.wb_twilight_outlined),
                title: Text(context.t('Adhkar')),
                subtitle: Text(context.t('Hisn al-Muslim by Sa‘id al-Qahtani (hisnmuslim.com). More to read and learn: lifewithallah.com/dhikr-dua')),
              ),
              const OfflineBadge(),
            ],
          );
        },
      ),
    );
  }
}
