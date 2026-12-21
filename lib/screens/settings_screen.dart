import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../data/arabic.dart';
import '../hifz.dart';
import '../main.dart';
import '../widgets/quran_ink.dart';
import '../widgets/prayer_card.dart';
import '../widgets/tile.dart';
import '../platform/phone.dart';
import '../prayer_notices.dart';
import '../prayer_place.dart';
import 'history_screen.dart';
import 'move_data_sheet.dart';
import 'qibla_screen.dart';
import 'reader_common.dart';
import 'wird_goal_sheet.dart';
import '../data/translation.dart';
import '../l10n.dart';

/// Who made the app: the name on the GitHub profile, and the profile.
const _developer =
    'Abdirahman Mohamud Ahmed (Caynanshe)\ngithub.com/Caynanshe63';

/// Once a month: the data lives only in this phone, a copy keeps it safe.
class _BackupTip extends StatelessWidget {
  const _BackupTip({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      key: const Key('backupTip'),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: strongColor(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.save_outlined, color: accent(context)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(context.t('Keep a copy of your data'),
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: onBar(context))),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
                context.t(
                    'Your plan, days, memorising and bookmarks are only in this phone. Copy them and paste the text in Notes, once a month.'),
                style: TextStyle(
                    fontSize: 14, height: 1.4, color: onBarSoft(context))),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary),
              onPressed: () => showMoveData(context, controller),
              icon: const Icon(Icons.copy),
              label: Text(context.t('Copy my data')),
            ),
          ],
        ),
      ),
    );
  }
}

/// A name in capitals over a card, and the rows in it, a line between.
Widget _group(BuildContext context, List<Widget> rows, {String? title}) {
  final scheme = Theme.of(context).colorScheme;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 16, 10),
          child: Text(title.toUpperCase(),
              style: TextStyle(
                  fontSize: 12.5,
                  letterSpacing: .9,
                  fontWeight: FontWeight.w800,
                  color: accent(context))),
        ),
      Tile(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, r) in rows.indexed) ...[
                if (i > 0 && r is! Slider && r is! Padding &&
                    r is! SizedBox && rows[i - 1] is! Padding)
                  Divider(
                      height: 1,
                      color: scheme.outlineVariant.withValues(alpha: .6)),
                r,
              ],
            ]),
      ),
    ],
  );
}

/// Where the texts are from, and who made the app.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('About'))),
        body: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 24),
          children: [
            _group(context, [
              ListTile(
                title: Text(context.t('Quran text')),
                subtitle: Text(context.t(
                    'Ad-Duri from Abu ‘Amr, text and font of the King Fahd Glorious Quran Printing Complex')),
              ),
              ListTile(
                key: const Key('aboutHafs'),
                title: Text(context.t('Quran text · Hafs')),
                subtitle: Text(context.t(
                    'Hafs from ‘Asim, text and font of the King Fahd Glorious Quran Printing Complex')),
              ),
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
                title: Text(context.t('Adhkar')),
                subtitle: Text(context.t(
                    'Hisn al-Muslim by Sa‘id al-Qahtani (hisnmuslim.com). More to read and learn: lifewithallah.com/dhikr-dua')),
              ),
              ListTile(
                title: Text(context.t('Prayer times')),
                subtitle: Text(context
                    .t('Places from GeoNames (geonames.org), CC BY 4.0')),
              ),
              ListTile(
                key: const Key('developer'),
                title: Text(context.t('Developer')),
                subtitle: const Text(_developer),
              ),
            ]),
          ],
        ),
      );
}

/// A choice between a few, all of them to be seen.
class _Choice<T extends Object> extends StatelessWidget {
  const _Choice(
      {required this.title,
      required this.names,
      required this.value,
      required this.onChanged});
  final String title;
  final Map<T, String> names;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            SegmentedButton<T>(
              showSelectedIcon: false,
              segments: [
                for (final MapEntry(:key, value: name) in names.entries)
                  ButtonSegment(value: key, label: Text(name)),
              ],
              selected: {value},
              onSelectionChanged: (v) => onChanged(v.first),
            ),
          ],
        ),
      );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    Widget group(List<Widget> rows, {String? title}) =>
        _group(context, rows, title: title);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Settings'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([c, c.wird, Hifz.instance]),
        builder: (context, _) {
          final w = c.wird;
          return ListView(
            padding: const EdgeInsets.only(top: 12, bottom: 24),
            children: [
              if (c.backupDue(memorising: Hifz.instance.surahs.isNotEmpty)) ...[
                _BackupTip(controller: c),
                const SizedBox(height: 16),
              ],
              group([
                _Choice<AppLang>(
                  title: context.t('Language'),
                  names: {for (final l in AppLang.values) l: l.label},
                  value: context.lang,
                  onChanged: c.setLang,
                ),
                SwitchListTile(
                  title: Text(context.t('Dark mode')),
                  value: c.dark.value,
                  onChanged: (_) => c.toggleDark(),
                ),
                _Choice<ReadingMode>(
                  title: context.t('Reading mode'),
                  names: {
                    ReadingMode.mushaf: context.t('Mushaf'),
                    ReadingMode.ayah: context.t('Ayah by Ayah'),
                  },
                  value: c.mode,
                  onChanged: c.setMode,
                ),
              ]),
              group(title: context.t('Daily plan'), [
                ListTile(
                  title: Text(context.t('Daily goal and starting place')),
                  subtitle: Text(w.isSet
                      ? context.t('{0} every day',
                          [context.lang.amount(w.unit!, w.count)])
                      : context.t('Not set yet')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showWirdGoal(context, c),
                ),
                ListTile(
                  title: Text(context.t('Best streak: {0}', [w.bestStreak])),
                  subtitle: Text(context.t('Days completed: {0} · Khatmas: {1}',
                      [w.daysTotal, w.khatmas])),
                ),
                ListTile(
                  title: Text(context.t('Reading history')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openHistory(context, c),
                ),
              ]),
              group(title: context.t('Reading'), [
                SwitchListTile(
                  key: const Key('diffSwitch'),
                  title: Text(context.t('Colour where the riwayat differ')),
                  subtitle: Text(context.t('Ad-Duri and Hafs, while reading')),
                  value: c.showDiffs,
                  onChanged: (_) => c.toggleDiffs(),
                ),
                SwitchListTile(
                  key: const Key('meaningSwitch'),
                  title: Text(context.t('Somali translation')),
                  subtitle: Text(context.t('Under each ayah')),
                  value: c.showMeaning,
                  onChanged: (_) => c.toggleMeaning(),
                ),
                // of the reading mode chosen above
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(context.t('Text size'),
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
                if (c.mode == ReadingMode.mushaf)
                  PageZoomRow(controller: c)
                else ...[
                  Slider(
                    value: c.ayahFontSize,
                    min: 18,
                    max: AppController.maxAyahFontSize,
                    divisions: 23,
                    label: '${c.ayahFontSize.round()}',
                    onChanged: c.setAyahFontSize,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(showWasl(c.basmala),
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: quranStyle(context,
                            size: c.ayahFontSize, color: scheme.onSurface)),
                  ),
                ],
                const SizedBox(height: 16),
                InkRow(controller: c),
                const SizedBox(height: 8),
              ]),
              group(title: context.t('Prayer times'), [
                ListTile(
                  title: Text(context.t('City and way of calculation')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showPrayerPlace(context),
                ),
                ListTile(
                  title: Text(context.t('Qibla')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openQibla(context),
                ),
                if (noticesOffered) const _NoticeSwitch(),
              ]),
              group(title: context.t('Your data'), [
                ListTile(
                  title: Text(context.t('Save your data')),
                  subtitle: Text(context.t('Make a copy, or put one back')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showMoveData(context, c),
                ),
              ]),
              group([
                ListTile(
                  key: const Key('about'),
                  title: Text(context.t('About')),
                  subtitle: Text(context.t('Sources and the developer')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const AboutScreen())),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }
}

/// A notice on the phone at each of the five prayers.
class _NoticeSwitch extends StatefulWidget {
  const _NoticeSwitch();

  @override
  State<_NoticeSwitch> createState() => _NoticeSwitchState();
}

class _NoticeSwitchState extends State<_NoticeSwitch> {
  String _state = 'off';
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _run(noticeState);
  }

  Future<void> _run(Future<String> Function() work) async {
    setState(() => _busy = true);
    var state = 'failed';
    try {
      state = await work();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      _state = state;
    });
  }

  Future<void> _change(bool on) async {
    final lang = context.lang;
    if (!on) {
      return _run(() async {
        await turnNoticesOff();
        return 'off';
      });
    }
    final place = PrayerPlace.instance;
    if (!place.loaded) await place.load();
    if (place.city == null) {
      if (mounted) await showPrayerPlace(context);
      return; // the next touch turns them on
    }
    await _run(() => turnNoticesOn(lang));
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
        title: Text(context.t('Prayer notices')),
        subtitle: Text(context.t(switch (_state) {
          'no' =>
            'Works in the app on the home screen of an iPhone with iOS 16.4 or newer.',
          'denied' =>
            'The phone does not allow notices. Allow them in the settings of the phone.',
          'failed' => 'Not connected. Check the internet and try again.',
          _ => 'At each of the five prayers. Needs internet.',
        })),
        value: _state == 'on',
        onChanged: _busy || _state == 'no' ? null : _change,
      );
}
