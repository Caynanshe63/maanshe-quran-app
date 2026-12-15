/// Whether the whole app is stored on the device for offline use.
/// Web: asks the service worker (web/sw.js). Phones apps: always offline.
export 'offline_status_stub.dart'
    if (dart.library.js_interop) 'offline_status_web.dart';
