// Which way the phone points: the compass heading (magnetic north), and the field's declination where
// you are to turn it into true north. A fake in tests.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';

abstract class QiblaSensor {
  /// Degrees from magnetic north; null readings when the sensor can't tell. Empty without a sensor.
  Stream<double?> get heading;

  /// Degrees east of true north that magnetic north lies at [lat], [lng].
  Future<double> declinationAt(double lat, double lng);
}

class PhoneQiblaSensor implements QiblaSensor {
  static const _channel = MethodChannel('nur/declination');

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
}
