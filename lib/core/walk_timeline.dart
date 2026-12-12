// How many of some steps were a walk: Health Connect's step records, minute by minute. Steps around
// the house come in short bursts; a walk keeps a pace for minutes. Pure Dart.

import 'dart:math';

/// Records longer than this can't place steps in time (some apps write one record a day).
/// Samsung Health and Garmin write 10 to 15 minutes; spread evenly, a walk still shows.
const maxRecordSpan = Duration(minutes: 60);

/// The steps of [records] (from, to, steps) minute by minute from [start], over [minutes]: each
/// record's steps spread evenly over its time, each minute getting the part of the record inside it
/// (records rarely begin on the window's whole minute: a one-minute record then shares two). Null when
/// a record is too coarse to place.
List<double>? _perMinute(DateTime start, int minutes, List<(DateTime, DateTime, int)> records) {
  const minuteMs = 60000;
  final perMin = List<double>.filled(minutes, 0);
  for (final (from, to, n) in records) {
    if (n <= 0 || to.isBefore(from)) continue; // empty or backwards: nothing to place
    if (to.difference(from) > maxRecordSpan) return null;
    final a = from.difference(start).inMilliseconds;
    final b = to.difference(start).inMilliseconds;
    if (a == b) {
      // An instant: all of it in its minute.
      final m = (a / minuteMs).floor();
      if (m >= 0 && m < minutes) perMin[m] += n;
      continue;
    }
    // Only the part of the record inside the window.
    final first = max(0, (a / minuteMs).floor());
    final last = min(minutes - 1, ((b - 1) / minuteMs).floor());
    for (var m = first; m <= last; m++) {
      final overlap = min(b, (m + 1) * minuteMs) - max(a, m * minuteMs);
      if (overlap > 0) perMin[m] += n * overlap / (b - a);
    }
  }
  return perMin;
}

/// Records from several apps (phone, watch, Google Fit, Samsung Health) see the same steps: one list
/// in which each minute has the most any one app saw, never their sum.
List<(DateTime, DateTime, int)>? mergeSources(DateTime start, DateTime end, Map<String, List<(DateTime, DateTime, int)>> bySource) {
  if (bySource.length <= 1) return bySource.values.firstOrNull ?? const [];
  final from = DateTime(start.year, start.month, start.day, start.hour, start.minute);
  final minutes = end.difference(from).inMinutes + 1;
  if (minutes <= 0) return const [];
  final best = List<double>.filled(minutes, 0);
  for (final records in bySource.values) {
    final perMin = _perMinute(from, minutes, records);
    if (perMin == null) return null;
    for (var m = 0; m < minutes; m++) {
      best[m] = max(best[m], perMin[m]);
    }
  }
  return [
    for (var m = 0; m < minutes; m++)
      if (best[m] > 0) (from.add(Duration(minutes: m)), from.add(Duration(minutes: m + 1)), best[m].round()),
  ];
}

/// How many of the [steps] taken between [start] and [end] were walking (or running), from [records]
/// (from, to, steps), or null when the records can't tell: too coarse to place in time, or not yet
/// holding these steps (Health Connect can lag behind the step counter by minutes). Short bursts (around
/// the house, the jolts of a car or a train) are not a walk.
int? walkedSteps(DateTime start, DateTime end, int steps, List<(DateTime, DateTime, int)> records) {
  final minutes = end.difference(start).inMinutes + 1;
  if (minutes <= 0) return null;

  final perMin = _perMinute(start, minutes, records);
  if (perMin == null) return null;
  if (perMin.fold(0.0, (a, b) => a + b) < 0.8 * steps) return null;

  // A walk: 4 minutes all at 45+ steps a minute (walking, running), 5 at 20+ making 200+, or 8 at 30+
  // (a very slow, steady walk). Walks 15 minutes apart or less are one walk.
  final bouts = <List<int>>[];
  for (var i = 0; i < minutes; i++) {
    int? endIdx;
    if (i + 4 <= minutes && perMin.sublist(i, i + 4).every((s) => s >= 45)) {
      endIdx = i + 3;
    } else if (i + 5 <= minutes &&
        perMin.sublist(i, i + 5).every((s) => s >= 20) &&
        perMin.sublist(i, i + 5).reduce((a, b) => a + b) >= 200) {
      endIdx = i + 4;
    } else if (i + 8 <= minutes && perMin.sublist(i, i + 8).every((s) => s >= 30)) {
      endIdx = i + 7;
    }
    if (endIdx == null) continue;
    if (bouts.isNotEmpty && i - bouts.last[1] <= 15) {
      bouts.last[1] = max(bouts.last[1], endIdx);
    } else {
      bouts.add([i, endIdx]);
    }
  }

  // Each walk reaches out over the minutes at its edges that still have 20+ steps.
  final walked = List<bool>.filled(minutes, false);
  for (final [a, b] in bouts) {
    var s = a, e = b;
    while (s > 0 && perMin[s - 1] >= 20) {
      s--;
    }
    while (e < minutes - 1 && perMin[e + 1] >= 20) {
      e++;
    }
    walked.fillRange(s, e + 1, true);
  }
  var total = 0.0;
  for (var i = 0; i < minutes; i++) {
    if (walked[i]) total += perMin[i];
  }
  return min(steps, total.round());
}

/// Activity recognition (Android, also while Nūr is closed): walking or running begun or ended.
enum OnFoot { walkStart, walkEnd, runStart, runEnd }

typedef OnFootEvent = (DateTime at, OnFoot what);

/// [OnFoot] from WalkDetection.kt's codes (1 to 4), or null.
OnFoot? onFootFromCode(int code) => code >= 1 && code <= 4 ? OnFoot.values[code - 1] : null;

/// Steps a minute credited for a stretch on foot: a walk, a run.
const walkingCadence = 110;
const runningCadence = 160;

/// A stretch whose end never came (a missed "ended") counts no longer than this.
const maxOnFoot = Duration(minutes: 120);

/// How many of [steps] from [start] to [end] were a walk by activity recognition's [events]: the
/// minutes on foot in stretches of 4 or more inside the window, at [walkingCadence] (or
/// [runningCadence]), at most all of [steps]. Null when it saw no such stretch. A stretch not yet
/// ended (its "ended" can come late) lasts until [end].
({int steps, List<(DateTime, DateTime)> stretches})? onFootSteps(DateTime start, DateTime end, int steps, List<OnFootEvent> events) {
  final sorted = [...events]..sort((a, b) => a.$1.compareTo(b.$1));
  final periods = <(DateTime, DateTime, bool)>[];
  (DateTime, bool)? open;
  void close(DateTime t) {
    final o = open;
    if (o == null) return;
    final cap = o.$1.add(maxOnFoot);
    periods.add((o.$1, t.isBefore(cap) ? t : cap, o.$2));
    open = null;
  }

  for (final (t, what) in sorted) {
    final running = what == OnFoot.runStart || what == OnFoot.runEnd;
    if (what == OnFoot.walkStart || what == OnFoot.runStart) {
      if (open?.$2 == running) continue; // already on foot so
      close(t); // walking became running, or the other way
      open = (t, running);
    } else if (open?.$2 == running) {
      close(t);
    }
  }
  close(end);

  var credit = 0.0;
  final stretches = <(DateTime, DateTime)>[];
  for (final (a, b, running) in periods) {
    final from = a.isAfter(start) ? a : start;
    final to = b.isBefore(end) ? b : end;
    final minutes = to.difference(from).inSeconds / 60;
    if (minutes < 4) continue;
    credit += minutes * (running ? runningCadence : walkingCadence);
    stretches.add((from, to));
  }
  if (stretches.isEmpty) return null;
  return (steps: min(steps, credit.round()), stretches: stretches);
}
