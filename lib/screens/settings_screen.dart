import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
import 'about_screen.dart';
import 'move_data_sheet.dart';
import 'reader_common.dart';
import 'wird_goal_sheet.dart';
import '../l10n.dart';
import '../version.dart';

/// Where the app is, to send to a friend.
const _address = 'https://caynanshe63.github.io/maanshe-quran-app/';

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

/// A card with rows, a line between.
Widget _group(BuildContext context, List<Widget> rows) {
  final scheme = Theme.of(context).colorScheme;
  return Tile(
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
                  ButtonSegment(
                      value: key,
                      label: Text(name, textAlign: TextAlign.center)),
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

  /// The sheet of the phone; where there is none, the address is copied.
  Future<void> _share(BuildContext context) async {
    if (canShareLink) {
      await shareLink(_address, 'Maanshe Quran');
      return;
    }
    final bar = ScaffoldMessenger.of(context);
    final said = context.t('The address of the app is copied');
    try {
      await Clipboard.setData(const ClipboardData(text: _address));
    } catch (_) {
      return; // the browser does not allow it
    }
    bar
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(said), duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    Widget row(String key, IconData icon, String title, String? now,
            VoidCallback onTap) =>
        ListTile(
          key: Key(key),
          leading: Icon(icon, color: accent(context)),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          subtitle: now == null ? null : Text(now),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Settings'))),
      body: ListenableBuilder(
        listenable: Listenable.merge(
            [c, c.wird, Hifz.instance, PrayerPlace.instance]),
        builder: (context, _) {
          final w = c.wird;
          final copied = c.backupDay;
          return ListView(
            padding: const EdgeInsets.only(top: 6, bottom: 24),
            children: [
              if (c.backupDue(memorising: Hifz.instance.surahs.isNotEmpty)) ...[
                const SizedBox(height: 6),
                _BackupTip(controller: c),
                const SizedBox(height: 16),
              ],
              _group(context, [
                _Choice<AppLang>(
                  title: context.t('Language'),
                  names: {for (final l in AppLang.values) l: l.label},
                  value: context.lang,
                  onChanged: c.setLang,
                ),
                _Choice<Look>(
                  title: context.t('Colours'),
                  names: {
                    Look.light: context.t('Light'),
                    Look.dark: context.t('Dark'),
                    Look.phone: context.t('As the phone'),
                  },
                  value: c.look,
                  onChanged: c.setLook,
                ),
              ]),
              _group(context, [
                row('reading', Icons.menu_book_outlined, context.t('Reading'),
                    context.t(c.mode == ReadingMode.mushaf
                        ? 'Mushaf'
                        : 'Ayah by Ayah'),
                    () => open(_ReadingSettings(controller: c))),
                row(
                    'plan',
                    Icons.flag_outlined,
                    context.t('Daily plan'),
                    w.isSet
                        ? context.t('{0} every day',
                            [context.lang.amount(w.unit!, w.count)])
                        : context.t('Not set yet'),
                    () => showWirdGoal(context, c)),
                row(
                    'city',
                    Icons.schedule_outlined,
                    context.t('Prayer times and iqama'),
                    PrayerPlace.instance.city ?? context.t('Not set yet'),
                    () => showPrayerPlace(context)),
                if (noticesOffered) const _NoticeSwitch(),
                row(
                    'backup',
                    Icons.save_outlined,
                    context.t('Save your data'),
                    copied == null
                        ? context.t('No copy was made yet')
                        : context.t(
                            'Last copy: {0}', [context.lang.date(copied)]),
                    () => showMoveData(context, c)),
              ]),
              _group(context, [
                row('howTo', Icons.help_outline,
                    context.t('How to use the app'), null,
                    () => open(const HowToScreen())),
                row('shareApp', Icons.ios_share, context.t('Share the app'),
                    null, () => _share(context)),
                row('about', Icons.info_outline, context.t('About'),
                    versionText(context.lang),
                    () => open(const AboutScreen())),
              ]),
            ],
          );
        },
      ),
    );
  }
}

/// How the Quran is shown; most of it can be changed while reading too.
class _ReadingSettings extends StatelessWidget {
  const _ReadingSettings({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Reading'))),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(top: 6, bottom: 24),
          children: [
            _group(context, [
              _Choice<ReadingMode>(
                title: context.t('Reading mode'),
                names: {
                  ReadingMode.mushaf: context.t('Mushaf'),
                  ReadingMode.ayah: context.t('Ayah by Ayah'),
                },
                value: c.mode,
                onChanged: c.setMode,
              ),
              // the size of the mode chosen above, and how it looks
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(context.t('Text size'),
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              ),
              if (c.mode == ReadingMode.mushaf)
                PageZoomRow(controller: c)
              else
                Slider(
                  value: c.ayahFontSize,
                  min: 18,
                  max: AppController.maxAyahFontSize,
                  divisions: 23,
                  label: '${c.ayahFontSize.round()}',
                  onChanged: c.setAyahFontSize,
                ),
              Padding(
                key: const Key('sample'),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(showWasl(c.basmala),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: quranStyle(context,
                        size: c.mode == ReadingMode.mushaf
                            ? 21 * c.pageZoom
                            : c.ayahFontSize,
                        color: scheme.onSurface)),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                key: const Key('meaningSwitch'),
                title: Text(context.t('Somali translation')),
                subtitle: Text(context.t('Under each ayah')),
                value: c.showMeaning,
                onChanged: (_) => c.toggleMeaning(),
              ),
              SwitchListTile(
                key: const Key('diffSwitch'),
                title: Text(context.t('Colour where the riwayat differ')),
                subtitle: Text(context.t('Ad-Duri and Hafs, while reading')),
                value: c.showDiffs,
                onChanged: (_) => c.toggleDiffs(),
              ),
              SwitchListTile(
                key: const Key('nightSwitch'),
                title: Text(context.t('Night reading')),
                subtitle: Text(context.t(
                    'A dark page and soft letters, for reading in the dark')),
                value: c.nightReading,
                onChanged: (_) => c.toggleNightReading(),
              ),
            ]),
          ],
        ),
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
