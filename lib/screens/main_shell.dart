import 'dart:async';

import 'package:flutter/material.dart';

import '../hifz.dart';

import '../app_controller.dart';
import 'adhkar_screen.dart';
import 'bookmarks_screen.dart';
import 'hifz_screen.dart';
import 'hisn_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'qibla_screen.dart';
import 'quran_tab.dart';
import 'salah_screen.dart';
import 'settings_screen.dart';
import '../l10n.dart';
import '../widgets/bottom_bar.dart';
import '../place.dart';
import '../prayer_notices.dart';
import '../prayer_place.dart';
import 'reader_common.dart';

/// The six main sections with the navigation bar at the bottom.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.controller});
  final AppController controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _tab = 0;
  int _bookmarkVisits = 0;
  final _opened = {0}; // the tabs that are built
  final _pages = <int, Widget>{};
  Timer? _ahead;

  /// The same widget each time: changing the tab then builds nothing again.
  Widget _page(int i) {
    final c = widget.controller;
    return _pages[i] ??= switch (i) {
      0 => HomeScreen(controller: c, onTab: _open),
      1 => QuranTab(controller: c),
      2 => const AdhkarScreen(),
      3 => const HisnScreen(),
      4 => BookmarksScreen(controller: c, visit: _bookmarkVisits),
      _ => SettingsScreen(controller: c),
    };
  }

  /// Builds the other tabs one by one while nothing is touched, so that they
  /// are there when they are opened.
  void _buildAhead() {
    _ahead = Timer.periodic(const Duration(milliseconds: 700), (timer) {
      final next = [1, 2, 4, 5, 3].where((i) => !_opened.contains(i));
      if (next.isEmpty) {
        timer.cancel();
      } else if (!_touched && (ModalRoute.isCurrentOf(context) ?? true)) {
        setState(() => _opened.add(next.first));
      }
    });
  }

  bool _touched = false; // a finger is on the screen
  final _scrolls = [for (var i = 0; i < 6; i++) ScrollController()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.wird.refreshDay();
    Hifz.instance.loadOnce();
    _restore();
    _buildAhead();
    _renewNotices();
    PrayerPlace.instance.addListener(_renewNotices);
    widget.controller.lang.addListener(_renewNotices);
  }

  /// Back to where the user was when a new version was loaded.
  Future<void> _restore() async {
    final was = Place.instance.restored();
    if (was == null) return;
    final tab = was.tab.clamp(0, 5);
    if (tab == 4) {
      _bookmarkVisits++;
    } else {
      _scrolls[tab].dispose();
      _scrolls[tab] = ScrollController(initialScrollOffset: was.scroll);
    }
    _tab = tab;
    _opened.add(tab);
    Place.instance.update(tab: tab, scroll: was.scroll);

    final c = widget.controller, screen = was.screen;
    if (screen == null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (screen == Place.reader || screen == Place.plan) {
      await openReader(context, c,
          sura: c.position.sura,
          aya: c.position.aya,
          wird: screen == Place.plan && c.wird.isOpen,
          full: was.full);
    } else if (screen == Place.history) {
      openHistory(context, c);
    } else if (screen == Place.hifz) {
      openHifz(context, c);
    } else if (screen == Place.salah) {
      openSalah(context);
    } else if (screen == Place.qibla) {
      openQibla(context);
    } else if (screen == Place.tasbih) {
      openTasbih(context);
    } else if (screen.startsWith(Place.dhikr)) {
      final id = screen.substring(Place.dhikr.length);
      final all = await loadAdhkar(id.startsWith('hisn') ? 'hisn' : 'adhkar');
      final g = all.where((g) => g.id == id).firstOrNull;
      if (g == null || !mounted) return;
      await Navigator.of(context)
          .push(dhikrRoute(g, g.items.elementAtOrNull(was.item)));
    }
  }

  void _renewNotices() => renewNoticeList(widget.controller.lang.value);

  @override
  void dispose() {
    _ahead?.cancel();
    PrayerPlace.instance.removeListener(_renewNotices);
    widget.controller.lang.removeListener(_renewNotices);
    for (final s in _scrolls) {
      s.dispose();
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.wird.refreshDay();
      _renewNotices();
    }
  }

  void _open(int tab) {
    setState(() {
      _tab = tab;
      _opened.add(tab);
      if (tab == 4) {
        _bookmarkVisits++; // reload the list
        _pages.remove(4);
      }
    });
    final s = _scrolls[tab];
    Place.instance
        .update(tab: tab, scroll: tab != 4 && s.hasClients ? s.offset : 0);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _open(0);
      },
      child: Scaffold(
        body: Listener(
          onPointerDown: (_) => _touched = true,
          onPointerUp: (_) => _touched = false,
          onPointerCancel: (_) => _touched = false,
          child: NotificationListener<ScrollEndNotification>(
          onNotification: (n) {
            if (n.metrics.axis == Axis.vertical) {
              Place.instance.update(scroll: n.metrics.pixels);
            }
            return false;
          },
          child: IndexedStack(
            index: _tab,
            children: [
              for (var i = 0; i < 6; i++)
                if (!_opened.contains(i))
                  const SizedBox.shrink()
                else
                  PrimaryScrollController(
                    controller: _scrolls[i],
                    automaticallyInheritForPlatforms:
                        TargetPlatform.values.toSet(),
                    child: RepaintBoundary(child: _page(i)),
                  ),
            ],
          ),
        ),
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: Listenable.merge(
              [widget.controller, widget.controller.wird, Hifz.instance]),
          builder: (context, _) => BottomBar(
          selected: _tab,
          // a dot on Settings when a copy of the data is due
          dots: {
            if (widget.controller
                .backupDue(memorising: Hifz.instance.surahs.isNotEmpty))
              5,
          },
          onSelected: _open,
          items: [
            (Icons.home_outlined, Icons.home, context.t('Home')),
            (Icons.menu_book_outlined, Icons.menu_book, context.t('Quran')),
            (
              Icons.wb_twilight_outlined,
              Icons.wb_twilight,
              context.t('Adhkar')
            ),
            (Icons.shield_outlined, Icons.shield, context.t('Hisn')),
            (Icons.bookmark_border, Icons.bookmark, context.t('Bookmarks')),
            (Icons.settings_outlined, Icons.settings, context.t('Settings')),
          ],
        ),
        ),
      ),
    );
  }
}
