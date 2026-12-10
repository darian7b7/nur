// Inside or outside one of your usual places: a precise fix, its accuracy, and the places' radii. Steps
// taken while Nūr wasn't watching wait in batches until a check (or the step timeline) can tell.

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'places.dart';

enum AtPlace { home, out, unknown }

/// The distance between two places on Earth, in metres.
double haversineM(double lat1, double lng1, double lat2, double lng2) {
  double rad(double d) => d * pi / 180;
  final a = pow(sin(rad(lat2 - lat1) / 2), 2) + cos(rad(lat1)) * cos(rad(lat2)) * pow(sin(rad(lng2 - lng1) / 2), 2);
  return 12742000 * asin(min(1.0, sqrt(a)));
}

/// Where a fix puts you: HOME only if all of its accuracy circle is inside a place, OUT only if none
/// of it is; anything in between, or a doubtful fix, is unknown.
AtPlace decide(LocationFix fix, List<Place> places) {
  if (fix.at.isAfter(DateTime.now().add(const Duration(minutes: 1)))) return AtPlace.unknown;
  final acc = fix.accuracy;
  if (!(acc > 0)) return AtPlace.unknown;
  if (fix.lat.isNaN || fix.lng.isNaN || fix.lat.abs() > 90 || fix.lng.abs() > 180) return AtPlace.unknown;
  if (places.isEmpty) return AtPlace.unknown;
  final coarse = acc > 500;
  var maybeInside = false;
  for (final p in places) {
    final d = haversineM(fix.lat, fix.lng, p.lat, p.lng);
    if (!coarse && d + acc <= p.radiusM) return AtPlace.home;
    if (d - acc <= p.radiusM) maybeInside = true;
  }
  return maybeInside ? AtPlace.unknown : AtPlace.out;
}

class LocationFix {
  const LocationFix(this.lat, this.lng, this.accuracy, this.at);

  final double lat;
  final double lng;

  /// Metres.
  final double accuracy;
  final DateTime at;

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng, 'acc': accuracy, 'at': at.millisecondsSinceEpoch};

  static LocationFix? fromJson(Object? j) {
    if (j is! Map) return null;
    final (lat, lng, acc, at) = (j['lat'], j['lng'], j['acc'], j['at']);
    if (lat is! num || lng is! num || acc is! num || at is! int) return null;
    return LocationFix(lat.toDouble(), lng.toDouble(), acc.toDouble(), DateTime.fromMillisecondsSinceEpoch(at));
  }
}

/// Steps waiting for a place check: [steps] taken between [start] and [end] on [day]. [afterHome]:
/// seen after a HOME check (the step timeline decides); [ask]: Today asks whether you were outside.
class PendingBatch {
  const PendingBatch({
    required this.day,
    required this.start,
    required this.end,
    required this.steps,
    this.afterHome = false,
    this.ask = false,
  });

  final String day;
  final DateTime start;
  final DateTime end;
  final int steps;
  final bool afterHome;
  final bool ask;

  Map<String, dynamic> toJson() => {
    'day': day,
    'start': start.millisecondsSinceEpoch,
    'end': end.millisecondsSinceEpoch,
    'steps': steps,
    if (afterHome) 'afterHome': true,
    if (ask) 'ask': true,
  };

  static PendingBatch? fromJson(Map<String, dynamic> j) {
    final day = j['day'] as String?;
    final start = j['start'] as int?;
    final end = j['end'] as int?;
    final steps = j['steps'] as int?;
    if (day == null || start == null || end == null || steps == null || steps <= 0) return null;
    return PendingBatch(
      day: day,
      start: DateTime.fromMillisecondsSinceEpoch(start),
      end: DateTime.fromMillisecondsSinceEpoch(end),
      steps: steps,
      afterHome: j['afterHome'] as bool? ?? false,
      ask: j['ask'] as bool? ?? false,
    );
  }
}

/// Reads a precise fix for a place check: a fresh last-known position if there is one, else a new fix,
/// trying high accuracy briefly, then medium, then high for longer. Null without precise location, or
/// when no fix comes (indoors with only GPS: in flight mode, or with Wi-Fi off).
class LocationGate {
  Future<bool> precisionAvailable() async {
    try {
      final p = await Geolocator.checkPermission();
      if (p != LocationPermission.whileInUse && p != LocationPermission.always) return false;
      return await Geolocator.getLocationAccuracy() == LocationAccuracyStatus.precise;
    } catch (_) {
      return false;
    }
  }

  Future<LocationFix?> read() async {
    if (!await precisionAvailable()) return null;
    try {
      final last = _fresh(await _quietly(Geolocator.getLastKnownPosition()));
      if (last != null && last.accuracy > 0 && last.accuracy <= 500) return last;
      final high = await _attempt(LocationAccuracy.high, const Duration(seconds: 8));
      if (high != null) return high;
      final medium = await _attempt(LocationAccuracy.medium, const Duration(seconds: 15));
      if (medium != null && medium.accuracy <= 500) return medium;
      return await _attempt(LocationAccuracy.high, const Duration(seconds: 60)) ?? medium;
    } catch (e) {
      debugPrint('LocationGate.read: $e');
      return null;
    }
  }

  Future<LocationFix?> _attempt(LocationAccuracy accuracy, Duration limit) async => _fresh(
    await _quietly(
      Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: accuracy, timeLimit: limit),
      ),
    ),
  );

  /// [p] as a fix if it is from the last minute. Android can hand back an old position as the current
  /// one (on the phone: one 28 minutes old, from before a walk home).
  LocationFix? _fresh(Position? p) => p == null || DateTime.now().difference(p.timestamp).abs() > const Duration(minutes: 1)
      ? null
      : LocationFix(p.latitude, p.longitude, p.accuracy, p.timestamp);

  Future<T?> _quietly<T>(Future<T?> f) async {
    try {
      return await f;
    } catch (e) {
      debugPrint('LocationGate: $e');
      return null;
    }
  }
}
