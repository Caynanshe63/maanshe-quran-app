import 'dart:js_interop';

@JS('mqOffline')
external JSString? get _mqOffline;

/// Set by web/offline.js: 'ready' when every file is stored on the phone,
/// otherwise the percentage stored so far. Null when the browser cannot store
/// the app (e.g. some private tabs).
Future<String?> offlineStatus() async => _mqOffline?.toDart;
