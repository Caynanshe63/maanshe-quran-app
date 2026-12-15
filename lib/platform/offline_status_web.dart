import 'dart:js_interop';

@JS('mqOffline')
external JSString? get _mqOffline;

/// Set by web/offline.js: 'ready' when every file is stored on the phone,
/// otherwise the percentage stored so far. Null when the browser cannot store
/// the app (e.g. some private tabs).
Future<String?> offlineStatus() async => _mqOffline?.toDart;

@JS('localStorage.setItem')
external void _store(JSString key, JSString value);

/// The start page (web/offline.js) shows its messages in this language.
void saveStartupLanguage(String code) {
  try {
    _store('mq-lang'.toJS, code.toJS);
  } catch (_) {} // storage switched off
}
