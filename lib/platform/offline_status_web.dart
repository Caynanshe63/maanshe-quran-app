import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// 'ready' when every file is stored on the phone, 'installing' while the
/// service worker is still downloading, 'missing' when offline storage is not
/// available (e.g. a private browser tab).
Future<String?> offlineStatus() async {
  final sw = web.window.navigator.serviceWorker;
  try {
    await sw.ready.toDart.timeout(const Duration(seconds: 3));
  } catch (_) {
    return 'installing';
  }
  final ctrl = sw.controller;
  if (ctrl == null) return 'installing';

  final done = Completer<String?>();
  void onMessage(web.MessageEvent e) {
    final data = e.data.dartify();
    if (data is Map && !done.isCompleted) {
      done.complete(data['offline'] as String?);
    }
  }

  final handler = onMessage.toJS;
  sw.addEventListener('message', handler);
  ctrl.postMessage('offline-status'.toJS);
  final result = await done.future
      .timeout(const Duration(seconds: 5), onTimeout: () => 'installing');
  sw.removeEventListener('message', handler);
  return result == 'ready' ? 'ready' : 'installing';
}
