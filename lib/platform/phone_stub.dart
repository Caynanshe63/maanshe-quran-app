import 'dart:typed_data';

/// The compass and the notices of the prayer times exist in the web app only.
bool get compassAsks => false;
Future<bool> startCompass(void Function(double heading) onHeading) async =>
    false;
void stopCompass() {}

/// Sharing a picture goes through the browser.
const canShare = false;
Future<bool> sharePicture(Uint8List png, String name) async => false;

const canShareLink = false;
Future<bool> shareLink(String url, String title) async => false;

const canNotify = false;
Future<String> noticeState() async => 'no';
Future<String> noticesOn(String server, String list, String mark) async => 'no';
Future<void> noticesOff(String server) async {}
Future<void> renewNotices(String server, String list, String mark) async {}
void useOwnBack() {}
void keepAwake(bool on) {}
