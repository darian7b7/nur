// Where you are, roughly: only for the prayer times, the Qibla, your usual places and the sun and moon
// in the sky, and only when you allow it. Approximate accuracy; nothing leaves the phone. A fake in tests.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' show openAppSettings;

abstract class LocationSource {
  /// Whether Nūr may read the location (without asking).
  Future<bool> allowed();

  /// Asks for the location; true if allowed. Refused for good: opens Nūr's settings instead.
  Future<bool> allow();

  /// Where the phone is now (lat, lng), or null.
  Future<(double, double)?> current();

  /// Where the phone last knew it was, without asking for a new fix, or null.
  Future<({double accuracyM, DateTime at, double lat, double lng})?> lastKnown();

  /// The phone's time zone ("Europe/Istanbul"), or null: for the prayer times' method of the area.
  Future<String?> timeZone();
}

/// Whether [p] lets Nūr read the location (while open, or always).
bool locationGranted(LocationPermission p) => p == LocationPermission.whileInUse || p == LocationPermission.always;

class PhoneLocation implements LocationSource {
  static const _settings = LocationSettings(accuracy: LocationAccuracy.low);

  @override
  Future<String?> timeZone() async {
    try {
      return await const MethodChannel('nur/zone').invokeMethod<String>('zone');
    } catch (e) {
      debugPrint('Could not read the time zone: $e');
      return null;
    }
  }

  @override
  Future<bool> allowed() async {
    try {
      final p = await Geolocator.checkPermission();
      return locationGranted(p);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> allow() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied || p == LocationPermission.unableToDetermine) p = await Geolocator.requestPermission();
      if (p == LocationPermission.deniedForever) {
        await openAppSettings(); // Android won't ask again: the switch is there
        return false;
      }
      return locationGranted(p);
    } catch (e) {
      debugPrint('Could not ask for location: $e');
      return false;
    }
  }

  @override
  Future<(double, double)?> current() async {
    if (!await allowed()) return null;
    try {
      final p = await Geolocator.getCurrentPosition(locationSettings: _settings);
      return (p.latitude, p.longitude);
    } catch (e) {
      debugPrint('Could not read location: $e');
      return null;
    }
  }

  @override
  Future<({double accuracyM, DateTime at, double lat, double lng})?> lastKnown() async {
    if (!await allowed()) return null;
    try {
      final p = await Geolocator.getLastKnownPosition();
      if (p == null) return null;
      return (accuracyM: p.accuracy, at: p.timestamp.toLocal(), lat: p.latitude, lng: p.longitude);
    } catch (e) {
      debugPrint('Could not read the last known location: $e');
      return null;
    }
  }
}
