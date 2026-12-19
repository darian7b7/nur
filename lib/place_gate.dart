// Inside or outside one of your usual places: a precise fix, its accuracy, and the places' radii. What
// that settles of your steps is in store_steps.dart.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'clock.dart';
import 'core/qibla.dart';
import 'location.dart';
import 'places.dart';

enum AtPlace { home, out, unknown }

/// Where a fix puts you: HOME when it is inside a place by at least half its accuracy, OUT only if
/// none of its accuracy circle is; anything in between, or a doubtful fix, is unknown. (Indoors GPS
/// alone, without Wi-Fi or mobile data, is often ±50–100 m: all of the circle inside a place of
/// 100 m would never be, and you would never be home.)
AtPlace decide(LocationFix fix, List<Place> places) {
  if (fix.at.isAfter(Clock.now().add(const Duration(minutes: 1)))) return AtPlace.unknown;
  final acc = fix.accuracy;
  if (!(acc > 0)) return AtPlace.unknown;
  if (fix.lat.isNaN || fix.lng.isNaN || fix.lat.abs() > 90 || fix.lng.abs() > 180) return AtPlace.unknown;
  if (places.isEmpty) return AtPlace.unknown;
  final coarse = acc > 500;
  var maybeInside = false;
  for (final p in places) {
    final d = haversineM(fix.lat, fix.lng, p.lat, p.lng);
    if (!coarse && d + acc / 2 <= p.radiusM) return AtPlace.home;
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
}

/// Reads a precise fix for a place check, or to pin a place. Null without precise location, or when
/// no fix comes (deep indoors with only GPS).
///
/// From Android's own location (LocationManager), not Google Play services': those first check the
/// phone's settings and, with Google's "Location Accuracy" off, ask to turn it on at every check, and
/// give no fix when it stays off. Android's own needs neither, and works without Play services.
class LocationGate {
  /// How long [read] follows the phone's position at most. Without mobile data or Wi-Fi, GPS alone
  /// finds you: often in seconds, but a first fix can take a minute or more.
  static Duration wait = const Duration(seconds: 90);

  /// The phone's last known position as the latest [read] found it, before its own fix: of any age,
  /// perhaps another app's from while Nūr was closed (a map on a walk). Null if there was none.
  LocationFix? before;

  /// The phone's last known position now, of any age, without asking for a new one; null without
  /// precise location.
  Future<LocationFix?> peek() async {
    if (!await precisionAvailable()) return null;
    return lastKnown();
  }

  Future<bool> precisionAvailable() async {
    try {
      final p = await Geolocator.checkPermission();
      if (!locationGranted(p)) return false;
      return await Geolocator.getLocationAccuracy() == LocationAccuracyStatus.precise;
    } catch (_) {
      return false;
    }
  }

  /// The phone's last known position, of any age, or null.
  @protected
  Future<LocationFix?> lastKnown() async {
    try {
      final p = await Geolocator.getLastKnownPosition(forceAndroidLocationManager: true);
      return p == null ? null : LocationFix(p.latitude, p.longitude, p.accuracy, p.timestamp);
    } catch (e) {
      debugPrint('LocationGate: $e');
      return null;
    }
  }

  /// The phone's positions as they come: GPS, and Wi-Fi or cell towers where they help. One request
  /// for all of a read, so GPS keeps searching (stopped and started again, it begins anew).
  @protected
  Stream<LocationFix> positions() => Geolocator.getPositionStream(
    locationSettings: defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(accuracy: LocationAccuracy.high, intervalDuration: const Duration(seconds: 1), forceLocationManager: true)
        : const LocationSettings(accuracy: LocationAccuracy.high),
  ).map((p) => LocationFix(p.latitude, p.longitude, p.accuracy, p.timestamp));

  /// A fix that [settles] it (for a place check: puts you HOME or OUT; without: within 50 m): the last
  /// known position if fresh, else the first such while following the phone's position for up to
  /// [wait]. When none does by then, the most accurate fresh one. A rough first fix (cell towers, GPS
  /// still searching) doesn't end the read: a better one may follow. With [newerThan]: only a fix from
  /// after it (the phone hands back the last one for a while, also when you have walked on since).
  Future<LocationFix?> read({bool Function(LocationFix fix)? settles, DateTime? newerThan}) async {
    if (!await precisionAvailable()) return null;
    bool done(LocationFix f) => f.accuracy <= 10 || (settles?.call(f) ?? f.accuracy <= 50);
    LocationFix? usable(LocationFix? f) => newerThan != null && f != null && !f.at.isAfter(newerThan) ? null : _fresh(f);
    try {
      final known = await lastKnown();
      before = known;
      var best = usable(known);
      if (best != null && done(best)) return best;
      final end = Completer<void>();
      void finish() {
        if (!end.isCompleted) end.complete();
      }

      final sub = positions().listen(
        (p) {
          final f = usable(p);
          if (f == null) return;
          if (best == null || f.accuracy <= best!.accuracy) best = f;
          if (done(f)) {
            best = f;
            finish();
          }
        },
        onError: (Object e) {
          debugPrint('LocationGate: $e');
          finish();
        },
        onDone: finish,
      );
      await end.future.timeout(wait, onTimeout: () {});
      await sub.cancel();
      return best;
    } catch (e) {
      debugPrint('LocationGate.read: $e');
      return null;
    }
  }

  /// [f] if it is from the last minute and has an accuracy. Android can hand back an old position as
  /// the current one (on the phone: one 28 minutes old, from before a walk home).
  LocationFix? _fresh(LocationFix? f) =>
      f == null || !(f.accuracy > 0) || Clock.now().difference(f.at).abs() > const Duration(minutes: 1) ? null : f;
}
