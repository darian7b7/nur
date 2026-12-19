// Which way the phone points: the compass heading (magnetic north), and the field's declination where
// you are to turn it into true north. And whether to trust it: the magnetometer's own accuracy, and the
// field it measures against Earth's field there, its strength and its dip (steel, a magnet near the
// phone). A fake in tests.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';

abstract class QiblaSensor {
  /// Degrees from magnetic north; null readings when the sensor can't tell. Empty without a sensor.
  Stream<double?> get heading;

  /// Degrees east of true north that magnetic north lies at [lat], [lng].
  Future<double> declinationAt(double lat, double lng);

  /// The magnetometer: how sure Android is of it (0 unreliable, 1 low, 2 medium, 3 high), the strength
  /// of the field it measures, in µT, and its dip below the horizon in degrees (null until known).
  /// Empty without one.
  Stream<({int accuracy, double microtesla, double? dip})> get field;

  /// Earth's field at [lat], [lng]: its strength in µT and its dip in degrees (null if unknown).
  Future<({double microtesla, double dip})?> fieldAt(double lat, double lng);
}

class PhoneQiblaSensor implements QiblaSensor {
  static const _channel = MethodChannel('nur/declination');
  static const _magnetometer = EventChannel('nur/magnetometer');

  @override
  Stream<double?> get heading => FlutterCompass.events?.map((e) => e.heading) ?? const Stream.empty();

  @override
  Future<double> declinationAt(double lat, double lng) async {
    try {
      return await _channel.invokeMethod<double>('declination', {'lat': lat, 'lng': lng}) ?? 0;
    } catch (e) {
      debugPrint('Could not read magnetic declination: $e');
      return 0;
    }
  }

  @override
  Stream<({int accuracy, double microtesla, double? dip})> get field => _magnetometer
      .receiveBroadcastStream()
      .map((e) {
        final r = (e as List).cast<num?>();
        return (accuracy: r[0]!.toInt(), microtesla: r[1]!.toDouble(), dip: r.length > 2 ? r[2]?.toDouble() : null);
      })
      .handleError((Object e) => debugPrint('Could not read the magnetometer: $e'));

  @override
  Future<({double microtesla, double dip})?> fieldAt(double lat, double lng) async {
    try {
      final r = (await _channel.invokeListMethod<num>('field', {'lat': lat, 'lng': lng}))!;
      return (microtesla: r[0].toDouble(), dip: r[1].toDouble());
    } catch (e) {
      debugPrint("Could not read Earth's field here: $e");
      return null;
    }
  }
}
