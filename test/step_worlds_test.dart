// Step worlds: simulated people living weeks with Nūr (sleep, steps around the house, walks, some
// across midnight), with Nūr opened, closed and killed at random, the phone restarted (some every
// night), Health Connect or not, walk detection or not, GPS lost, "only outdoor walks" and the home
// place switched on and off mid-day. After every event, the rules that must always hold are checked.
// A broken world names its seed: --dart-define=NUR_WORLD=`seed` runs it alone (NUR_WORLDS, NUR_SIM_DAYS:
// how many worlds, how many days).
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/clock.dart';
import 'package:nur/core/home_habits.dart';
import 'package:nur/core/light.dart';
import 'package:nur/core/walk_timeline.dart';
import 'package:nur/credit_log.dart';
import 'package:nur/place_gate.dart';
import 'package:nur/places.dart';
import 'package:nur/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show loadTestContent, FakeSteps, FakeHomeScreenWidget, FakeLocation, FakeGate;
import 'test_clock.dart';

const _home = Place(id: 'p-home', lat: 50.86456, lng: 6.15472, radiusM: 100, name: 'Home');

/// A stretch of a person's life: [steps] taken evenly from [start] to [end], outside or at home.
class _Seg {
  _Seg(this.start, this.end, this.steps, this.out);
  final DateTime start, end;
  final int steps;
  final bool out;
}

/// The phone's step services, from the person's life: Health Connect (lagging), its step records,
/// and walk detection (only what it saw since it was switched on).
class _Phone extends FakeSteps {
  _Phone(this.w);
  final _World w;
  DateTime? detectingSince;

  Future<void> _moment() async {
    for (var i = w.r.nextInt(4); i > 0; i--) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  @override
  Future<int?> today() async {
    final n = todaySteps;
    await _moment();
    return isConnected ? n : null;
  }

  @override
  Future<int?> stepsOn(DateTime day) async {
    await _moment();
    return super.stepsOn(day);
  }

  @override
  Future<List<(DateTime, DateTime, int)>?> stepRecords(DateTime start, DateTime end) async {
    final r = records;
    await _moment();
    return isConnected ? r : null;
  }

  @override
  Future<bool> walkDetection(bool on) async {
    if (on && !walkDetectionOn) detectingSince = Clock.now();
    if (!on) detectingSince = null;
    return super.walkDetection(on);
  }

  @override
  Future<({DateTime? since, List<OnFootEvent> events})?> walkEvents() async {
    await _moment();
    final since = detectingSince;
    if (!w.detection || !walkDetectionOn || since == null) return null;
    final now = Clock.now(), from = now.subtract(const Duration(hours: 48));
    final events = <OnFootEvent>[
      for (final s in w.segs)
        if (s.out && !s.start.isAfter(now) && s.end.isAfter(from) && !s.start.isBefore(since)) ...[
          (s.start, OnFoot.walkStart),
          if (!s.end.isAfter(now)) (s.end, OnFoot.walkEnd),
        ],
    ];
    return (since: since, events: events);
  }
}

class _World {
  _World(this.seed, this.days) : r = Random(seed) {
    hc = r.nextDouble() < 0.55;
    records = hc && r.nextDouble() < 0.7;
    hcLag = Duration(minutes: r.nextInt(25));
    detection = r.nextBool();
    opensPerDay = const [0.4, 1.5, 5.0, 12.0][r.nextInt(4)];
    killChance = r.nextDouble() * 0.7;
    noFix = const [0.0, 0.0, 0.1, 0.4][r.nextInt(4)];
    filterPlan = r.nextInt(4);
    nightlyRestart = r.nextDouble() < 0.15;
    restartChance = nightlyRestart ? 0 : r.nextDouble() * 0.15;
    walker = r.nextDouble(); // most walk a little, a few a lot (about 8000 steps a day on average)
  }

  final int seed, days;
  final Random r;
  late final bool hc, records, detection, nightlyRestart;
  late final Duration hcLag;
  late final double opensPerDay, killChance, noFix, restartChance, walker;

  /// 0: never only outdoor walks; 1: from the start; 2: from a day on; 3: switched on and off.
  late final int filterPlan;

  String get describe =>
      'world $seed: ${hc ? 'Health Connect${records ? ' with records' : ''} (lag ${hcLag.inMinutes} min)' : 'no Health Connect'}, '
      'walk detection ${detection ? 'yes' : 'no'}, $opensPerDay× opened a day, killed ${(killChance * 100).round()}%, '
      'no fix ${(noFix * 100).round()}%, filter plan $filterPlan, '
      '${nightlyRestart ? 'restarted every night' : 'restarts ${(restartChance * 100).round()}% a day'}';

  // ─── The person ─────────────────────────────────────────────────────────────────────────────────

  late final DateTime start;
  final segs = <_Seg>[];
  final _cumAll = <int>[], _cumOut = <int>[];

  void live(DateTime day0) {
    start = day0;
    DateTime at() => segs.isEmpty ? start : segs.last.end;
    void add(DateTime to, int perMin, bool out) {
      final from = at();
      if (!to.isAfter(from)) return;
      segs.add(_Seg(from, to, perMin * to.difference(from).inMinutes, out));
    }

    for (var d = 0; d <= days + 1; d++) {
      DateTime clock(int h, int m) => DateTime(day0.year, day0.month, day0.day + d, h, m);
      final wake = clock(6, r.nextInt(150));
      final bed = clock(22, r.nextInt(110));
      if (wake.isAfter(at())) {
        // The night: asleep, now and then a few steps.
        final from = at();
        final mins = wake.difference(from).inMinutes;
        segs.add(_Seg(from, wake, r.nextDouble() < 0.7 || mins <= 0 ? 0 : 10 + r.nextInt(50), false));
      }
      final restDay = r.nextDouble() < 0.15;
      while (at().isBefore(bed)) {
        final x = r.nextDouble();
        int len, perMin;
        var out = false;
        if (!restDay && x < 0.05 + 0.2 * walker * walker) {
          (len, perMin, out) = (8 + r.nextInt(75), 85 + r.nextInt(40), true); // a walk
        } else if (x > 0.97) {
          (len, perMin) = (15 + r.nextInt(20), 80 + r.nextInt(30)); // treadmill, stairs: many steps at home
        } else {
          (len, perMin) = (15 + r.nextInt(140), r.nextDouble() < 0.1 ? 12 + r.nextInt(14) : r.nextInt(6));
        }
        final end = at().add(Duration(minutes: len));
        add(end.isAfter(bed) ? bed : end, perMin, out);
      }
      if (r.nextDouble() < 0.1) {
        // A walk late in the evening, home after midnight.
        add(at().add(Duration(minutes: 40 + r.nextInt(50))), 90 + r.nextInt(30), true);
        add(at().add(Duration(minutes: 10 + r.nextInt(20))), r.nextInt(6), false);
      }
    }
    var all = 0, out = 0;
    for (final s in segs) {
      _cumAll.add(all);
      _cumOut.add(out);
      all += s.steps;
      if (s.out) out += s.steps;
    }
    _cumAll.add(all);
    _cumOut.add(out);
  }

  int _cum(DateTime t, List<int> cum, bool onlyOut) {
    if (!t.isAfter(start)) return 0;
    var lo = 0, hi = segs.length - 1;
    if (!t.isBefore(segs.last.end)) return cum.last;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (segs[mid].start.isAfter(t)) {
        hi = mid - 1;
      } else {
        lo = mid;
      }
    }
    final s = segs[lo];
    if (onlyOut && !s.out) return cum[lo];
    final f = t.difference(s.start).inMilliseconds / s.end.difference(s.start).inMilliseconds;
    return cum[lo] + (s.steps * f).floor();
  }

  /// Steps up to [t], and outdoor steps up to [t].
  int cum(DateTime t) => _cum(t, _cumAll, false);
  int cumOut(DateTime t) => _cum(t, _cumOut, true);

  bool outAt(DateTime t) => segs.any((s) => s.out && !s.start.isAfter(t) && s.end.isAfter(t));

  static DateTime midnight(DateTime t) => DateTime(t.year, t.month, t.day);
  static DateTime nextMidnight(DateTime t) => DateTime(t.year, t.month, t.day + 1);
  int dayAll(DateTime d) => cum(nextMidnight(d)) - cum(midnight(d));
  int dayOut(DateTime d) => cumOut(nextMidnight(d)) - cumOut(midnight(d));

  // ─── The phone ──────────────────────────────────────────────────────────────────────────────────

  final restarts = <DateTime>[];
  late final int counterBase = r.nextInt(400000);

  /// The step counter at [t]: from zero again after each restart.
  int counter(DateTime t) {
    final last = restarts.lastWhere((b) => !b.isAfter(t), orElse: () => start.subtract(const Duration(days: 1)));
    return last.isBefore(start) ? counterBase + cum(t) : cum(t) - cum(last);
  }

  bool restartBetween(DateTime a, DateTime b) => restarts.any((x) => x.isAfter(a) && !x.isAfter(b));

  late final List<(DateTime, DateTime, int)> _allRecords = [
    for (final s in segs)
      if (s.steps > 0)
        for (var t = s.start; t.isBefore(s.end); t = t.add(const Duration(minutes: 5)))
          (
            t,
            t.add(const Duration(minutes: 5)).isAfter(s.end) ? s.end : t.add(const Duration(minutes: 5)),
            cum(t.add(const Duration(minutes: 5)).isAfter(s.end) ? s.end : t.add(const Duration(minutes: 5))) - cum(t),
          ),
  ];

  LocationFix fixNow(DateTime t) {
    final out = outAt(t);
    final north = out ? 300.0 + r.nextInt(1500) : r.nextInt(40).toDouble();
    return LocationFix(_home.lat + north / 111195, _home.lng, 5.0 + r.nextInt(25), t);
  }

  late final phone = _Phone(this);
  final gate = FakeGate();
  final places = Places(null, []);
  late DateTime now;

  /// What the phone's services show now.
  void sync() {
    if (hc) {
      final seen = now.subtract(hcLag);
      phone.todaySteps = max(0, cum(seen) - cum(midnight(now)));
      phone.history = {
        for (var d = midnight(start); d.isBefore(midnight(now)); d = DateTime(d.year, d.month, d.day + 1)) Store.dayKey(d): dayAll(d),
      };
      phone.records = records
          ? [
              for (final x in _allRecords)
                if (!x.$2.isAfter(seen)) x,
            ]
          : null;
    }
    gate.fix = r.nextDouble() < noFix ? null : fixNow(now);
  }

  // ─── Living it ──────────────────────────────────────────────────────────────────────────────────

  final problems = <String>[];
  Store? s;
  final appMax = <String, int>{}; // the most steps Nūr showed for a day
  final floorHc = <String, int>{}, floorCounter = <String, int>{}, slack = <String, int>{};
  DateTime? lastRead; // the counter's last reading Nūr had
  DateTime? lastTaken; // the last reading Nūr took in (the same number again, in a session, it passes over)
  int? lastValue;
  bool newSession = true; // the next reading is the first since Nūr began listening
  String? lastDay;
  int lastSteps = 0, lastOutdoor = 0;
  Map<String, int> pastDays = {}, pastOutdoor = {};
  Set<String> found = {};
  bool fresh = false; // Nūr has read today's steps since the day (or the Store) began
  final outdoorHigh = <String, int>{}; // the most outdoor steps Nūr ever showed for a day, at any change

  /// Every change Nūr makes, also between two checks: outdoor steps once counted stay counted.
  void watch(Store st) => st.addListener(() {
    for (final MapEntry(:key, :value) in st.outdoorStepsPerDay.entries) {
      outdoorHigh[key] = max(outdoorHigh[key] ?? 0, value);
    }
  });
  final filterAllDay = <String, bool>{};
  var asked = 0, answeredOut = 0, reloads = 0, opens = 0;
  var overCap = 0, overCapTaken = 0, overCapShare = 0; // first readings of a day past 30 000: today's share
  String installDay = '';

  Future<void> pump() => pumpEventQueue(times: 60);

  Future<Store> load() =>
      Store.load(steps: phone, homeWidget: FakeHomeScreenWidget(), location: FakeLocation(), places: places, gate: gate);

  /// --dart-define=NUR_TRACE=`day` prints what happens that day, step by step.
  void trace(String what) {
    const day = String.fromEnvironment('NUR_TRACE');
    if (day.isEmpty || Store.dayKey(now) != day) return;
    final st = s;
    final waiting = [
      for (final b in st?.pendingBatches ?? const <PendingBatch>[]) '${b.steps}${b.afterHome ? 'h' : ''}${b.ask ? '?' : ''}',
    ];
    final state = st == null ? '' : ' → steps ${st.stepsToday}, outdoor ${st.outdoorStepsPerDay[Store.dayKey(now)]}, waiting $waiting';
    // ignore: avoid_print
    print('${now.toIso8601String().substring(11, 16)} $what$state');
  }

  /// With a trace, Nūr's own log of what it counted and why (new lines since the last).
  final _logged = <String>{};
  Future<void> traceLog() async {
    if (const String.fromEnvironment('NUR_TRACE').isEmpty) return;
    for (final l in (await CreditLog.read()).reversed) {
      if (_logged.add(l)) trace('  log: ${l.substring(16)}');
    }
  }

  void problem(String what) {
    if (problems.length < 6) problems.add('${Store.dayKey(now)} ${now.toIso8601String().substring(11, 16)}: $what');
  }

  /// A counter reading reaches Nūr (when it listens).
  void read() {
    if (!phone.live_.hasListener) return;
    final day = Store.dayKey(now);
    final prev = lastRead;
    if (prev != null && !restartBetween(prev, now)) {
      if (Store.dayKey(prev) == day) {
        floorCounter[day] = (floorCounter[day] ?? 0) + cum(now) - cum(prev);
      } else if (!hc && Store.gapDays(Store.dayKey(prev), day) == 1 && counter(now) - counter(prev) <= 30000) {
        floorCounter[day] = max(floorCounter[day] ?? 0, cum(now) - cum(midnight(now)));
      } else if (!hc && Store.gapDays(Store.dayKey(prev), day) == 1) {
        // More than 30 000 since the last: today's share of them, by the waking hours.
        final from = lastTaken!;
        final since = counter(now) - counter(from);
        final share = (since * awakeMinutes(midnight(now), now) / awakeMinutes(from, now)).round();
        floorCounter[day] = max(floorCounter[day] ?? 0, share);
        overCap++;
        overCapTaken += cum(now) - cum(midnight(now));
        overCapShare += share;
      }
    }
    if (prev != null && Store.gapDays(Store.dayKey(prev), day) == 1) {
      slack[day] = max(slack[day] ?? 0, cum(midnight(now)) - cum(prev)); // last evening's, in the first reading
    }
    if (newSession || counter(now) != lastValue || (prev != null && Store.dayKey(prev) != day)) lastTaken = now;
    newSession = false;
    lastValue = counter(now);
    phone.live_.add(counter(now));
    trace('counter ${counter(now)} (taken today ${cum(now) - cum(midnight(now))}, out ${outAt(now)})');
    lastRead = now;
    fresh = true;
  }

  Future<void> refresh({void Function()? during, bool today = true}) async {
    final hcNow = phone.todaySteps;
    final f = today ? s!.refresh() : null;
    for (var i = r.nextInt(8); i > 0; i--) {
      await Future<void>.delayed(Duration.zero); // a reading, at any moment of Today's
    }
    during?.call();
    await pump();
    if (f == null) return;
    await f;
    final day = Store.dayKey(now);
    if (hc && hcNow != null && day != installDay) floorHc[day] = max(floorHc[day] ?? 0, hcNow);
    fresh = true;
    trace('refreshed, Health Connect $hcNow');
  }

  Future<void> run(DateTime day0) async {
    SharedPreferences.setMockInitialValues({});
    live(day0);
    // Restarts.
    for (var d = 0; d <= days; d++) {
      final night = DateTime(day0.year, day0.month, day0.day + d, 23, 30);
      if (nightlyRestart) restarts.add(night.add(Duration(minutes: r.nextInt(90))));
      if (r.nextDouble() < restartChance) {
        restarts.add(DateTime(day0.year, day0.month, day0.day + d).add(Duration(minutes: r.nextInt(1440))));
      }
    }
    restarts.sort();
    // When Nūr is opened, and for how long.
    final install = DateTime(day0.year, day0.month, day0.day, 9 + r.nextInt(10), r.nextInt(60));
    final starts = <DateTime>[install];
    for (var d = 0; d < days; d++) {
      for (var k = 0; k < (opensPerDay * 2).ceil(); k++) {
        if (r.nextBool()) continue;
        final x = r.nextDouble();
        final day = DateTime(day0.year, day0.month, day0.day + d);
        starts.add(
          x < 0.05
              ? day.add(Duration(minutes: 23 * 60 + 52 + r.nextInt(12))) // around midnight
              : x < 0.15
              ? day.add(Duration(minutes: r.nextInt(1440)))
              : day.add(Duration(minutes: 7 * 60 + r.nextInt(16 * 60 + 30))),
        );
      }
    }
    starts.sort();
    final filterFrom = DateTime(day0.year, day0.month, day0.day + 1 + r.nextInt(max(1, days - 2)), r.nextInt(24));
    installDay = Store.dayKey(install);
    var closedSince = install;
    for (final t in starts) {
      if (t.isBefore(closedSince)) continue;
      opens++;
      final minutes = r.nextDouble() < 0.1 ? 20 + r.nextInt(40) : 1 + r.nextInt(12);
      if (s != null && (restartBetween(closedSince, t) || r.nextDouble() < killChance)) {
        s = null; // the phone restarted, or Android ended Nūr meanwhile
      }
      now = t;
      if (restartBetween(closedSince, t)) trace('the phone restarted meanwhile');
      if (r.nextDouble() < 0.3 && t.isAfter(closedSince)) {
        // Another app's fix from meanwhile: the phone's last known position.
        final at = closedSince.add(Duration(minutes: r.nextInt(max(1, t.difference(closedSince).inMinutes))));
        gate.known = fixNow(at);
      }
      now = t;
      sync();
      await open(t == install, filterFrom);
      final walk = r.nextDouble() < 0.3 && outAt(now);
      if (walk) s!.setWalkMode(true);
      for (var m = 0; m < minutes; m++) {
        if (m > 0) {
          now = now.add(const Duration(minutes: 1));
          sync();
        }
        // Today reads the steps every two minutes; the counter's readings come in meanwhile.
        await refresh(during: m > 0 ? read : null, today: m % 2 == 0);
        await act(filterFrom);
        await pump();
        await check(m == 0 ? 'opened' : 'open ${m}m');
        if (r.nextDouble() < 0.01) await reload();
      }
      if (walk) s!.setWalkMode(false);
      s!.stopLive();
      await pump();
      trace('closed');
      await traceLog();
      closedSince = now;
    }
    s?.stopLive();
    await pump();
  }

  Future<void> open(bool first, DateTime filterFrom) async {
    trace(s == null ? 'cold start' : 'resumed');
    if (s == null) {
      s = await load();
      watch(s!);
      fresh = false;
      if (first) {
        s!.welcome();
        await s!.allowCounter();
        if (hc) await s!.connectSteps();
        if (filterPlan == 1 || filterPlan == 3 || r.nextBool()) await s!.addPlace(_home);
        if (filterPlan == 1 || filterPlan == 3) s!.setCountOnlyOutdoor(true);
      }
      s!.startLive();
    } else {
      s!.startLive();
      unawaited(s!.checkAccess());
      unawaited(s!.refreshPlaceState());
    }
    await pump();
    newSession = true;
    read();
  }

  /// What the person does with Nūr open.
  Future<void> act(DateTime filterFrom) async {
    final st = s!;
    if (filterPlan == 2 && !st.countOnlyOutdoor && !now.isBefore(filterFrom)) {
      if (st.places.all.isEmpty) await st.addPlace(_home);
      st.setCountOnlyOutdoor(true);
    }
    if (filterPlan == 3 && r.nextDouble() < 0.02) {
      st.setCountOnlyOutdoor(!st.countOnlyOutdoor);
      trace('only outdoor walks ${st.countOnlyOutdoor ? 'on' : 'off'}');
    }
    if (filterPlan == 3 && r.nextDouble() < 0.01) {
      st.places.all.isEmpty ? await st.addPlace(_home) : await st.removePlace(_home.id);
      trace(st.places.all.isEmpty ? 'home unpinned' : 'home pinned');
    }
    if (r.nextDouble() < 0.01) st.setHardDay(!st.isHardDay);
    if (st.placeFilterLive && st.askSteps > 0 && !st.countingLineUp && r.nextDouble() < 0.6) {
      final span = st.askSpan!;
      final all = cum(span.to) - cum(span.from), out = cumOut(span.to) - cumOut(span.from);
      final outside = out >= 300; // as people would: "yes" if they went for a walk then
      asked++;
      if (outside) answeredOut++;
      st.answerAsk(outside);
      trace('answered ${outside ? 'outside' : 'at home'} (${span.from}–${span.to}: $out of $all outside)');
    }
    await pump();
  }

  /// Closed and opened again, at once: nothing changes.
  Future<void> reload() async {
    final st = s!;
    if (st.pendingBatches.any((b) => now.difference(b.end) > const Duration(hours: 47))) return;
    reloads++;
    String snap(Store x) => [
      x.stepsToday,
      x.outdoorStepsPerDay,
      x.days,
      x.found.keys.toList()..sort(),
      [for (final b in x.pendingBatches) b.toJson()],
      x.countOnlyOutdoor,
      x.habits.toJson(),
    ].toString();
    final before = snap(st);
    st.stopLive();
    await pump();
    trace('closed and opened at once');
    s = await load();
    watch(s!);
    final after = snap(s!);
    if (before != after) problem('closing and opening Nūr changed what it knew:\n      before $before\n      after  $after');
    s!.startLive();
    await pump();
    newSession = true;
    read();
    await refresh();
  }

  Future<void> check(String when) async {
    final st = s!;
    final day = Store.dayKey(now);
    if (day != lastDay) {
      // A new day: what was today is a past day now.
      lastDay = day;
      lastSteps = 0;
      lastOutdoor = 0;
    }
    if (!fresh) return;
    void expectThat(bool ok, String what) {
      if (!ok) problem('$when: $what');
    }

    final steps = st.stepsToday;
    appMax[day] = max(appMax[day] ?? 0, steps);
    filterAllDay[day] = (filterAllDay[day] ?? true) && st.placeFilterLive;
    expectThat(steps >= lastSteps, "today's steps went down: $lastSteps → $steps");
    lastSteps = steps;
    final trueToday = cum(now) - cum(midnight(now));
    expectThat(
      steps <= trueToday + (slack[day] ?? 0),
      'more steps than taken: $steps, taken today $trueToday (+${slack[day] ?? 0} last evening)',
    );
    final floor = max(floorHc[day] ?? 0, floorCounter[day] ?? 0);
    expectThat(
      steps >= floor,
      'steps Nūr saw were lost: $steps, at least $floor seen (Health Connect ${floorHc[day]}, counter ${floorCounter[day]})',
    );

    final outdoor = st.outdoorStepsPerDay[day] ?? 0;
    if (st.placeFilterLive) {
      expectThat(
        outdoor + st.pendingStepsToday <= steps,
        'counted twice: outdoor $outdoor + waiting ${st.pendingStepsToday} > steps $steps',
      );
    }
    expectThat(outdoor >= lastOutdoor, "today's outdoor steps went down: $lastOutdoor → $outdoor");
    lastOutdoor = outdoor;
    expectThat(
      st.todayMetres == metresFor(st.stepsForGoal, st.strideCm),
      "today's metres ${st.todayMetres} are not its steps' ${metresFor(st.stepsForGoal, st.strideCm)} (${st.stepsForGoal} steps)",
    );
    expectThat(
      st.shownMetres >= 0 && st.shownMetres <= st.todayMetres && st.countingMetres >= 0,
      'shown ${st.shownMetres}, counting ${st.countingMetres}',
    );

    // Past days only grow, and never past the steps of that day.
    for (final e in st.days.entries.where((e) => e.key != day)) {
      expectThat(e.value >= (pastDays[e.key] ?? 0), '${e.key} went down: ${pastDays[e.key]} → ${e.value} m');
      final d = DateTime.parse(e.key);
      final cap = max(appMax[e.key] ?? 0, hc ? dayAll(d) : 0);
      expectThat(e.value <= metresFor(cap, st.strideCm), '${e.key}: ${e.value} m, more than its ${metresFor(cap, st.strideCm)} m');
    }
    for (final e in st.outdoorStepsPerDay.entries) {
      expectThat(
        e.value >= (outdoorHigh[e.key] ?? 0),
        '${e.key}: outdoor steps once counted were lost: ${outdoorHigh[e.key]} → ${e.value}',
      );
    }
    for (final e in st.outdoorStepsPerDay.entries.where((e) => e.key != day)) {
      expectThat(e.value >= (pastOutdoor[e.key] ?? 0), '${e.key} outdoor went down: ${pastOutdoor[e.key]} → ${e.value}');
      final cap = max(appMax[e.key] ?? 0, hc ? dayAll(DateTime.parse(e.key)) : 0);
      expectThat(e.value <= cap, '${e.key}: outdoor ${e.value}, more than its $cap steps');
    }
    pastDays = {...st.days}..remove(day);
    pastOutdoor = {...st.outdoorStepsPerDay}..remove(day);

    for (final b in st.pendingBatches) {
      expectThat(
        b.steps > 0 && !b.start.isAfter(b.end) && !b.end.isAfter(now.add(const Duration(minutes: 1))) && Store.dayKey(b.end) == b.day,
        'odd waiting steps: ${b.toJson()}',
      );
    }
    if (st.askSteps > 0) {
      final span = st.askSpan!;
      expectThat(!span.from.isAfter(span.to) && !span.to.isAfter(now.add(const Duration(minutes: 1))), 'odd question span $span');
    }
    final ids = {for (final l in allLights) l.id};
    expectThat(st.found.keys.every(ids.contains), 'unknown light found');
    expectThat(st.found.keys.toSet().containsAll(found), 'a found light was lost');
    found = st.found.keys.toSet();
  }

  /// How close the days came to the truth (printed, not checked: telling a walk from the house is a
  /// guess, and without Health Connect the steps after Nūr was last opened are unknown to it).
  Map<String, int> accuracy() {
    final st = s;
    final a = <String, int>{};
    void add(String k, int v) => a[k] = (a[k] ?? 0) + v;
    if (st == null) return a;
    final kind = hc ? 'hc' : 'counter';
    for (final e in filterAllDay.entries) {
      if (e.key == installDay || e.key == Store.dayKey(now)) continue;
      final d = DateTime.parse(e.key);
      if (e.value) {
        final app = st.outdoorStepsPerDay[e.key] ?? 0, t = dayOut(d);
        add('out.days', 1);
        add('out.truth', t);
        add('out.over', max(0, app - t));
        add('out.under', max(0, t - app));
      } else if (!filterAllDay.values.any((x) => x)) {
        final app = st.days[e.key] ?? 0, t = metresFor(dayAll(d), st.strideCm);
        add('$kind.days', 1);
        add('$kind.truth', t);
        add('$kind.over', max(0, app - t));
        add('$kind.under', max(0, t - app));
      }
    }
    return a;
  }
}

Future<_World> _runWorld(int seed, int days, DateTime day0) {
  final w = _World(seed, days)..now = day0;
  Clock.debugNow = () => w.now;
  final done = Completer<_World>();
  runZonedGuarded(
    () async {
      await w.run(day0);
      if (!done.isCompleted) done.complete(w);
    },
    (e, st) {
      w.problems.add('uncaught: $e\n${st.toString().split('\n').take(8).join('\n')}');
      if (!done.isCompleted) done.complete(w);
    },
  );
  return done.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestContent);
  tearDownAll(() => Clock.debugNow = DateTime.now);

  const one = int.fromEnvironment('NUR_WORLD', defaultValue: -1);
  const worlds = int.fromEnvironment('NUR_WORLDS', defaultValue: 30);
  const days = int.fromEnvironment('NUR_SIM_DAYS', defaultValue: 14);

  test('$worlds people, $days days each: the day only grows, no step counted twice or lost, '
      'closing Nūr changes nothing, no hidden error', () async {
    final real = testClock()();
    final day0 = DateTime(real.year, real.month, real.day - days ~/ 2); // the tests' day in the middle
    final printed = debugPrint;
    final hidden = <String>[];
    debugPrint = (String? m, {int? wrapWidth}) {
      if (m != null && (m.contains('failed') || m.contains('Failed'))) hidden.add(m);
    };
    final keep = CreditLog.keep;
    CreditLog.keep = const String.fromEnvironment('NUR_TRACE').isNotEmpty;
    final broken = <String>[];
    final stats = <String, int>{};
    final furthest = <(double, String)>[]; // the worlds whose outdoor steps were furthest from the truth
    void add(String k, int v) => stats[k] = (stats[k] ?? 0) + v;
    try {
      for (final seed in one >= 0 ? [one] : List.generate(worlds, (i) => i)) {
        hidden.clear();
        final w = await _runWorld(seed, days, day0);
        final a = w.accuracy()..forEach(add);
        if ((a['out.truth'] ?? 0) > 0) {
          final off = ((a['out.over'] ?? 0) + (a['out.under'] ?? 0)) / a['out.truth']!;
          final share =
              'too many ${(100 * (a['out.over'] ?? 0) / a['out.truth']!).round()}%, too few ${(100 * (a['out.under'] ?? 0) / a['out.truth']!).round()}%';
          furthest.add((off, '$share: ${w.describe}'));
        }
        add('asked', w.asked);
        add('yes', w.answeredOut);
        add('days', days);
        add('reloads', w.reloads);
        add('opens', w.opens);
        add('overCap', w.overCap);
        add('overCapTaken', w.overCapTaken);
        add('overCapShare', w.overCapShare);
        add('counterDays', w.hc ? 0 : days);
        add('walked', w.cum(w.segs.last.end) - w.cum(day0));
        add('walkedDays', days + 2);
        final p = [...w.problems, for (final h in hidden.take(3)) 'hidden error: $h'];
        if (p.isNotEmpty) broken.add('${w.describe}\n    ${p.join('\n    ')}');
      }
    } finally {
      debugPrint = printed;
      CreditLog.keep = keep;
    }
    String pct(String k) {
      final of = stats['$k.truth'] ?? 0;
      String p(int x) => of == 0 ? '-' : '${(100 * x / of).toStringAsFixed(1)}%';
      return '${stats['$k.days'] ?? 0} days: ${p(stats['$k.over'] ?? 0)} too many, ${p(stats['$k.under'] ?? 0)} too few';
    }

    // ignore: avoid_print
    print(
      'Step worlds: ${one >= 0 ? 1 : worlds} people × $days days, Nūr opened ${stats['opens']} times, '
      'closed and opened at once ${stats['reloads']} times.\n'
      '  Only outdoor walks, outdoor steps: ${pct('out')}.\n'
      '  All steps, with Health Connect (metres): ${pct('hc')}.\n'
      '  All steps, the step counter alone (metres): ${pct('counter')}.\n'
      '  People walked ${stats['walked']! ~/ stats['walkedDays']!} steps a day on average. Without Health Connect, '
      '${stats['overCap']} of ${stats['counterDays']} days began with over 30 000 steps since the last reading: '
      '${stats['overCapShare']} counted as those mornings\' share, ${stats['overCapTaken']} taken.\n'
      '  "Were you outside?" answered ${stats['asked']} times in ${stats['days']} days (${stats['yes']} yes).\n'
      '  Furthest from the truth:\n${(furthest..sort((a, b) => b.$1.compareTo(a.$1))).take(5).map((f) => '    ${f.$2}').join('\n')}\n'
      '${broken.isEmpty ? '  Every rule held.' : '  ${broken.length} worlds broke a rule:\n  ${broken.join('\n  ')}'}',
    );
    expect(broken, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
