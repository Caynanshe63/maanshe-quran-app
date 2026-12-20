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

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    // a card with its name at the top, and a sign before each row
    Widget group(List<Widget> rows, {IconData? icon, String? title}) => Tile(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text(title.toUpperCase(),
                      style: TextStyle(
                          fontSize: 12.5,
                          letterSpacing: .8,
                          fontWeight: FontWeight.w700,
                          color: accent(context))),
                ),
              ...rows,
              const SizedBox(height: 4),
            ]));
    Widget sign(IconData i) => IconBadge(i, size: 36);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Settings'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([c, c.wird, Hifz.instance]),
        builder: (context, _) {
          final w = c.wird;
          return ListView(
            padding: const EdgeInsets.only(top: 16, bottom: 24),
            children: [
              if (c.backupDue(memorising: Hifz.instance.surahs.isNotEmpty)) ...[
                _BackupTip(controller: c),
                const SizedBox(height: 16),
              ],
              const _AppCard(),
              group([
                // On: Somali. Off: English.
                SwitchListTile(
                  secondary: sign(Icons.translate_rounded),
                  title: Text(context.t('Language')),
                  subtitle: Text(context.lang.label),
                  value: context.lang == AppLang.so,
                  onChanged: (on) => c.setLang(on ? AppLang.so : AppLang.en),
                ),
                SwitchListTile(
                  secondary: sign(Icons.dark_mode_rounded),
                  title: Text(context.t('Dark mode')),
                  value: c.dark.value,
                  onChanged: (_) => c.toggleDark(),
                ),
                ReadingModeSwitch(controller: c, sign: sign(Icons.chrome_reader_mode_rounded)),
              ]),
              group(title: context.t('Daily plan'), [
                ListTile(
                  leading: sign(Icons.flag_rounded),
                  title: Text(context.t('Daily goal and starting place')),
                  subtitle: Text(w.isSet
                      ? context.t('{0} every day',
                          [context.lang.amount(w.unit!, w.count)])
                      : context.t('Not set yet')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showWirdGoal(context, c),
                ),
                ListTile(
                  leading: sign(Icons.emoji_events_rounded),
                  title: Text(context.t('Best streak: {0}', [w.bestStreak])),
                  subtitle: Text(context.t('Days completed: {0} · Khatmas: {1}',
                      [w.daysTotal, w.khatmas])),
                ),
                ListTile(
                  leading: sign(Icons.history_rounded),
                  title: Text(context.t('Reading history')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openHistory(context, c),
                ),
              ]),
              group(title: context.t('Reading'), [
                SwitchListTile(
                  key: const Key('diffSwitch'),
                  secondary: sign(Icons.compare_arrows_rounded),
                  title: Text(context.t('Colour where the riwayat differ')),
                  subtitle: Text(context.t('Ad-Duri and Hafs, while reading')),
                  value: c.showDiffs,
                  onChanged: (_) => c.toggleDiffs(),
                ),
                SwitchListTile(
                  key: const Key('meaningSwitch'),
                  secondary: sign(Icons.subtitles_rounded),
                  title: Text(context.t('Somali translation')),
                  subtitle: Text(context.t('Under each ayah')),
                  value: c.showMeaning,
                  onChanged: (_) => c.toggleMeaning(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(context.t('Text size (Mushaf)'),
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
                PageZoomRow(controller: c),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(context.t('Text size (Ayah by Ayah)'),
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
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
                const SizedBox(height: 16),
                InkRow(controller: c),
                const SizedBox(height: 8),
              ]),
              group(title: context.t('Prayer times'), [
                ListTile(
                  leading: sign(Icons.location_on_rounded),
                  title: Text(context.t('City and way of calculation')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showPrayerPlace(context),
                ),
                ListTile(
                  leading: sign(Icons.explore_rounded),
                  title: Text(context.t('Qibla')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openQibla(context),
                ),
                if (noticesOffered) const _NoticeSwitch(),
              ]),
              group(title: context.t('Your data'), [
                ListTile(
                  leading: sign(Icons.save_alt_rounded),
                  title: Text(context.t('New icon without losing your data')),
                  subtitle: Text(context.t('Copy your data and put it back')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showMoveData(context, c),
                ),
              ]),
              group(title: context.t('About'), [
                ListTile(
                  leading: sign(Icons.menu_book_rounded),
                  title: Text(context.t('Quran text')),
                  subtitle: Text(context.t(
                      'Ad-Duri from Abu ‘Amr, text and font of the King Fahd Glorious Quran Printing Complex')),
                ),
                ListTile(
                  key: const Key('aboutHafs'),
                  leading: sign(Icons.menu_book_outlined),
                  title: Text(context.t('Quran text · Hafs')),
                  subtitle: Text(context.t(
                      'Hafs from ‘Asim, text and font of the King Fahd Glorious Quran Printing Complex')),
                ),
                ListTile(
                  leading: sign(Icons.subtitles_rounded),
                  title: Text(context.t('Somali translation')),
                  subtitle: Text(context.t(
                      'Somali translation: Abdullah Hasan Yaqoub · QuranEnc.com · {0}',
                      [Translation.version])),
                ),
                ListTile(
                  leading: sign(Icons.format_quote_rounded),
                  title: Text(context.t('Hadith')),
                  subtitle: Text(context.t('HadeethEnc.com · downloaded {0}',
                      ['${context.lang.date(DateTime(2026, 12, 20))} 2026'])),
                ),
                ListTile(
                  leading: sign(Icons.volunteer_activism_rounded),
                  title: Text(context.t('Adhkar')),
                  subtitle: Text(context.t(
                      'Hisn al-Muslim by Sa‘id al-Qahtani (hisnmuslim.com). More to read and learn: lifewithallah.com/dhikr-dua')),
                ),
                ListTile(
                  leading: sign(Icons.schedule_rounded),
                  title: Text(context.t('Prayer times')),
                  subtitle: Text(context
                      .t('Places from GeoNames (geonames.org), CC BY 4.0')),
                ),
                ListTile(
                  key: const Key('developer'),
                  leading: sign(Icons.code_rounded),
                  title: Text(context.t('Developer')),
                  subtitle: const Text(_developer),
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
        secondary: const IconBadge(Icons.notifications_active_rounded, size: 36),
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

/// Off: Mushaf. On: Ayah by Ayah.
class ReadingModeSwitch extends StatelessWidget {
  const ReadingModeSwitch({super.key, required this.controller, this.sign});
  final AppController controller;
  final Widget? sign;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final ayah = controller.mode == ReadingMode.ayah;
          return SwitchListTile(
            secondary: sign,
            title: Text(context.t('Reading mode')),
            subtitle: Text(context.t(ayah ? 'Ayah by Ayah' : 'Mushaf')),
            value: ayah,
            onChanged: (on) =>
                controller.setMode(on ? ReadingMode.ayah : ReadingMode.mushaf),
          );
        },
      );
}

/// The app at the top of the settings: its sign, name and what it holds.
class _AppCard extends StatelessWidget {
  const _AppCard();

  @override
  Widget build(BuildContext context) => Tile(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        color: deepCard(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/icons/icon-512.png',
                    width: 58, height: 58),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Maanshe Quran',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: onDeep)),
                    const SizedBox(height: 2),
                    Text(context.t('Ad-Duri and Hafs · works without internet'),
                        style:
                            const TextStyle(fontSize: 13.5, color: onDeepSoft)),
                  ],
                ),
              ),
              const Text('القرآن',
                  style: TextStyle(
                      fontFamily: arabicUiFont, fontSize: 24, color: gold)),
            ],
          ),
        ),
      );
}
