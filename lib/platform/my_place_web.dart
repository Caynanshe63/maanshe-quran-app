import 'dart:async';
import 'dart:js_interop';

@JS('navigator.geolocation.getCurrentPosition')
external void _ask(JSFunction found, JSFunction failed, _Options options);

extension type _Options._(JSObject _) implements JSObject {
  external factory _Options({int timeout, int maximumAge});
}

extension type _Position(JSObject _) implements JSObject {
  external _Coords get coords;
}

extension type _Coords(JSObject _) implements JSObject {
  external double get latitude;
  external double get longitude;
}

const canFindPlace = true;

/// Latitude and longitude from the phone, which asks the user first. They
/// stay on the phone. Null when refused or not found.
Future<(double, double)?> findPlace() {
  final done = Completer<(double, double)?>();
  try {
    _ask(
      ((_Position p) {
        if (!done.isCompleted) {
          done.complete((p.coords.latitude, p.coords.longitude));
        }
      }).toJS,
      ((JSAny? _) {
        if (!done.isCompleted) done.complete(null);
      }).toJS,
      _Options(timeout: 20000, maximumAge: 600000),
    );
  } catch (_) {
    return Future.value(null);
  }
  return done.future;
}
