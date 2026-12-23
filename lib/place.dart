import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'platform/place_store.dart';

/// Where the user is: the tab, and the screen opened over it.
///
/// On the web a new version needs the page to load again (web/offline.js).
/// The place is kept for that moment only, so the user is back where they
/// were; opening the app normally starts at Home.
class Place extends NavigatorObserver {
  static final Place instance = Place();

  // The screens that can be opened again; adhkar are 'dhikr:<group>'.
  static const reader = 'reader';
  static const plan = 'plan'; // the reader with today's part only
  static const tasbih = 'tasbih';
  static const dhikr = 'dhikr:';
  static const history = 'history';
  static const qibla = 'qibla';
  static const hifz = 'hifz';
  static const salah = 'salah';

  /// Marks a screen. Not as the name of the route: that would change the
  /// address of the web page.
  static RouteSettings route(String screen) => RouteSettings(arguments: screen);

  static String? _screen(Route<dynamic>? r) => r?.settings.arguments as String?;

  // Read at once: the first screen that opens saves a new place.
  String? _before = takePlace();

  int tab = 0;

  /// How far the list of the tab is scrolled.
  double scroll = 0;

  /// Which dhikr of the group is shown.
  int item = 0;

  /// The reader is in full screen.
  bool full = false;

  final List<Route<dynamic>> _open = [];

  void update({int? tab, double? scroll, int? item, bool? full}) {
    this.tab = tab ?? this.tab;
    this.scroll = scroll ?? this.scroll;
    this.item = item ?? this.item;
    this.full = full ?? this.full;
    _save();
  }

  void _save() {
    final top = _open.isEmpty ? null : _open.last;
    final screen = _screen(top);
    savePlace(
      jsonEncode({
        'tabs': tab, // the tabs, since Hisn joined Adhkar
        'scroll': scroll,
        'screen': screen,
        'item': item,
        'full': full,
      }),
      // A dialog, a sheet or a menu: the new version waits. Any other screen
      // does not hold it back (typing does, in web/offline.js).
      busy: top is PopupRoute,
    );
  }

  /// A place saved when there were six tabs (Hisn was the fourth).
  static const _sixTabs = {0: 0, 1: 1, 2: 2, 3: 2, 4: 3, 5: 4};

  /// The place before the new version was loaded, once.
  ({int tab, double scroll, String? screen, int item, bool full})? restored() {
    final saved = _before;
    _before = null;
    if (saved == null) return null;
    try {
      final j = jsonDecode(saved) as Map<String, dynamic>;
      return (
        tab: j['tabs'] as int? ?? _sixTabs[j['tab'] as int] ?? 0,
        scroll: (j['scroll'] as num).toDouble(),
        screen: j['screen'] as String?,
        item: j['item'] as int,
        full: j['full'] as bool,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _open.add(route);
    _save();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _closed(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _closed(route);

  void _closed(Route<dynamic> route) {
    _open.remove(route);
    if (_screen(route) case reader || plan) full = false;
    _save();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _open.indexOf(oldRoute);
    if (newRoute != null) {
      i < 0 ? _open.add(newRoute) : _open[i] = newRoute;
    }
    full = false;
    _save();
  }
}
