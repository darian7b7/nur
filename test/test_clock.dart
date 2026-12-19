// The tests' clock (Clock.debugNow): 15:00 on today's date, moving on from there, so that what they
// check doesn't depend on the hour they are run at. tool/time_sweep.sh runs them on other days and at
// other hours instead: --dart-define=NUR_DAY=2026-06-21 --dart-define=NUR_HOUR=6.

import 'package:flutter_test/flutter_test.dart';
import 'package:nur/clock.dart';

/// The time the tests run at, still moving.
DateTime Function() testClock() {
  final real = DateTime.now();
  final day = DateTime.tryParse(const String.fromEnvironment('NUR_DAY')) ?? real;
  final hour = int.tryParse(const String.fromEnvironment('NUR_HOUR')) ?? 15;
  final offset = DateTime(day.year, day.month, day.day, hour).difference(real);
  return () => DateTime.now().add(offset);
}

/// For a test whose story happens at [hour] (four hours at home this afternoon, a walk between 13:00
/// and 14:00 today): the tests' day at that hour, whatever hour the sweep runs at; the tests' clock
/// again after the test.
void atHour(int hour) {
  final now = Clock.now();
  final offset = DateTime(now.year, now.month, now.day, hour).difference(DateTime.now());
  Clock.debugNow = () => DateTime.now().add(offset);
  addTearDown(() => Clock.debugNow = testClock());
}
