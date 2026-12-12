// Steps Nūr didn't see after you were home, when the step timeline can't place them: a walk, your
// usual steps around the house, or a question. Your usual steps at home are learned on this phone from
// what Nūr saw there and from your answers. Pure Dart.

import 'dart:math';

/// The least worth asking about: about 375 m.
const askMinSteps = 500;

/// Steps a minute that only walking keeps up (a brisk walk is 100 to 120): unseen steps at this pace
/// all along were a walk.
const walkingPace = 75.0;

/// The pace check needs this long: a shorter stretch can be a burst of anything.
const walkingPaceMinutes = 6;

/// Night hours (from midnight) count no steps at home: most people are asleep.
const nightEndHour = 6;

enum UnseenVerdict { walk, house, ask }

/// What Nūr saw at home: [steps] over [minutes] awake ([totalMinutes] in all) up to [at]; [answered]:
/// your "No, at home".
class HomeSample {
  const HomeSample({required this.at, required this.steps, required this.minutes, required this.totalMinutes, this.answered = false});

  final DateTime at;
  final int steps;
  final double minutes;
  final double totalMinutes;
  final bool answered;

  Map<String, dynamic> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'steps': steps,
    'min': minutes,
    'total': totalMinutes,
    if (answered) 'answered': true,
  };

  static HomeSample? fromJson(Object? j) {
    if (j is! Map) return null;
    final (at, steps, min, total) = (j['at'], j['steps'], j['min'], j['total']);
    if (at is! int || steps is! int || min is! num || total is! num || steps < 0 || min < 0 || total < min) return null;
    return HomeSample(
      at: DateTime.fromMillisecondsSinceEpoch(at),
      steps: steps,
      minutes: min.toDouble(),
      totalMinutes: total.toDouble(),
      answered: j['answered'] == true,
    );
  }
}

/// Minutes from [start] to [end] outside the night hours (midnight to [nightEndHour]).
double awakeMinutes(DateTime start, DateTime end) {
  if (!end.isAfter(start)) return 0;
  var awake = 0.0;
  for (var d = DateTime(start.year, start.month, start.day); d.isBefore(end); d = DateTime(d.year, d.month, d.day + 1)) {
    final from = DateTime(d.year, d.month, d.day, nightEndHour);
    final to = DateTime(d.year, d.month, d.day + 1);
    final a = start.isAfter(from) ? start : from;
    final b = end.isBefore(to) ? end : to;
    if (b.isAfter(a)) awake += b.difference(a).inSeconds / 60;
  }
  return awake;
}

/// Your steps at home, as Nūr learned them: the last [keepDays] days, at most [keepSamples] samples.
class HomeHabits {
  HomeHabits([List<HomeSample>? samples]) : _samples = samples ?? [];

  static const keepDays = 21;
  static const keepSamples = 60;

  /// Before anything is seen: a quiet day at home (about 120 steps an hour awake), as if seen for
  /// [priorMinutes]; what Nūr sees moves it from there, a little at a time. A busy afternoon once
  /// doesn't make every walk under its steps "usual" (a missed walk is worse than a question).
  static const defaultRate = 2.0;
  static const priorMinutes = 360.0;
  static const minRate = 1.0;
  static const maxRate = 6.0;

  /// Unseen steps are measured against at most this much of your usual steps at home.
  static const maxUsualMinutes = 8 * 60.0;

  final List<HomeSample> _samples;
  List<HomeSample> get samples => List.unmodifiable(_samples);

  /// What the usual steps are learned from: not a walking pace you said was at home (a treadmill is
  /// a burst, not your steps all afternoon; [homePace] keeps it).
  Iterable<HomeSample> get _usual => _samples.where((x) => !(x.answered && x.totalMinutes > 0 && x.steps / x.totalMinutes >= walkingPace));

  /// Learned minutes at home.
  double get minutes => _usual.fold(0.0, (s, x) => s + x.minutes);

  /// Your steps a minute at home, awake: [defaultRate] moved toward what Nūr saw.
  double get rate {
    final steps = _usual.fold(0, (s, x) => s + x.steps);
    return ((steps + defaultRate * priorMinutes) / (minutes + priorMinutes)).clamp(minRate, maxRate);
  }

  /// The fastest pace you said was at home (a treadmill, pacing on a call), or 0.
  double get homePace =>
      _samples.where((x) => x.answered && x.totalMinutes >= walkingPaceMinutes).fold(0.0, (p, x) => max(p, x.steps / x.totalMinutes));

  /// [steps] taken at home from [start] to [end].
  void add(DateTime start, DateTime end, int steps, {bool answered = false, DateTime? now}) {
    final total = end.difference(start).inSeconds / 60;
    if (steps < 0 || total < 1) return;
    _samples.add(HomeSample(at: end, steps: steps, minutes: awakeMinutes(start, end), totalMinutes: total, answered: answered));
    final cutoff = (now ?? end).subtract(const Duration(days: keepDays));
    _samples.removeWhere((x) => x.at.isBefore(cutoff));
    if (_samples.length > keepSamples) _samples.removeRange(0, _samples.length - keepSamples);
  }

  /// Your usual steps at home from [start] to [end].
  double usualSteps(DateTime start, DateTime end) => rate * min(awakeMinutes(start, end), maxUsualMinutes);

  List<Map<String, dynamic>> toJson() => [for (final x in _samples) x.toJson()];

  static HomeHabits fromJson(Object? j) => HomeHabits([if (j is List) ...j.map(HomeSample.fromJson).whereType<HomeSample>()]);
}

/// [steps] taken from [start] to [end] while Nūr wasn't watching, after you were home, that the step
/// timeline can't place: a walk at a walking pace all along (faster than any you said was at home);
/// around the house when no more than [askMinSteps] beyond your usual steps at home; else a question.
({UnseenVerdict verdict, String why}) judgeUnseen(int steps, DateTime start, DateTime end, HomeHabits habits) {
  final total = end.difference(start).inSeconds / 60;
  final pace = total > 0 ? steps / total : 0.0;
  final brisk = max(walkingPace, habits.homePace * 1.15);
  if (total >= walkingPaceMinutes && pace >= brisk) {
    return (verdict: UnseenVerdict.walk, why: 'a walking pace all along (${pace.round()} a minute for ${total.round()} min)');
  }
  final usual = habits.usualSteps(start, end).round();
  final rate = habits.rate.toStringAsFixed(1);
  if (steps - usual < askMinSteps) {
    return (verdict: UnseenVerdict.house, why: 'no more than your usual steps at home ($usual at $rate a minute) and $askMinSteps');
  }
  return (verdict: UnseenVerdict.ask, why: '${steps - usual} beyond your usual steps at home ($usual at $rate a minute)');
}
