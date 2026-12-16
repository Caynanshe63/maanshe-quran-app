import 'dart:js_interop';

@JS('sessionStorage.setItem')
external void _set(JSString key, JSString value);
@JS('sessionStorage.getItem')
external JSString? _get(JSString key);
@JS('sessionStorage.removeItem')
external void _remove(JSString key);

/// Read by web/offline.js: while [busy], a new version waits.
void savePlace(String place, {required bool busy}) {
  try {
    _set('mq-place'.toJS, place.toJS);
    _set('mq-busy'.toJS, (busy ? '1' : '').toJS);
  } catch (_) {} // storage switched off
}

/// The saved place, if the page was loaded again for a new version.
String? takePlace() {
  try {
    if (_get('mq-restore'.toJS) == null) return null;
    _remove('mq-restore'.toJS);
    return _get('mq-place'.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}
