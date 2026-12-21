import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../l10n.dart';
import '../main.dart';
import '../prayer_place.dart';
import '../widgets/prayer_card.dart';
import '../widgets/tile.dart';
import '../wird.dart';

/// The first time the app is opened: the language, the city, and how much to
/// read a day. One touch answers each, and each can be left for later.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen(
      {super.key, required this.controller, required this.onDone});
  final AppController controller;
  final VoidCallback onDone;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _steps = 3;
  int _step = 0;

  AppController get c => widget.controller;

  void _next() {
    if (_step == _steps - 1) return widget.onDone();
    setState(() => _step++);
  }

  Future<void> _city() async {
    await showPrayerPlace(context);
    if (mounted && PrayerPlace.instance.city != null) _next();
  }

  Future<void> _plan(WirdUnit unit, int count) async {
    await c.wird.setGoal(unit, count);
    if (mounted) _next();
  }

  Widget _choice(String key, String title, VoidCallback onTap,
          {String? note, IconData? icon}) =>
      Tile(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          key: Key(key),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          leading:
              icon == null ? null : Icon(icon, size: 26, color: accent(context)),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          subtitle: note == null
              ? null
              : Text(note, style: const TextStyle(fontSize: 14)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );

  List<Widget> _content(BuildContext context) => switch (_step) {
        0 => [
            for (final l in AppLang.values)
              _choice('lang ${l.name}', l.label, () {
                c.setLang(l);
                _next();
              }),
          ],
        1 => [
            _choice('city', context.t('Choose your city'), _city,
                note: context.t('Search it, or let the phone find it.'),
                icon: Icons.place_outlined),
          ],
        _ => [
            for (final (n, days) in const [(1, 604), (2, 302), (5, 121), (20, 31)])
              _choice(
                  'pages $n',
                  context.lang.amount(WirdUnit.page, n),
                  () => _plan(WirdUnit.page, n),
                  note: context.t('The whole Quran in about {0}',
                      [context.lang.days(days)])),
          ],
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (String title, String text) = switch (_step) {
      // before a language is chosen, both
      0 => ('Dooro luqadda\nChoose your language', ''),
      1 => (
          context.t('Where do you live?'),
          context.t('For the prayer times and the Qibla. It stays in this phone.')
        ),
      _ => (
          context.t('How much do you want to read every day?'),
          context.t('Begin with a little. You can change it in Settings.')
        ),
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _step--);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  key: ValueKey(_step),
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 12),
                  children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: deepCard(context),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(Icons.menu_book_outlined,
                            size: 36, color: onDeep),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Maanshe Quran',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 32),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 21,
                            height: 1.3,
                            fontWeight: FontWeight.w700)),
                    if (text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              height: 1.4,
                              color: scheme.onSurfaceVariant)),
                    ],
                    const SizedBox(height: 24),
                    ..._content(context),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    for (var i = 0; i < _steps; i++)
                      Container(
                        width: i == _step ? 22 : 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: i == _step
                              ? accent(context)
                              : strongColor(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    const Spacer(),
                    if (_step > 0)
                      TextButton(
                        key: const Key('later'),
                        style: TextButton.styleFrom(
                            minimumSize: const Size(88, 48)),
                        onPressed: _next,
                        child: Text(context.t('Later'),
                            style: const TextStyle(fontSize: 16)),
                      )
                    else
                      const SizedBox(height: 48),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
