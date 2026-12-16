import 'dart:js_interop';

@JS('localStorage.setItem')
external void _store(JSString key, JSString value);

/// The start page is dark too, so it does not light up at night.
void saveStartupDark(bool dark) {
  try {
    _store('mq-dark'.toJS, (dark ? '1' : '').toJS);
  } catch (_) {}
}

/// The start page (web/offline.js) shows its messages in this language.
void saveStartupLanguage(String code) {
  try {
    _store('mq-lang'.toJS, code.toJS);
  } catch (_) {} // storage switched off
}
