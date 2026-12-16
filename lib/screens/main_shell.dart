import 'package:flutter/material.dart';

import '../app_controller.dart';
import 'adhkar_screen.dart';
import 'bookmarks_screen.dart';
import 'hisn_screen.dart';
import 'home_screen.dart';
import 'quran_tab.dart';
import 'settings_screen.dart';
import '../l10n.dart';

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
  bool _hisn = false; // the book is read when first opened

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.wird.refreshDay();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.wird.refreshDay();
    }
  }

  void _open(int tab) => setState(() {
        _tab = tab;
        if (tab == 3) _hisn = true;
        if (tab == 4) _bookmarkVisits++; // reload the list
      });

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _open(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            HomeScreen(controller: c, onOpenTab: _open),
            QuranTab(controller: c),
            const AdhkarScreen(),
            if (_hisn) const HisnScreen() else const SizedBox.shrink(),
            BookmarksScreen(key: ValueKey(_bookmarkVisits), controller: c),
            SettingsScreen(controller: c),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _open,
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: context.t('Home')),
            NavigationDestination(
                icon: const Icon(Icons.menu_book_outlined),
                selectedIcon: const Icon(Icons.menu_book),
                label: context.t('Quran')),
            NavigationDestination(
                icon: const Icon(Icons.wb_twilight_outlined),
                selectedIcon: const Icon(Icons.wb_twilight),
                label: context.t('Adhkar')),
            NavigationDestination(
                icon: const Icon(Icons.shield_outlined),
                selectedIcon: const Icon(Icons.shield),
                label: context.t('Hisn')),
            NavigationDestination(
                icon: const Icon(Icons.bookmark_border),
                selectedIcon: const Icon(Icons.bookmark),
                label: context.t('Bookmarks')),
            NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings),
                label: context.t('Settings')),
          ],
        ),
      ),
    );
  }
}
