// The direction and distance to the Kaaba from where you are, and distances on Earth (great circle).
// Pure Dart.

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
double qiblaDistanceKm(double lat, double lng) => haversineM(lat, lng, _kaabaLat, _kaabaLng) / 1000;

/// The distance between two places on Earth, in metres (great circle).
double haversineM(double lat1, double lng1, double lat2, double lng2) {
  final a = pow(sin(_rad(lat2 - lat1) / 2), 2) + cos(_rad(lat1)) * cos(_rad(lat2)) * pow(sin(_rad(lng2 - lng1) / 2), 2);
  return 12742000 * asin(min(1.0, sqrt(a)));
}
