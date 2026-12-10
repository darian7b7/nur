// How many of some steps were a walk: Health Connect's step records, minute by minute. Steps around
// the house come in short bursts; a walk keeps a pace for minutes. Pure Dart.

import 'dart:math';

/// How many of the [steps] taken between [start] and [end] were walking, from [records] (from, to,
/// steps), or null when the records can't tell: too coarse to place in time, or not yet holding these
/// steps (Health Connect can lag behind the step counter by minutes).
int? walkedSteps(DateTime start, DateTime end, int steps, List<(DateTime, DateTime, int)> records) {
  final minutes = end.difference(start).inMinutes + 1;
  if (minutes <= 0) return null;

  // Each record's steps spread evenly over its minutes.
  final perMin = List<double>.filled(minutes, 0);
  for (final (from, to, n) in records) {
    if (n <= 0) continue;
    if (to.difference(from) > const Duration(minutes: 5)) return null;
    final first = max(0, from.difference(start).inMinutes);
    final last = min(minutes - 1, max(first, to.subtract(const Duration(seconds: 1)).difference(start).inMinutes));
    if (first >= minutes || last < 0) continue;
    final share = n / (last - first + 1);
    for (var m = first; m <= last; m++) {
      perMin[m] += share;
    }
  }
  if (perMin.fold(0.0, (a, b) => a + b) < 0.8 * steps) return null;

  // A walk: 4 minutes all at 45+ steps a minute, or 5 at 20+ making 200+. Walks 15 minutes apart or
  // less are one walk.
  final bouts = <List<int>>[];
  for (var i = 0; i < minutes; i++) {
    int? endIdx;
    if (i + 4 <= minutes && perMin.sublist(i, i + 4).every((s) => s >= 45)) {
      endIdx = i + 3;
    } else if (i + 5 <= minutes) {
      final w = perMin.sublist(i, i + 5);
      if (w.every((s) => s >= 20) && w.reduce((a, b) => a + b) >= 200) endIdx = i + 4;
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
