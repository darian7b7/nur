// The time now, for the step logic: the phone's clock. Tests set it to an hour of the day, so that what
// they check doesn't depend on where midnight happens to be when they run.

import 'package:flutter/foundation.dart';

abstract final class Clock {
  static DateTime Function() _now = DateTime.now;

  static DateTime now() => _now();

  /// For tests: the time to use instead of the phone's ([DateTime.now] to go back to it).
  @visibleForTesting
  static set debugNow(DateTime Function() now) => _now = now;
}
