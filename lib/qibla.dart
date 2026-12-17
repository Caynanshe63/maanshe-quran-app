import 'dart:math';

/// The Kaaba.
const kaabaLat = 21.4225, kaabaLng = 39.8262;

/// Degrees clockwise from true north to the Kaaba, along the shortest way
/// over the earth.
double qiblaFrom(double lat, double lng) {
  const deg = pi / 180;
  final dLng = (kaabaLng - lng) * deg;
  final y = sin(dLng) * cos(kaabaLat * deg);
  final x = cos(lat * deg) * sin(kaabaLat * deg) -
      sin(lat * deg) * cos(kaabaLat * deg) * cos(dLng);
  return (atan2(y, x) / deg + 360) % 360;
}

/// From -180 to 180: how far to turn from [heading] to [target].
double turnTo(double target, double heading) =>
    (target - heading + 540) % 360 - 180;
