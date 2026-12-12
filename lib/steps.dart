// Where steps come from: today's total from Health Connect (what the phone already counts, no battery
// cost); the phone's step sensor, live while Nūr is open and caught up when it opens; and when you
// walked, from Android's activity recognition (also while Nūr is closed). A fake in tests.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:health/health.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

import 'core/walk_timeline.dart';

abstract class Steps {
  /// Today's steps so far from Health Connect, or null when they can't be read.
  Future<int?> today();

  /// The steps of a whole past [day] from Health Connect, or null.
  Future<int?> stepsOn(DateTime day);

  /// Health Connect's step records between [start] and [end] (from, to, steps): when the steps were
  /// taken, to tell a walk from moving around the house. Null when they can't be read.
  Future<List<(DateTime, DateTime, int)>?> stepRecords(DateTime start, DateTime end);

  /// Whether the phone's step counter may be used (Android: "Physical activity"). Without it Nūr can't
  /// count at all.
  Future<bool> counterAllowed();

  /// Asks for the step counter; true if allowed. Refused for good: opens Nūr's settings instead.
  Future<bool> allowCounter();

  /// Asks for Health Connect steps (counts while Nūr is closed too); true if allowed.
  Future<bool> connect();

  /// Whether Health Connect steps can be read (without asking).
  Future<bool> connected();

  /// The phone's step counter as it counts: steps since the phone started (it keeps counting while
  /// Nūr is closed). Errors if there is no step sensor or no permission.
  Stream<int> live();

  /// Android's activity recognition on or off: told when you start and stop walking or running, also
  /// while Nūr is closed. True if on (it needs "Physical activity" and Google Play services).
  Future<bool> walkDetection(bool on);

  /// What activity recognition saw over the last two days, and since when it has been on (null: off),
  /// or null where there is none.
  Future<({DateTime? since, List<OnFootEvent> events})?> walkEvents();
}

class PhoneSteps implements Steps {
  final _health = Health();
  var _configured = false;

  Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<int?> today() {
    final now = DateTime.now();
    return _total(DateTime(now.year, now.month, now.day), now, 'Steps');
  }

  @override
  Future<int?> stepsOn(DateTime day) =>
      _total(DateTime(day.year, day.month, day.day), DateTime(day.year, day.month, day.day + 1), 'Steps for $day');

  Future<int?> _total(DateTime start, DateTime end, String what) async {
    try {
      await _configure();
      if (!await connected()) return null;
      return await _health.getTotalStepsInInterval(start, end);
    } catch (e) {
      debugPrint('$what unavailable: $e');
      return null;
    }
  }

  @override
  Future<List<(DateTime, DateTime, int)>?> stepRecords(DateTime start, DateTime end) async {
    try {
      await _configure();
      if (!await connected()) return null;
      final points = await _health.getHealthDataFromTypes(types: [HealthDataType.STEPS], startTime: start, endTime: end);
      // A phone and a watch (or two apps) write the same steps: kept apart, then merged minute by minute.
      final bySource = <String, List<(DateTime, DateTime, int)>>{};
      for (final p in points) {
        if (p.value case final NumericHealthValue v) {
          (bySource[p.sourceName] ??= []).add((p.dateFrom, p.dateTo, v.numericValue.round()));
        }
      }
      return mergeSources(start, end, bySource);
    } catch (e) {
      debugPrint('Step records unavailable: $e');
      return null;
    }
  }

  @override
  Future<bool> connected() async {
    try {
      await _configure();
      return await _health.hasPermissions([HealthDataType.STEPS]) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> counterAllowed() async {
    try {
      return await Permission.activityRecognition.isGranted;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> allowCounter() async {
    try {
      final s = await Permission.activityRecognition.request();
      if (s.isPermanentlyDenied) await openAppSettings(); // Android won't ask again: the switch is there
      return s.isGranted;
    } catch (e) {
      debugPrint('Could not ask for the step counter: $e');
      return false;
    }
  }

  @override
  Future<bool> connect() async {
    try {
      await _configure();
      if (await _health.getHealthConnectSdkStatus() != HealthConnectSdkStatus.sdkAvailable) return false;
      await _health.requestAuthorization([HealthDataType.STEPS]);
      return await connected();
    } catch (e) {
      debugPrint('Could not connect steps: $e');
      return false;
    }
  }

  @override
  Stream<int> live() => Pedometer.stepCountStream.map((e) => e.steps);

  static const _walking = MethodChannel('nur/walking'); // WalkDetection.kt

  @override
  Future<bool> walkDetection(bool on) async {
    try {
      return await _walking.invokeMethod<bool>(on ? 'start' : 'stop') ?? false;
    } catch (e) {
      debugPrint('Walk detection unavailable: $e'); // not Android, or an older Nūr
      return false;
    }
  }

  @override
  Future<({DateTime? since, List<OnFootEvent> events})?> walkEvents() async {
    try {
      final r = await _walking.invokeMapMethod<String, Object?>('events');
      if (r == null) return null;
      final since = r['since'];
      final flat = [
        for (final x in r['events'] as List? ?? const [])
          if (x is int) x,
      ];
      return (
        since: since is int ? DateTime.fromMillisecondsSinceEpoch(since) : null,
        events: [
          for (var i = 0; i + 1 < flat.length; i += 2)
            if (onFootFromCode(flat[i + 1]) case final what?) (DateTime.fromMillisecondsSinceEpoch(flat[i]), what),
        ],
      );
    } catch (e) {
      debugPrint('Walk detection unreadable: $e');
      return null;
    }
  }
}
