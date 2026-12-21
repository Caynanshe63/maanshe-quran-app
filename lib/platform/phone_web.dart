import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

// web/phone.js
@JS('mqPhone.compass.asks')
external bool _asks();
@JS('mqPhone.compass.start')
external JSPromise<JSBoolean> _start(JSFunction onHeading);
@JS('mqPhone.compass.stop')
external void _stop();
@JS('mqPhone.awake.set')
external void _awake(bool on);
@JS('mqPhone.share.able')
external bool _shareAble();
@JS('mqPhone.share.picture')
external JSPromise<JSBoolean> _share(JSUint8Array png, String name);
@JS('mqPhone.share.canLink')
external bool _canLink();
@JS('mqPhone.share.link')
external JSPromise<JSBoolean> _shareLink(String url, String title);
@JS('mqPhone.ownBack')
external bool get _ownBack;
@JS('mqPhone.notices.state')
external JSPromise<JSString> _state();
@JS('mqPhone.notices.on')
external JSPromise<JSString> _on(String server, String list, String mark);
@JS('mqPhone.notices.off')
external JSPromise<JSAny?> _off(String server);
@JS('mqPhone.notices.renew')
external JSPromise<JSAny?> _renew(String server, String list, String mark);

/// The iPhone lets the app use the compass only after a question.
bool get compassAsks => _asks();

/// Calls [onHeading] with the degrees from north to the top of the phone.
/// False when it is not allowed. A phone without a compass stays silent.
Future<bool> startCompass(void Function(double heading) onHeading) async =>
    (await _start(((JSNumber h) => onHeading(h.toDartDouble)).toJS).toDart)
        .toDart;
void stopCompass() => _stop();

/// The phone's own sheet for sharing. False when nothing was shared.
bool get canShare => _shareAble();
Future<bool> sharePicture(Uint8List png, String name) async =>
    (await _share(png.toJS, name).toDart).toDart;

bool get canShareLink => _canLink();
Future<bool> shareLink(String url, String title) async =>
    (await _shareLink(url, title).toDart).toDart;

const canNotify = true;
Future<String> noticeState() async => (await _state().toDart).toDart;
Future<String> noticesOn(String server, String list, String mark) async =>
    (await _on(server, list, mark).toDart).toDart;
Future<void> noticesOff(String server) => _off(server).toDart;
Future<void> renewNotices(String server, String list, String mark) =>
    _renew(server, list, mark).toDart;

/// On the home screen of an iPhone: no entry in the browser's history, so
/// that a swipe from the edge is the app's alone. Before anything else.
void useOwnBack() {
  if (_ownBack) ui_web.urlStrategy = null;
}

/// Keeps the screen on while the Quran moves by itself.
void keepAwake(bool on) => _awake(on);
