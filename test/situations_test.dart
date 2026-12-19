// Nūr in everyday situations: flight mode, at home with places pinned, nothing pinned, no Health
// Connect, and when "Were you outside?" comes. Each test prints what the app would show.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:nur/clock.dart';
import 'package:nur/core/home_habits.dart';
import 'package:nur/core/light.dart';
import 'package:nur/core/sun_times.dart';
import 'package:nur/core/walk_timeline.dart';
import 'package:nur/credit_log.dart';
import 'package:nur/place_gate.dart';
import 'package:nur/places.dart';
import 'package:nur/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:intl/intl.dart';
import 'package:nur/l10n/app_localizations.dart';
import 'package:nur/main.dart';

import 'nur_test.dart' show FakeGate, FakeSteps, loadTestContent, settle, store;
import 'test_clock.dart';

const home = Place(id: 'p-home', lat: 50.86456, lng: 6.15472, radiusM: 100, name: 'Home');
LocationFix fixAt(double metresNorth, {double acc = 10}) => LocationFix(50.86456 + metresNorth / 111195, 6.15472, acc, Clock.now());
// Fresh each time: a fix carries the time it was had.
LocationFix get atHome => fixAt(3, acc: 12);
LocationFix get outside => fixAt(600, acc: 15);

/// A phone with Health Connect or not, places pinned or not, "only outdoor walks" on or off.
Future<(Store, FakeSteps, FakeGate)> phone({bool hc = true, bool pinned = true, bool outdoorOnly = true}) async {
  final steps = FakeSteps()..isConnected = hc;
  final gate = FakeGate();
  final s = await store(
    steps: steps,
    gate: gate,
    places: pinned ? [home] : [],
    saved: {
      'nur.v1': jsonEncode({'welcomed': true, 'countOnlyOutdoor': outdoorOnly}),
    },
  );
  await CreditLog.clear();
  return (s, steps, gate);
}

/// Health Connect that answers for past days only when [answer] completes.
class _SlowHistory extends FakeSteps {
  final answer = Completer<void>();

  @override
  Future<int?> stepsOn(DateTime day) async {
    await answer.future;
    return super.stepsOn(day);
  }
}

/// [n] steps a minute from [from], for [minutes] (Health Connect's step records).
List<(DateTime, DateTime, int)> perMinute(DateTime from, int minutes, int n) => [
  for (var m = 0; m < minutes; m++) (from.add(Duration(minutes: m)), from.add(Duration(minutes: m + 1)), n),
];

/// Short bursts around the house: 15 steps every 3 minutes.
List<(DateTime, DateTime, int)> aroundTheHouse(DateTime from, int minutes) => [
  for (var m = 0; m < minutes; m += 3) (from.add(Duration(minutes: m)), from.add(Duration(minutes: m + 1)), 15),
];

String today() => Store.dayKey(Clock.now());
int counted(Store s) => s.outdoorStepsPerDay[today()] ?? 0;

/// What Today shows under the circle now.
String todayLine(Store s) {
  if (s.countingLineUp) return '"${s.countingMetres} m being counted…"';
  if (s.askSpan case final a?) {
    return '"${metresFor(s.askSteps, s.strideCm)} m between ${hhmm(a.from)} and ${hhmm(a.to)}, while Nūr was closed. Were you outside?" [Yes, outside] [No, at home]';
  }
  if (s.showPlacesHint) return '(pin-a-place hint)';
  return '(nothing)';
}

Future<void> report(String title, Store s) async {
  final log = (await CreditLog.read()).reversed.map((l) => l.substring(16)).toList();
  // ignore: avoid_print
  print(
    '\n=== $title\n'
    '  steps today ${s.stepsToday}, counted as outdoor ${counted(s)}, today ${s.todayMetres} m\n'
    '  pending ${[for (final b in s.pendingBatches) '${b.steps}${b.afterHome ? ' afterHome' : ''}${b.ask ? ' ask' : ''}']}\n'
    '  Today shows: ${todayLine(s)}\n'
    '  log:\n${log.map((l) => '    $l').join('\n')}',
  );
}

/// Nūr closed for [away], the counter going up by [n] meanwhile; then opened. Without Health Connect
/// the steps come only from the counter's first reading after the gap.
Future<void> closedThenOpened(Store s, FakeSteps steps, int n, Duration away, {bool readingAfterCheck = false, Duration? lastCheck}) async {
  await s.checkAccess();
  await pumpEventQueue();
  steps.live_.add(40000);
  await pumpEventQueue(times: 50);
  s.stopLive();
  final then = Clock.now().subtract(away);
  s
    ..seenAt = then
    ..debugRawAt = then
    ..lastPlaceCheckAt = Clock.now().subtract(lastCheck ?? away);
  if (steps.isConnected) steps.todaySteps = s.stepsToday + n;
  await CreditLog.clear();
  // As on resume: the counter, then the check (a fix takes longer than the counter's first reading).
  s.startLive();
  if (readingAfterCheck) {
    await s.refresh();
    await pumpEventQueue(times: 50);
    steps.live_.add(40000 + n);
  } else {
    steps.live_.add(40000 + n);
    await pumpEventQueue();
    await s.refresh();
  }
  await pumpEventQueue(times: 80);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestContent);
  setUpAll(() => Store.justAddedShownFor = Duration.zero);
  setUpAll(() => Clock.debugNow = testClock());
  tearDownAll(() => Clock.debugNow = DateTime.now);

  group('nothing pinned', () {
    test('1a. no places, "only outdoor walks" on: every step counts, no check, no question', () async {
      final (s, steps, gate) = await phone(pinned: false);
      gate.fix = atHome;
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30));
      await report('1a nothing pinned, HC on, 800 steps', s);
      expect(s.placeFilterLive, isFalse);
      expect(s.stepsToday, 800);
      expect(s.todayMetres, metresFor(800, s.strideCm));
      expect(s.askSteps, 0);
      expect(gate.reads, 0, reason: 'no place check without places');
    });

    test('1b. Home pinned, "only outdoor walks" off: every step counts', () async {
      final (s, steps, gate) = await phone(outdoorOnly: false);
      gate.fix = atHome;
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30));
      await report('1b pinned but filter off', s);
      expect(s.todayMetres, metresFor(800, s.strideCm));
      expect(s.askSteps, 0);
    });

    test('1c. walked first, then Home pinned: today so far still counts; after that only outdoor steps add', () async {
      final (s, steps, gate) = await phone(hc: false, pinned: false);
      gate.fix = atHome;
      await closedThenOpened(s, steps, 3000, const Duration(minutes: 40));
      final walked = s.todayMetres;
      List<String> lights() => [for (final l in foundToday(s.todayMetres, Clock.now(), s.goal, s.seenBefore)) l.id];
      final lit = lights();
      expect(walked, metresFor(3000, s.strideCm));
      expect(lit, isNotEmpty);

      // Pinned (the filter starts): nothing disappears.
      await s.addPlace(home);
      await pumpEventQueue(times: 80); // its place check: at home
      s.setTodaySteps(s.stepsForGoal);
      expect(s.placeFilterLive, isTrue);
      expect(counted(s), 3000, reason: 'the steps before pinning still count');
      expect(s.todayMetres, walked);
      expect(lights(), lit);

      // Then: steps at home don't add, a walk outside does.
      steps.live_.add(43040);
      await pumpEventQueue(times: 80);
      await s.refreshPlaceState();
      expect(counted(s), 3000, reason: 'around the house');
      gate.fix = outside;
      await s.refreshPlaceState();
      steps.live_.add(43340);
      await pumpEventQueue(times: 80);
      await report('1c walked, then Home pinned, then 40 steps at home and 300 outside', s);
      expect(counted(s), 3300);
      expect(s.todayMetres, metresFor(3300, s.strideCm));

      // Switched off (every step) and on again: today's number never drops.
      s.setCountOnlyOutdoor(false);
      final all = s.todayMetres;
      expect(all, metresFor(s.stepsToday, s.strideCm));
      s.setCountOnlyOutdoor(true);
      expect(s.todayMetres, all);
    });

    test('1d. Home pinned with the filter off, walked, then switched on: today so far still counts', () async {
      final (s, steps, gate) = await phone(hc: false, outdoorOnly: false);
      gate.fix = atHome;
      await closedThenOpened(s, steps, 2000, const Duration(minutes: 30));
      final walked = s.todayMetres;
      expect(walked, metresFor(2000, s.strideCm));
      s.setCountOnlyOutdoor(true);
      expect(s.placeFilterLive, isTrue);
      expect(counted(s), 2000);
      expect(s.todayMetres, walked);
    });
  });

  group('at home, pinned', () {
    test('2a. HC on: steps around the house after a HOME check are dropped, no question', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome;
      await s.refreshPlaceState();
      steps.records = aroundTheHouse(Clock.now().subtract(const Duration(minutes: 40)), 40);
      await closedThenOpened(s, steps, 200, const Duration(minutes: 40));
      await report('2a at home, HC on, 200 house steps', s);
      expect(counted(s), 0);
      expect(s.askSteps, 0);
      expect(s.pendingBatches, isEmpty);
    });

    test('2b. HC on: a walk while closed, home again before opening: the timeline counts it, no question', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome;
      await s.refreshPlaceState();
      final left = Clock.now().subtract(const Duration(minutes: 40));
      steps.records = [
        ...perMinute(left.add(const Duration(minutes: 5)), 20, 100),
        ...aroundTheHouse(left.add(const Duration(minutes: 28)), 12),
      ];
      await closedThenOpened(s, steps, 2000 + 60, const Duration(minutes: 40));
      await report('2b at home, HC on, 20-min walk then home', s);
      expect(counted(s), 2000);
      expect(s.askSteps, 0);
    });

    test('2c. HC on: a walk while closed, opened outside: OUT counts it', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome;
      await s.refreshPlaceState();
      gate.fix = outside;
      await closedThenOpened(s, steps, 1500, const Duration(minutes: 20));
      await report('2c HC on, opened outside', s);
      expect(counted(s), 1500);
    });

    test('2d. steps while Nūr is open at home are held, then dropped by the check', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome;
      await s.checkAccess();
      await s.refreshPlaceState();
      steps.live_.add(1000);
      await pumpEventQueue(times: 50);
      steps.live_.add(1040);
      await pumpEventQueue(times: 80);
      await s.refreshPlaceState();
      await report('2d open at home, 40 live steps', s);
      expect(counted(s), 0);
      expect(s.pendingStepsToday, 0);
    });
  });

  group('no Health Connect (counter only)', () {
    test('3a. after HOME, 300 steps while closed (under 500): dropped without asking', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 300, const Duration(minutes: 30));
      await report('3a no HC, 300 steps, at home', s);
      expect(s.askSteps, 0);
      expect(counted(s), 0);
    });

    test('3b. after HOME, 800 steps while closed, opened at home: Today asks', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30));
      await report('3b no HC, 800 steps, opened at home', s);
      expect(s.askSteps, 800);
      s.answerAsk(true);
      await report('3b … answered "Yes, outside"', s);
      expect(counted(s), 800);
      expect(s.askSteps, 0);
    });

    test('3c. as 3b, answered "No, at home": dropped', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30));
      s.answerAsk(false);
      await report('3c no HC, answered "No, at home"', s);
      expect(counted(s), 0);
      expect(s.askSteps, 0);
    });

    test('3d. after HOME, 800 steps while closed, opened outside: counted, no question', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      gate.fix = outside;
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30));
      await report('3d no HC, opened outside', s);
      expect(s.askSteps, 0);
      expect(counted(s), 800);
    });

    test('3e. the counter\'s first reading comes after the check: when does the question come?', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30), readingAfterCheck: true);
      await report('3e no HC, reading after the check', s);
      expect(s.askSteps, 800, reason: 'asked at once, not at the next check');
    });

    test('3f. walking with Nūr open (no HC): live steps count by the place check', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = outside;
      await s.checkAccess();
      await s.refreshPlaceState();
      steps.live_.add(5000);
      await pumpEventQueue(times: 50);
      steps.live_.add(5300);
      await pumpEventQueue(times: 80);
      await report('3f no HC, open outside, 300 live steps', s);
      expect(counted(s), 300);
    });
  });

  group('flight mode (no fix indoors)', () {
    test('4a. at home, HC on, after HOME: the timeline settles without a fix', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome;
      await s.refreshPlaceState();
      gate.fix = null; // flight mode, indoors
      final left = Clock.now().subtract(const Duration(minutes: 40));
      steps.records = [
        ...perMinute(left.add(const Duration(minutes: 5)), 10, 100),
        ...aroundTheHouse(left.add(const Duration(minutes: 20)), 12),
      ];
      await closedThenOpened(s, steps, 1000 + 60, const Duration(minutes: 40));
      await report('4a flight mode, HC on, walk + house steps', s);
      expect(counted(s), 1000);
      expect(s.askSteps, 0);
    });

    test('4b. at home, no HC, after HOME, 800 steps: no fix, so no question (yet)', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      gate.fix = null;
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30));
      await report('4b flight mode, no HC, 800 steps', s);
      expect(s.askSteps, 0, reason: 'no fix: no word on where you are yet');
      gate.fix = atHome;
      await s.refreshPlaceState();
      await report('4b … flight mode off, HOME check', s);
      expect(s.askSteps, 800);
    });

    test('4c. no HC, last verdict OUT, 10 min unseen at home: held until a fix', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = outside;
      await s.refreshPlaceState();
      gate.fix = null;
      s.lastPlaceCheckAt = Clock.now().subtract(const Duration(hours: 1));
      await closedThenOpened(s, steps, 400, const Duration(minutes: 10), lastCheck: const Duration(hours: 1));
      for (var i = 0; i < 4; i++) {
        await s.refreshPlaceState();
      }
      await report('4c flight mode, no HC, 400 steps held', s);
      expect(s.pendingStepsToday, 400, reason: 'no fix and no step timeline: held');
    });

    test('4d. no HC, steps while open indoors with no fix: what Today shows', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = null;
      await s.checkAccess();
      await s.refreshPlaceState();
      steps.live_.add(7000);
      await pumpEventQueue(times: 50);
      steps.live_.add(7060);
      await pumpEventQueue(times: 80);
      await s.refreshPlaceState();
      await report('4d flight mode, no HC, open, 60 live steps', s);
    });

    test('4e. flight mode outside: GPS still gives a fix, the walk counts', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = outside;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 1200, const Duration(minutes: 20));
      await report('4e flight mode, outside with GPS', s);
      expect(counted(s), 1200);
    });

    test('4f. precise location off (approximate only) behaves like flight mode', () async {
      final (s, steps, gate) = await phone();
      gate
        ..precise = false
        ..fix = null; // LocationGate.read returns null without precise location
      expect(await s.locationIsPreciseEnough(), isFalse);
    });
  });

  group('edges', () {
    test('5a. a 12-minute walk while closed, last verdict not HOME, opened at home', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome; // never checked before: last verdict unknown
      final left = Clock.now().subtract(const Duration(minutes: 13));
      steps.records = perMinute(left, 12, 100);
      await closedThenOpened(s, steps, 1200, const Duration(minutes: 13));
      await report('5a 12-min walk, verdict unknown, opened at home', s);
      expect(counted(s), 1200, reason: 'the walk home, placed by the step timeline, not dropped by the HOME fix');
    });

    test('5b. an unanswered question from 3 days ago, on app start', () async {
      final old = Clock.now().subtract(const Duration(days: 3));
      final b = PendingBatch(day: Store.dayKey(old), start: old, end: old, steps: 900, ask: true);
      final s = await store(
        places: [home],
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'countOnlyOutdoor': true,
            'pendingBatches': [b.toJson()],
          }),
        },
      );
      expect(s.askSteps, 0);
      expect(s.outdoorStepsPerDay[Store.dayKey(old)], 900, reason: 'unanswered for 48 hours: counted');
    });

    test('5c. yesterday\'s unanswered question is still asked today', () async {
      final y = Clock.now().subtract(const Duration(days: 1));
      final b = PendingBatch(day: Store.dayKey(y), start: y, end: y, steps: 900, ask: true);
      final s = await store(
        places: [home],
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'countOnlyOutdoor': true,
            'pendingBatches': [b.toJson()],
          }),
        },
      );
      expect(s.askSteps, 900);
      expect(s.askSpan!.day, Store.dayKey(y), reason: 'Today says "Yesterday, … between … and …"');
    });
  });

  group('fewer questions', () {
    test('6a. no HC: a short walk while closed, at a walking pace all along, counts without asking', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 1500, const Duration(minutes: 15));
      await report('6a no HC, 1500 steps in 15 min, opened at home', s);
      expect(s.askSteps, 0);
      expect(counted(s), 1500);
    });

    test("6b. no HC: another app's fix from during the walk puts you out: counted", () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      // A map on the walk, 30 minutes ago, 900 m from home.
      gate.known = LocationFix(fixAt(900).lat, fixAt(900).lng, 20, Clock.now().subtract(const Duration(minutes: 30)));
      await closedThenOpened(s, steps, 1100, const Duration(minutes: 60));
      await report("6b no HC, another app's OUT fix meanwhile", s);
      expect(s.askSteps, 0);
      expect(counted(s), 1100);
    });

    test('6c. no HC: 800 steps over four hours at home are your usual steps: no question', () async {
      atHour(15); // an afternoon at home (the night hours count no steps)
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 800, const Duration(hours: 4));
      await report('6c no HC, 800 steps in 4 h at home', s);
      expect(s.askSteps, 0);
      expect(counted(s), 0);
      expect(s.pendingBatches, isEmpty);
    });

    test('6d. "No, at home" teaches your usual steps: the same next time is not asked', () async {
      atHour(15); // an afternoon at home
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 1400, const Duration(hours: 3));
      expect(s.askSteps, 1400, reason: 'first time: 1040 beyond 2 a minute');
      s.answerAsk(false);
      expect(s.habits.rate, closeTo((1400 + 720) / 540, 0.01), reason: 'moved toward 7.8 a minute, not all the way');
      await closedThenOpened(s, steps, 1300, const Duration(hours: 3));
      expect(s.askSteps, 1300, reason: 'still beyond the usual: asked');
      s.answerAsk(false);
      expect(s.habits.rate, closeTo((1400 + 1300 + 720) / 720, 0.01));
      await closedThenOpened(s, steps, 1250, const Duration(hours: 3));
      await report('6d no HC, the third time', s);
      expect(s.askSteps, 0, reason: 'usual for you now');
    });

    test('6e. a treadmill: "No, at home" at a walking pace stops that pace counting by itself', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      s.habits.add(
        Clock.now().subtract(const Duration(hours: 5)),
        Clock.now().subtract(const Duration(hours: 4, minutes: 40)),
        2000,
        answered: true,
      );
      await closedThenOpened(s, steps, 1500, const Duration(minutes: 15)); // 100 a minute, as on the treadmill
      await report('6e treadmill user, 1500 steps in 15 min', s);
      expect(s.askSteps, 1500, reason: 'asked, not counted: this pace was at home before');
    });

    test('6f. flight mode at home, HOME at the last check: steps while open are not counted later', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await s.checkAccess();
      gate.fix = null;
      s.placeState = AtPlace.unknown; // as after a restart: no word now
      steps.live_.add(3000);
      await pumpEventQueue(times: 50);
      steps.live_.add(3120);
      await pumpEventQueue(times: 80);
      await report('6f flight mode at home, 120 live steps', s);
      expect(todayLine(s), '(nothing)', reason: 'not shown as being counted');
      gate.fix = atHome; // flight mode off, much later
      await s.refreshPlaceState();
      expect(counted(s), 0, reason: 'the HOME fix drops them');
      expect(s.pendingBatches, isEmpty);
    });

    test('6g. no fix for 10 minutes: no longer shown as being counted', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = null;
      await s.refreshPlaceState();
      final t = Clock.now().subtract(const Duration(minutes: 12));
      s.pendingBatches = [PendingBatch(day: today(), start: t, end: t.add(const Duration(minutes: 1)), steps: 80)];
      await s.refreshPlaceState();
      expect(s.pendingStepsToday, 80);
      expect(todayLine(s), '(nothing)');
    });

    test('6h. a broken step timeline does not stop the place checks', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome;
      await s.refreshPlaceState();
      steps.recordsFail = true;
      await closedThenOpened(s, steps, 900, const Duration(minutes: 40));
      gate.fix = outside;
      await s.refreshPlaceState();
      expect(s.placeState, AtPlace.out, reason: 'checks still run');
    });

    test('6j. no HC, the first reading of the day: judged (and asked) from last evening, not midnight', () async {
      atHour(15); // opened in the afternoon: last evening, the night and the morning unseen
      final now = Clock.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 20);
      final steps = FakeSteps();
      final gate = FakeGate()..fix = atHome;
      final s = await store(
        steps: steps,
        gate: gate,
        places: [home],
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'countOnlyOutdoor': true,
            'lastVerdict': 'home',
            'steps': {
              'day': Store.dayKey(yesterday),
              'n': 4000,
              'rawDay': Store.dayKey(yesterday),
              'raw': 50000,
              'rawSteps': 4000,
              'rawAt': yesterday.millisecondsSinceEpoch,
              'seenAt': yesterday.millisecondsSinceEpoch,
            },
          }),
        },
      );
      await CreditLog.clear();
      await s.checkAccess();
      await pumpEventQueue();
      steps.live_.add(51800); // last evening's steps and today's, in one
      await pumpEventQueue();
      await s.refreshPlaceState();
      await pumpEventQueue(times: 80);
      await report('6j no HC, first reading of the day', s);
      expect(s.askSteps, 1800);
      expect(s.askSpan!.from, yesterday, reason: 'Today says "since yesterday 20:00"');
      s.answerAsk(false);
      // 20–24 as the clock really ran (an hour more where it went back at midnight, as in Chile in April).
      final evening = DateTime(now.year, now.month, now.day).difference(yesterday).inMinutes;
      expect(s.habits.samples.single.minutes, evening + 9 * 60, reason: '20–24 and 06–15 awake, not 06–15 alone');
    });

    test('6j2. no HC, the day\'s first reading after 30 000+ steps: today\'s share, not none (step worlds)', () async {
      atHour(18); // last read yesterday at 08:00: 34 hours of steps in one reading
      final now = Clock.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 8);
      Future<Store> opened(int since) async {
        final steps = FakeSteps();
        final s = await store(
          steps: steps,
          saved: {
            'nur.v1': jsonEncode({
              'welcomed': true,
              'steps': {
                'day': Store.dayKey(yesterday),
                'n': 2000,
                'rawDay': Store.dayKey(yesterday),
                'raw': 100000,
                'rawSteps': 2000,
                'rawAt': yesterday.millisecondsSinceEpoch,
              },
            }),
          },
        );
        await s.checkAccess();
        await pumpEventQueue();
        steps.live_.add(100000 + since);
        await pumpEventQueue();
        return s;
      }

      expect((await opened(12000)).stepsToday, 12000, reason: 'up to 30 000: all of them, as before');
      final s = await opened(34000);
      // Awake 08–24 yesterday and 06–18 today: 12 of the 28 waking hours are today's.
      final share = 34000 * awakeMinutes(DateTime(now.year, now.month, now.day), now) / awakeMinutes(yesterday, now);
      expect(s.stepsToday, share.round(), reason: 'more: today\'s share of them, not none');
      expect(s.stepsToday, inInclusiveRange(13500, 15700)); // 14 571 (a clock change moves it a little)
    });

    test('6k. "Forget all walks" forgets the outdoor steps, held steps and what was learned', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 1500, const Duration(minutes: 15)); // counted by its pace
      s.habits.add(Clock.now().subtract(const Duration(hours: 3)), Clock.now(), 600);
      expect(counted(s), 1500);
      s.forgetAll();
      s.setTodaySteps(s.stepsForGoal);
      expect(s.todayMetres, 0);
      expect(s.outdoorStepsPerDay, isEmpty);
      expect(s.habits.samples, isEmpty);
      expect(s.pendingBatches, isEmpty);
    });

    test('6i. the question says when', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 800, const Duration(minutes: 30));
      final span = s.askSpan!;
      expect(span.day, today());
      expect(span.to.difference(span.from).inMinutes, inInclusiveRange(29, 30));
    });
  });

  group('walk detection (no Health Connect)', () {
    test('8a. on only while the outdoor filter is: not with nothing pinned, off when unpinned', () async {
      final (s, _, _) = await phone(hc: false, pinned: false);
      await s.checkAccess();
      expect(s.steps is FakeSteps && (s.steps as FakeSteps).walkDetectionOn, isFalse);
      await s.addPlace(home);
      expect((s.steps as FakeSteps).walkDetectionOn, isTrue);
      await s.removePlace(home.id);
      expect((s.steps as FakeSteps).walkDetectionOn, isFalse);
    });

    test('8b. a 20-minute walk at a normal pace in a 2-hour gap: counted, the steps at home not, no question', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.checkAccess();
      await s.refreshPlaceState();
      final left = Clock.now().subtract(const Duration(minutes: 90));
      steps.onFoot = [(left, OnFoot.walkStart), (left.add(const Duration(minutes: 20)), OnFoot.walkEnd)];
      await closedThenOpened(s, steps, 2600, const Duration(hours: 2));
      await report('8b walk detection, 20-min walk in 2 h', s);
      expect(s.askSteps, 0);
      expect(counted(s), 2200, reason: '20 minutes at 110 a minute');
      expect(s.pendingBatches, isEmpty, reason: 'the 400 around the house dropped by the HOME check');
    });

    test('8c. no walk seen: the other rules decide (asked here)', () async {
      final (s, steps, gate) = await phone(hc: false);
      gate.fix = atHome;
      await s.checkAccess();
      await s.refreshPlaceState();
      await closedThenOpened(s, steps, 1500, const Duration(hours: 2));
      expect(s.askSteps, 1500);
    });

    test('8d. with Health Connect, its step timeline comes first', () async {
      final (s, steps, gate) = await phone();
      gate.fix = atHome;
      await s.checkAccess();
      await s.refreshPlaceState();
      final left = Clock.now().subtract(const Duration(minutes: 90));
      steps
        ..onFoot = [(left, OnFoot.walkStart), (left.add(const Duration(minutes: 20)), OnFoot.walkEnd)]
        ..records = perMinute(left, 20, 95);
      await closedThenOpened(s, steps, 1900, const Duration(hours: 2));
      expect(counted(s), 1900, reason: 'the timeline: 95 a minute, all of it');
    });
  });

  group('past days Nūr did not see', () {
    late final now = Clock.now(); // read in a test, after the tests' clock is set
    DateTime dayAgo(int n, [int hour = 0]) => DateTime(now.year, now.month, now.day - n, hour);

    /// Nūr last saw 3000 steps yesterday at 17:00; Health Connect has [yesterday] for the day and
    /// [twoDaysAgo] for the day before (never opened), and [records].
    Future<Store> after(int yesterday, {int twoDaysAgo = 0, List<(DateTime, DateTime, int)>? records}) async {
      final steps = FakeSteps()
        ..isConnected = true
        ..todaySteps = 100
        ..history = {Store.dayKey(dayAgo(1)): yesterday, Store.dayKey(dayAgo(2)): twoDaysAgo}
        ..records = records;
      final s = await store(
        steps: steps,
        gate: FakeGate()..fix = atHome,
        places: [home],
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'countOnlyOutdoor': true,
            'outdoorStepsPerDay': {Store.dayKey(dayAgo(1)): 1200},
            'days': {Store.dayKey(dayAgo(1)): metresFor(1200, 75)},
            'steps': {
              'day': Store.dayKey(dayAgo(1)),
              'n': 3000,
              'seenAt': dayAgo(1, 17).millisecondsSinceEpoch,
              'historyDay': Store.dayKey(dayAgo(3)),
            },
          }),
        },
      );
      await CreditLog.clear();
      await s.refresh();
      await pumpEventQueue(times: 50);
      return s;
    }

    test('7a. yesterday evening at home (2000 steps in bursts): not counted', () async {
      final evening = dayAgo(1, 17);
      final s = await after(
        5000,
        records: [for (var i = 0; i < 100; i++) (evening.add(Duration(minutes: 4 * i)), evening.add(Duration(minutes: 4 * i + 1)), 20)],
      );
      await report('7a yesterday evening at home', s);
      expect(s.outdoorStepsPerDay[Store.dayKey(dayAgo(1))], 1200, reason: 'was +2000 before');
    });

    test('7b. yesterday evening, a 20-minute walk: counted', () async {
      final walk = dayAgo(1, 19);
      final s = await after(
        5000,
        records: [for (var m = 0; m < 20; m++) (walk.add(Duration(minutes: m)), walk.add(Duration(minutes: m + 1)), 100)],
      );
      expect(s.outdoorStepsPerDay[Store.dayKey(dayAgo(1))], 3200);
      expect(s.days[Store.dayKey(dayAgo(1))], metresFor(3200, 75));
    });

    test('7c. a day Nūr was never opened: only its walks count', () async {
      final d = dayAgo(2, 8);
      final s = await after(
        3000,
        twoDaysAgo: 6000,
        records: [
          for (var m = 0; m < 30; m++) (d.add(Duration(minutes: m)), d.add(Duration(minutes: m + 1)), 100), // 3000 walking
          for (var i = 0; i < 100; i++) (d.add(Duration(minutes: 60 + 6 * i)), d.add(Duration(minutes: 61 + 6 * i)), 30), // 3000 at home
        ],
      );
      await report('7c a day never opened', s);
      expect(s.outdoorStepsPerDay[Store.dayKey(dayAgo(2))], 3000, reason: 'was 6000 before');
    });

    test('7d. no step timeline: counted, as before', () async {
      final s = await after(5000);
      expect(s.outdoorStepsPerDay[Store.dayKey(dayAgo(1))], 3200);
    });

    test('7e. steps counted while Health Connect is read for the past days stay counted (found by the step worlds)', () async {
      final steps = _SlowHistory()..isConnected = true;
      final s = await store(
        steps: steps,
        gate: FakeGate()..fix = outside,
        places: [home],
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'countOnlyOutdoor': true,
            'steps': {'historyDay': Store.dayKey(dayAgo(1))},
          }),
        },
      );
      await s.refreshPlaceState(); // out
      s.startLive();
      steps.live_.add(1000);
      await pumpEventQueue();
      steps.live_.add(1300); // walking, watched: 300 counted
      await pumpEventQueue();
      final reading = s.refresh(); // yesterday, from Health Connect: it takes a moment
      await pumpEventQueue();
      steps.live_.add(1700); // 400 more meanwhile
      await pumpEventQueue();
      expect(counted(s), 700);
      steps.answer.complete();
      await reading;
      await report('7e outdoor steps while the past days are read', s);
      expect(counted(s), 700, reason: 'not the 300 from before Health Connect was asked');
      expect(s.todayMetres, metresFor(700, s.strideCm));
    });
  });

  group('no history of where you were', () {
    test('a check\'s position is never saved: only whether you were at a place, and when you were away', () async {
      final gate = FakeGate()..fix = LocationFix(51.234567, 7.654321, 9, Clock.now());
      final s = await store(
        places: [home],
        gate: gate,
        saved: {
          'nur.v1': jsonEncode({'welcomed': true, 'countOnlyOutdoor': true}),
        },
      );
      await s.refreshPlaceState();
      expect(s.placeState, AtPlace.out);
      expect(s.lastPlaceCheckFix, isNotNull, reason: 'in memory, for Diagnostics');
      await Future<void>.delayed(const Duration(milliseconds: 50)); // the save
      final prefs = await SharedPreferences.getInstance();
      final saved = [for (final k in prefs.getKeys()) '${prefs.get(k)}'].join('\n');
      expect((jsonDecode(prefs.getString('nur.v1')!) as Map)['lastPlaceCheckAt'], isNotNull, reason: 'saved after the check');
      expect((jsonDecode(prefs.getString('nur.v1')!) as Map)['awayAt'], hasLength(1), reason: 'only the time');
      expect(saved, isNot(contains('51.23')));
      expect(saved, isNot(contains('7.65')));
      expect(saved, isNot(contains('lastPlaceCheckFix')));
    });

    test('"Forget all walks" forgets walk detection\'s times too, and it stays on', () async {
      final (s, steps, _) = await phone(hc: false);
      await s.checkAccess();
      steps.onFoot = [(Clock.now().subtract(const Duration(hours: 1)), OnFoot.walkStart)];
      s.forgetAll();
      await Future<void>.delayed(Duration.zero);
      expect(steps.onFoot, isEmpty);
      expect(steps.walkDetectionOn, isTrue, reason: 'still wanted: the outdoor filter is on');
    });

    test('a Google Play build keeps no step log (its lines say how far from your places), and forgets an old one', () async {
      CreditLog.keep = false;
      addTearDown(() => CreditLog.keep = true);
      final s = await store(
        places: [home],
        gate: FakeGate()..fix = outside,
        saved: {
          'nur.v1': jsonEncode({'welcomed': true, 'countOnlyOutdoor': true}),
          'nur.debugCreditLog': ['01.01 10:00:00  CHECK → OUT (fix ±9 m, 3s old, 600 m from "Home" (r 100))'],
        },
      );
      expect(await CreditLog.read(), isEmpty, reason: 'an older Nūr\'s log forgotten');
      await s.refreshPlaceState();
      CreditLog.add('CHECK → OUT');
      expect(await CreditLog.read(), isEmpty);
      expect((await SharedPreferences.getInstance()).getStringList('nur.debugCreditLog'), isNull);
    });
  });

  group('the question on Today says when', () {
    late final now = Clock.now(); // read in a test, after the tests' clock is set
    DateTime on(int daysAgo, int hour) => DateTime(now.year, now.month, now.day - daysAgo, hour);

    Future<void> question(
      WidgetTester tester,
      DateTime from,
      DateTime to, {
      String? day,
      String lang = 'en',
      Size size = const Size(412, 915),
      double text = 1,
    }) async {
      atHour(15); // the questions are about walks this morning and afternoon, last evening and before
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final b = PendingBatch(day: day ?? Store.dayKey(to), start: from, end: to, steps: 800, ask: true);
      final st = await store(
        places: [home],
        gate: FakeGate()..fix = atHome,
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'language': lang,
            'countOnlyOutdoor': true,
            'pendingBatches': [b.toJson()],
          }),
        },
      );
      await tester.pumpWidget(NurApp(store: st));
      await settle(tester);
    }

    testWidgets('today', (tester) async {
      await question(tester, on(0, 13), on(0, 14));
      expect(find.textContaining('between 13:00 and 14:00, while Nūr was closed. Were you outside?'), findsOneWidget);
    });

    testWidgets('since last evening (no Health Connect, the first reading of the day)', (tester) async {
      await question(tester, on(1, 20), on(0, 8), day: Store.dayKey(now));
      expect(find.textContaining('since yesterday 20:00, while Nūr was closed.'), findsOneWidget);
    });

    testWidgets('yesterday', (tester) async {
      await question(tester, on(1, 18), on(1, 19));
      expect(find.textContaining(RegExp(r'^Yesterday, .* between 18:00 and 19:00, while')), findsOneWidget);
    });

    for (final (lang, yes) in [('en', 'Yes, outside'), ('de', 'Ja, draußen'), ('ar', 'نعم، في الخارج'), ('ru', 'Да, на улице')]) {
      testWidgets('fits a small phone with large text: $lang', (tester) async {
        await question(tester, on(1, 20), on(0, 8), day: Store.dayKey(now), lang: lang, size: const Size(360, 740), text: 1.3);
        expect(find.text(yes), findsOneWidget);
        expect(find.textContaining('20:00'), findsOneWidget);
      });
    }

    testWidgets('the day before', (tester) async {
      await question(tester, on(2, 16), on(2, 17));
      expect(find.textContaining('On ${DateFormat.MMMd('en').format(on(2, 0))}, '), findsOneWidget);
    });
  });

  group('Settings: what Nūr uses, and why, is in the privacy policy', () {
    for (final lang in ['en', 'de', 'ar', 'ru']) {
      testWidgets('the note and the link, on a small phone with large text: $lang', (tester) async {
        tester.view.physicalSize = const Size(360, 740) * 2;
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final st = await store(
          saved: {
            'nur.v1': jsonEncode({'welcomed': true, 'language': lang}),
          },
        );
        await tester.pumpWidget(NurApp(store: st));
        await settle(tester);
        final l = lookupL(Locale(lang));
        await tester.tap(find.byTooltip(l.settings));
        await settle(tester);
        await tester.scrollUntilVisible(find.text(l.privacyPolicy), 300, scrollable: find.byType(Scrollable).last);
        expect(find.text(l.dataNote).hitTestable(), findsOneWidget);
        expect(find.text(l.privacyPolicy).hitTestable(), findsOneWidget);
        expect(l.dataNote, isNot(contains(RegExp('above|oben|أعلاه|выше'))), reason: 'nothing is listed above any more');
      });
    }
  });

  testWidgets('the first time, no "Today\'s steps seem low?": there are no steps yet. Settings has it', (tester) async {
    final st = await store(saved: {});
    await tester.pumpWidget(NurApp(store: st));
    await settle(tester);
    final l = lookupL(const Locale('en'));
    await tester.tap(find.text(l.begin));
    await settle(tester);
    await tester.tap(find.text(l.next));
    await settle(tester);
    expect(find.text(l.counterTitle, skipOffstage: false), findsOneWidget, reason: 'the steps page');
    expect(find.text(l.stepsLowTitle, skipOffstage: false), findsNothing);

    st.welcome();
    await settle(tester);
    await tester.tap(find.byTooltip(l.settings));
    await settle(tester);
    await tester.scrollUntilVisible(find.text(l.stepsLowTitle), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text(l.stepsLowTitle), findsOneWidget);
  });

  group('Today asks once: "At home now? Pin it"', () {
    Future<Store> asked(WidgetTester tester, String lang) async {
      tester.view.physicalSize = const Size(360, 740) * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final now = Clock.now();
      final st = await store(
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'language': lang,
            'steps': {'installDay': Store.dayKey(DateTime(now.year, now.month, now.day - 2))},
          }),
        },
      );
      st.setTodaySteps(1000);
      await tester.pumpWidget(NurApp(store: st));
      await settle(tester);
      return st;
    }

    for (final lang in ['en', 'de', 'ar', 'ru']) {
      testWidgets('fits a small phone with large text: $lang', (tester) async {
        await asked(tester, lang);
        final l = lookupL(Locale(lang));
        expect(find.text(l.placesHint), findsOneWidget);
        expect(find.text(l.placesHintYes), findsOneWidget);
        expect(find.text(l.placesHintNo), findsOneWidget);
      });
    }

    testWidgets('"No thanks": gone, and never asked again', (tester) async {
      final st = await asked(tester, 'en');
      await tester.tap(find.text('No thanks'));
      await settle(tester);
      expect(find.text(lookupL(const Locale('en')).placesHint), findsNothing);
      expect(st.placesHintDay, 'done');
    });
  });
}
