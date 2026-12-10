// The direction and distance to the Kaaba from where you are (great circle). Pure Dart.

import 'dart:math';

const _kaabaLat = 21.4225, _kaabaLng = 39.8262;

double _rad(double d) => d * pi / 180;

/// Degrees clockwise from true north to the Kaaba.
double qiblaBearing(double lat, double lng) {
  final phi = _rad(lat), dLng = _rad(_kaabaLng - lng), kaaba = _rad(_kaabaLat);
  final b = atan2(sin(dLng) * cos(kaaba), cos(phi) * sin(kaaba) - sin(phi) * cos(kaaba) * cos(dLng));
  return (b * 180 / pi + 360) % 360;
}

/// Kilometres to the Kaaba.
double qiblaDistanceKm(double lat, double lng) {
  final dLat = _rad(_kaabaLat - lat), dLng = _rad(_kaabaLng - lng);
  final a = pow(sin(dLat / 2), 2) + cos(_rad(lat)) * cos(_rad(_kaabaLat)) * pow(sin(dLng / 2), 2);
  return 12742 * atan2(sqrt(a), sqrt(1 - a));
}
