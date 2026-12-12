import 'dart:async';
import 'dart:math';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' show LocationServiceDisabledException;
import 'package:nur/core/hijri.dart';
import 'package:nur/core/home_habits.dart';
import 'package:nur/core/light.dart';
import 'package:nur/core/moon.dart';
import 'package:nur/core/quran_refs.dart';
import 'package:nur/core/signs.dart';
import 'package:nur/core/qibla.dart';
import 'package:nur/core/sun_times.dart';
import 'package:nur/core/walk_timeline.dart';
import 'package:nur/clock.dart';
import 'package:nur/credit_log.dart';
import 'package:nur/core/widget_theme.dart';
import 'package:nur/home_screen_widget.dart';
import 'package:nur/location.dart';
import 'package:nur/place_gate.dart';
import 'package:nur/places.dart';
import 'package:nur/main.dart';
import 'package:nur/reminder.dart';
import 'package:nur/steps.dart';
import 'package:nur/store.dart';
import 'package:nur/ui/collection.dart';
import 'package:nur/ui/light_card.dart';
import 'package:nur/ui/sky.dart';
import 'package:nur/ui/sign_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The home screen widgets, remembered instead of drawn.
class FakeHomeScreenWidget implements HomeScreenWidget {
  final updates = <({String label, String distance, String sub, String day})>[];
  final prayerUpdates = <({bool on, List<(String, String)> rows, DateTime? tomorrowFajr})>[];
  bool onHome = false;

  @override
  Future<void> update({
    required WidgetAppearance appearance,
    required String day,
    required String distance,
    required String label,
    required (String label, String distance, String sub) newDay,
    required bool rtl,
    required String sub,
  }) async => updates.add((label: label, distance: distance, sub: sub, day: day));

  @override
  Future<void> updatePrayerTimes({
    required WidgetAppearance appearance,
    required List<DateTime> at,
    required String countdownFormat,
    required String dhuhrLabel,
    required String heroCaption,
    required String jumuahLabel,
    required double? lat,
    required double? lng,
    required String nowCaption,
    required String offText,
    required bool on,
    required List<(String, String)> rows,
    required bool rtl,
    required DateTime? tomorrowFajr,
  }) async => prayerUpdates.add((on: on, rows: rows, tomorrowFajr: tomorrowFajr));

  @override
  Future<bool> prayerWidgetOnHome() async => onHome;

  @override
  Future<bool> pinPrayerWidget() async => onHome = true;
}

/// A phone at [place] (null: no fix), with location allowed or not.
class FakeLocation implements LocationSource {
  FakeLocation({this.place = (50.86456, 6.15472), this.permitted = true, this.last});
  (double, double)? place;
  bool permitted;
  ({double accuracyM, DateTime at, double lat, double lng})? last;

  @override
  Future<bool> allowed() async => permitted;
  @override
  Future<bool> allow() async => permitted;
  @override
  Future<(double, double)?> current() async => permitted ? place : null;
  @override
  Future<({double accuracyM, DateTime at, double lat, double lng})?> lastKnown() async => permitted ? last : null;
}

/// The place check, answering with [fix] (null: no fix). [known]: the phone's last known position
/// (another app's, say); a check's own fix becomes it.
/// The real gate, with the phone's positions from [phone].
class _TestGate extends LocationGate {
  _TestGate(this.phone);

  final StreamController<LocationFix> phone;
  LocationFix? known;
  int listens = 0;
  bool listening = false;

  @override
  Future<bool> precisionAvailable() async => true;

  @override
  Future<LocationFix?> lastKnown() async => known;

  @override
  Stream<LocationFix> positions() {
    listens++;
    listening = true;
    phone.onCancel = () => listening = false;
    return phone.stream;
  }
}

class FakeGate extends LocationGate {
  LocationFix? fix;
  LocationFix? known;
  int reads = 0;
  bool precise = true;

  @override
  Future<bool> precisionAvailable() async => precise;

  @override
  Future<LocationFix?> peek() async => precise ? known : null;

  @override
  Future<LocationFix?> read({bool Function(LocationFix fix)? settles}) async {
    reads++;
    before = precise ? known : null;
    for (var i = 0; i < 20; i++) {
      await Future<void>.value(); // a fix takes a moment, as on the phone
    }
    if (fix != null) known = fix;
    return fix;
  }
}

class FakeSteps implements Steps {
  int? todaySteps;
  bool isConnected = false;
  var live_ = StreamController<int>.broadcast();
  bool sensorFails = false;
  bool counter = true; // "Physical activity" allowed
  bool counterAsked = false;
  bool allowWhenAsked = true;

  /// Health Connect's past days, and its step records (null: none to read; [recordsFail]: reading
  /// them breaks).
  Map<String, int> history = {};
  List<(DateTime, DateTime, int)>? records;
  bool recordsFail = false;

  @override
  Future<int?> today() async => isConnected ? todaySteps : null;

  @override
  Future<int?> stepsOn(DateTime day) async => isConnected ? history[Store.dayKey(day)] ?? 0 : null;

  @override
  Future<List<(DateTime, DateTime, int)>?> stepRecords(DateTime start, DateTime end) async {
    if (recordsFail) throw StateError('Health Connect broke');
    return isConnected ? records : null;
  }

  @override
  Future<bool> connect() async => isConnected = true;

  @override
  Future<bool> counterAllowed() async => counter;

  @override
  Future<bool> allowCounter() async {
    counterAsked = true;
    return counter = allowWhenAsked;
  }

  @override
  Future<bool> connected() async => isConnected;

  /// Activity recognition: on or off, and what it saw.
  bool walkDetectionOn = false;
  List<OnFootEvent> onFoot = [];

  @override
  Future<bool> walkDetection(bool on) async {
    if (!on) onFoot = []; // like WalkDetection.kt: off forgets what it saw
    return walkDetectionOn = on;
  }

  @override
  Future<({DateTime? since, List<OnFootEvent> events})?> walkEvents() async =>
      walkDetectionOn ? (since: Clock.now().subtract(const Duration(days: 1)), events: onFoot) : null;

  @override
  Stream<int> live() {
    if (sensorFails) return Stream.error(Exception('no sensor'));
    live_ = StreamController<int>.broadcast();
    return live_.stream;
  }
}

class FakeReminder implements Reminder {
  int? at;
  bool? skippedToday;

  @override
  Future<bool> requestPermission() async => true;

  List<String> lines = [];
  String? channel;

  @override
  Future<void> plan(int? at, {required bool skipToday, required String title, required List<String> lines, required String channel}) async {
    this.lines = lines;
    this.channel = channel;
    this.at = at;
    skippedToday = skipToday;
  }
}

/// Collects layout errors (overflow) instead of stopping at the first.
class Errors {
  Errors() : _before = FlutterError.onError {
    FlutterError.onError = (d) {
      if (found.isEmpty) debugPrint(d.toString());
      found.add(d.exceptionAsString().split('\n').first);
    };
  }

  final found = <String>[];
  final void Function(FlutterErrorDetails)? _before;

  Future<void> run(Future<void> Function() body) async {
    try {
      await body();
    } finally {
      FlutterError.onError = _before;
      if (found.isNotEmpty) debugPrint('LAYOUT: ${found.toSet().join(' | ')}');
    }
    expect(found.toSet(), isEmpty);
  }
}

Future<Store> store({
  FakeSteps? steps,
  Map<String, Object> saved = const {},
  FakeReminder? reminder,
  FakeHomeScreenWidget? widgets,
  FakeLocation? location,
  List<Place> places = const [],
  FakeGate? gate,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  return Store.load(
    steps: steps ?? FakeSteps(),
    reminder: reminder,
    homeWidget: widgets ?? FakeHomeScreenWidget(),
    location: location ?? FakeLocation(),
    places: Places(null, [...places]),
    gate: gate ?? FakeGate(),
  );
}

Future<(Store, FakeSteps)> pump(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  double text = 1,
  bool welcomed = true,
  FakeSteps? steps,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final s = steps ?? FakeSteps();
  final st = await store(
    steps: s,
    saved: welcomed
        ? {
            // "At home now? Pin it" answered: these screens are about the rest (it has its own tests).
            'nur.v1': jsonEncode({'welcomed': true, 'placesHintDay': 'done'}),
          }
        : {},
  );
  await tester.pumpWidget(NurApp(store: st));
  await settle(tester);
  return (st, s);
}

Future<void> settle(WidgetTester tester, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// The verses and hadith, as the app loads them.
void loadTestContent() => loadContent(File('assets/content/content.json').readAsStringSync());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestContent);
  setUpAll(() => Store.justAddedShownFor = Duration.zero); // no count-up timers left behind
  // The steps' logic depends on where midnight is: the tests run at 15:00 on today's date (the clock
  // still moves), whatever the hour and time zone they are started in.
  setUpAll(() {
    final real = DateTime.now();
    final offset = DateTime(real.year, real.month, real.day, 15).difference(real);
    Clock.debugNow = () => DateTime.now().add(offset);
  });
  tearDownAll(() => Clock.debugNow = DateTime.now);

  group('widgets and location', () {
    test('location: allowed in the phone shows as allowed after a restart too', () async {
      final s = await store(location: FakeLocation(permitted: true));
      expect(s.locationAllowed, isNull, reason: 'not checked yet');
      await s.checkAccess(); // at start and on every return to Nūr
      expect(s.locationAllowed, isTrue);
      final off = await store(location: FakeLocation(permitted: false));
      await off.checkAccess();
      expect(off.locationAllowed, isFalse);
    });

    test('the reminder after Dhuhr comes 10 minutes after it, and needs a place', () async {
      final s = await store();
      s.remindAt = 17 * 60;
      await s.setRemindAfterDawn(true);
      expect(s.remindAtNow(DateTime(2026, 12, 9)), 17 * 60, reason: 'no place yet: the time chosen');
      await s.allowLocation();
      // Dhuhr is 12:28 there that day (11:28 UTC): on this phone's clock, whatever its zone.
      final dhuhr = DateTime.utc(2026, 12, 9, 11, 28).toLocal();
      expect(s.remindAtNow(DateTime(2026, 12, 9)), closeTo((dhuhr.hour * 60 + dhuhr.minute + 10) % (24 * 60), 1));
    });

    test('the sun and the moon as on the phone (Aachen)', () {
      const lat = 50.86456, lng = 6.15472;
      // New moon on 9 December 2026: hardly lit, below the horizon at 17:48 (Aachen's time, 16:48 UTC).
      final dec9 = DateTime.utc(2026, 12, 9, 16, 48);
      expect(litFraction(moonPhase(dec9)), lessThan(0.01));
      expect(moonView(dec9, lat, lng).altitude, closeTo(-11.8, 0.5));
      // Full on 24 December, high at midnight; first quarter lit on the right (shadow to the left).
      final dec24 = DateTime.utc(2026, 12, 23, 23); // midnight in Aachen
      expect(litFraction(moonPhase(dec24)), greaterThan(0.99));
      expect(moonView(dec24, lat, lng).altitude, closeTo(65.6, 0.5));
      expect(sin(moonView(DateTime.utc(2026, 12, 17, 17), lat, lng).tilt), lessThan(-0.9));
      // The sky: night below -18°, day from 10°; the sun's height on 15 March 2027 at noon.
      expect(daylightFloor(-20), 0);
      expect(daylightFloor(-0.833), 0.62);
      expect(daylightFloor(20), 1);
      final noon = sunElevationAt(DateTime.utc(2027, 3, 15, 11), lat, lng);
      expect(0.64 - sunHeight(noon) * 0.36, closeTo(0.425, 0.005));
    });

    test('the hours of the day: the last third of the night is night, until Fajr', () {
      const lat = 50.86456, lng = 6.15472;
      final t = prayerTimesFor(DateTime(2026, 12, 10), lat, lng)!;
      // Two hours before Fajr (on any phone's clock: 4:30 in Aachen, the afternoon on UTC+14).
      final (third, fajr) = lastThirdOfNightFor(t.fajr.subtract(const Duration(hours: 2)), lat, lng)!;
      expect(fajr, t.fajr);
      expect(hourOf(third.add(const Duration(minutes: 1)), t), 'night');
      expect(hourOf(t.fajr.subtract(const Duration(minutes: 1)), t), 'night', reason: 'just before Fajr');
      expect(hourOf(t.fajr, t), 'fajr');
      expect(hourOf(t.sunrise, t), 'duha');
      expect(hourOf(t.dhuhr, t), isNull);
      expect(hourOf(t.asr, t), 'asr');
      expect(hourOf(t.maghrib, t), 'maghrib');
      expect(hourOf(t.isha, t), 'night');
      final night = hourLightFor('night', DateTime(2026, 12, 10), {})!;
      expect(times.map((l) => l.id), contains(night.id));
    });

    test('400 steps within this part of the day find its light (live, as in 0.0.5)', () async {
      final steps = FakeSteps();
      final s = await store(steps: steps);
      await s.allowLocation();
      final t = s.todaySunTimes!;
      final hour = hourOf(Clock.now(), t);
      final found = <Light>[];
      s.onFound = found.addAll;
      s.checkAccess();
      await pumpEventQueue();
      steps.live_.add(1000); // Nūr sees this part of the day begin
      await pumpEventQueue();
      steps.live_.add(1399);
      await pumpEventQueue();
      expect(found.where((l) => times.contains(l)), isEmpty, reason: '399 steps');
      steps.live_.add(1400);
      await pumpEventQueue();
      final ofHour = found.where((l) => times.contains(l)).toList(); // the walk's own lights come too
      if (hour == null) {
        expect(ofHour, isEmpty, reason: 'between Dhuhr and Asr there is none');
      } else {
        expect(ofHour.single.id, hourLightFor(hour, Clock.now(), {})!.id);
        expect(s.found, contains(ofHour.single.id));
      }
    });

    test('the Hijri date: the civil calendar', () {
      expect(hijriDate(DateTime(2026, 12, 9)), (day: 28, month: 6, year: 1448));
      expect(hijriDate(DateTime(2026, 2, 18)), (day: 1, month: 9, year: 1447));
      expect(hijriMonthName(9, 'en'), 'Ramadan');
      expect(hijriMonthName(9, 'ar'), 'رمضان');
      expect(hijriMonthName(9, 'ru'), 'Рамадан');
      expect(hijriMonthName(10, 'de'), 'Schawwal');
      for (var m = 1; m <= 12; m++) {
        expect(hijriMonthName(m, 'ru'), matches(RegExp(r'^[а-яА-ЯёЁ -]+$')), reason: 'month $m');
      }
    });

    test('a long press on Settings replays the welcome at the next start', () async {
      final s = await store(saved: {'flutter.nur.v1': '{"welcomed":true}'});
      expect(s.welcomed, isTrue);
      s.replayOnboarding();
      final saved = (await SharedPreferences.getInstance()).getString('nur.v1')!;
      expect(jsonDecode(saved)['welcomed'], isFalse);
    });

    test('the distance widget gets today and the new day, and is only written when something changed', () async {
      final widgets = FakeHomeScreenWidget();
      final s = await store(widgets: widgets);
      s.setTodaySteps(2000); // 1500 m
      final last = widgets.updates.last;
      expect(last.label, "TODAY'S LIGHT");
      expect(last.distance, '1.5 km');
      expect(last.sub, 'of 2 km');
      expect(last.day, Store.dayKey(Clock.now()));
      final count = widgets.updates.length;
      s.setTodaySteps(2000);
      expect(widgets.updates.length, count, reason: 'nothing changed: nothing written');
      s.setTodaySteps(3000);
      expect(widgets.updates.last.label, 'FULL LIGHT TODAY');
    });

    test('prayer times: off without a place, on with one, Jumu\'ah on Fridays', () async {
      final widgets = FakeHomeScreenWidget();
      final s = await store(widgets: widgets, location: FakeLocation(permitted: false));
      await s.setShowPrayerTimes(true);
      expect(s.showPrayerTimes, isFalse, reason: 'no location allowed');
      expect(widgets.prayerUpdates.last.on, isFalse);

      final on = await store(widgets: widgets);
      await on.setShowPrayerTimes(true);
      expect(on.showPrayerTimes, isTrue);
      expect(on.lat, 50.86456);
      final p = widgets.prayerUpdates.last;
      expect(p.on, isTrue);
      expect(p.rows.map((r) => r.$1), ['Fajr', Clock.now().weekday == DateTime.friday ? "Jumu'ah" : 'Dhuhr', 'Asr', 'Maghrib', 'Isha']);
      expect(p.rows.every((r) => RegExp(r'^\d\d:\d\d$').hasMatch(r.$2)), isTrue);
      expect(p.tomorrowFajr, isNotNull);
    });

    test('the kept place follows only past 10 km (plus the fix accuracy), with a fresh, newer fix', () async {
      final loc = FakeLocation();
      final s = await store(location: loc);
      await s.allowLocation();
      final kept = (s.lat, s.lng);
      Future<void> seen(double lat, double lng, {double acc = 50, Duration ago = Duration.zero}) async {
        loc.last = (accuracyM: acc, at: Clock.now().subtract(ago), lat: lat, lng: lng);
        await s.followLocation();
      }

      await seen(50.86456 + 0.08, 6.15472); // about 8.9 km
      expect((s.lat, s.lng), kept, reason: 'under 10 km');
      await seen(50.86456 + 0.2, 6.15472, acc: 6000); // 22 km, but too vague
      expect((s.lat, s.lng), kept);
      await seen(50.86456 + 0.2, 6.15472, ago: const Duration(days: 2)); // 22 km, but two days old
      expect((s.lat, s.lng), kept);
      await seen(50.86456 + 0.2, 6.15472); // 22 km, fresh
      expect(s.lat, closeTo(51.06456, 1e-9));
    });

    test('the Qibla from Aachen: 126° and 4386 km, as on the phone', () {
      expect(qiblaBearing(50.86456, 6.15472).round(), 126);
      expect(qiblaDistanceKm(50.86456, 6.15472).round(), 4386);
      expect(qiblaBearing(21.4225 + 1, 39.8262), closeTo(180, 0.01)); // just north of Mecca: due south
    });

    test('distance on Earth', () {
      expect(haversineM(50.86456, 6.15472, 50.86456, 6.15472), 0);
      expect(haversineM(21.4225, 39.8262, 50.86456, 6.15472), closeTo(4385631, 1)); // Mecca to Aachen
    });
  });

  group('walk detection (activity recognition)', () {
    final t0 = DateTime(2026, 12, 9, 14);
    DateTime at(int m) => t0.add(Duration(minutes: m));
    final end = at(180);

    test('a 20-minute walk in three hours: 20 minutes at 110, the rest was not', () {
      final f = onFootSteps(t0, end, 3000, [(at(30), OnFoot.walkStart), (at(50), OnFoot.walkEnd)])!;
      expect(f.steps, 2200);
      expect(f.stretches, [(at(30), at(50))]);
    });

    test('never more than the steps; running at 160; walking into running is one stretch', () {
      expect(onFootSteps(t0, end, 1000, [(at(30), OnFoot.walkStart), (at(50), OnFoot.walkEnd)])!.steps, 1000);
      final f = onFootSteps(t0, end, 9000, [
        (at(10), OnFoot.walkStart),
        (at(20), OnFoot.walkEnd),
        (at(20), OnFoot.runStart),
        (at(30), OnFoot.runEnd),
      ])!;
      expect(f.steps, 10 * 110 + 10 * 160);
    });

    test('short stretches are not walks; none seen is null (the other rules decide)', () {
      expect(onFootSteps(t0, end, 900, [(at(30), OnFoot.walkStart), (at(33), OnFoot.walkEnd)]), isNull);
      expect(onFootSteps(t0, end, 900, []), isNull);
    });

    test('a walk not yet ended lasts until now; a missed end at most two hours; only inside the window', () {
      expect(onFootSteps(t0, end, 9000, [(at(170), OnFoot.walkStart)])!.steps, 1100, reason: 'still walking at the end');
      expect(onFootSteps(t0, at(600), 99999, [(at(0), OnFoot.walkStart)])!.steps, 120 * 110);
      expect(
        onFootSteps(at(60), end, 9000, [(at(30), OnFoot.walkStart), (at(70), OnFoot.walkEnd)])!.steps,
        1100,
        reason: 'its last 10 minutes',
      );
      expect(onFootSteps(t0, end, 9000, [(at(20), OnFoot.walkEnd), (at(30), OnFoot.walkStart), (at(40), OnFoot.walkEnd)])!.steps, 1100);
    });

    test('codes from WalkDetection.kt', () {
      expect(
        [for (var c = 0; c <= 5; c++) onFootFromCode(c)],
        [null, OnFoot.walkStart, OnFoot.walkEnd, OnFoot.runStart, OnFoot.runEnd, null],
      );
    });
  });

  group('home habits (steps Nūr didn\'t see, after you were home)', () {
    final d = DateTime(2026, 12, 9);
    DateTime at(int h, [int m = 0]) => DateTime(d.year, d.month, d.day, h, m);

    test('awake minutes leave out midnight to 06:00, across days too', () {
      expect(awakeMinutes(at(14), at(17)), 180);
      expect(awakeMinutes(at(2), at(7)), 60);
      expect(awakeMinutes(at(22), DateTime(2026, 12, 10, 8)), 120 + 120, reason: '22–24 and 06–08');
      expect(awakeMinutes(at(17), at(14)), 0);
    });

    test('a walking pace all along is a walk; your usual steps are not asked about; more is', () {
      final h = HomeHabits();
      expect(judgeUnseen(1500, at(14), at(14, 15), h).verdict, UnseenVerdict.walk, reason: '100 a minute for 15 min');
      expect(judgeUnseen(500, at(14), at(14, 5), h).verdict, isNot(UnseenVerdict.walk), reason: 'too short to tell a pace');
      expect(judgeUnseen(800, at(11), at(15), h).verdict, UnseenVerdict.house, reason: '480 usual in 4 h + 500');
      expect(judgeUnseen(1000, at(11), at(15), h).verdict, UnseenVerdict.ask);
      expect(judgeUnseen(700, at(0), at(6), h).verdict, UnseenVerdict.ask, reason: 'at night nothing is usual');
    });

    test('learning: a little at a time, never past 6 a minute; a treadmill sets the pace, not the usual', () {
      final h = HomeHabits();
      expect(h.rate, HomeHabits.defaultRate);
      h.add(at(12), at(15), 1400, answered: true);
      expect(h.rate, closeTo((1400 + 720) / 540, 1e-9));
      for (var i = 0; i < 20; i++) {
        h.add(at(12), at(15), 5000, now: at(15));
      }
      expect(h.rate, HomeHabits.maxRate);
      final t = HomeHabits()..add(at(7), at(7, 30), 3000, answered: true); // 100 a minute "at home"
      expect(t.rate, HomeHabits.defaultRate, reason: 'not your usual steps');
      expect(t.homePace, 100);
      expect(judgeUnseen(1500, at(14), at(14, 15), t).verdict, isNot(UnseenVerdict.walk));
      expect(judgeUnseen(1800, at(14), at(14, 15), t).verdict, UnseenVerdict.walk, reason: '120 a minute: faster than at home');
    });

    test('kept 21 days, saved and read back; damaged samples are left out', () {
      final h = HomeHabits()
        ..add(at(12), at(15), 600, now: at(15))
        ..add(DateTime(2026, 12, 30, 16), DateTime(2026, 12, 30, 18), 900, answered: true, now: DateTime(2026, 12, 31));
      expect(h.samples, hasLength(1), reason: 'the 9th is older than 21 days on the 31st');
      final back = HomeHabits.fromJson(
        jsonDecode(
          jsonEncode([
            ...h.toJson(),
            {'at': 'x'},
            {'at': 1, 'steps': 5, 'min': 10, 'total': 2},
          ]),
        ),
      );
      expect(back.samples, hasLength(1));
      expect(back.samples.single.answered, isTrue);
      expect(back.rate, h.rate);
      expect(HomeHabits.fromJson('damaged').samples, isEmpty);
    });
  });

  group('outdoor filter (as in the 0.0.5 credit log)', () {
    const home = Place(id: 'p-home', lat: 50.86456, lng: 6.15472, radiusM: 100, name: 'Home');
    LocationFix fixAt(double metresNorth, {double acc = 10}) => LocationFix(50.86456 + metresNorth / 111195, 6.15472, acc, Clock.now());

    test('HOME inside by half the accuracy, OUT by the whole accuracy circle', () {
      expect(decide(fixAt(2, acc: 7), [home]), AtPlace.home);
      expect(decide(fixAt(150, acc: 24), [home]), AtPlace.out);
      expect(decide(fixAt(90, acc: 24), [home]), AtPlace.unknown, reason: 'could be inside or out');
      expect(decide(fixAt(2, acc: 600), [home]), AtPlace.unknown, reason: 'too coarse for HOME');
      expect(decide(fixAt(2), []), AtPlace.unknown);
      // 12.12, at home with GPS alone (no Wi-Fi, no mobile data): these stayed UNKNOWN.
      expect(decide(fixAt(49, acc: 69), [home]), AtPlace.home);
      expect(decide(fixAt(36, acc: 102), [home]), AtPlace.home);
      expect(decide(fixAt(80, acc: 69), [home]), AtPlace.unknown, reason: 'near the edge with a rough fix');
      expect(decide(fixAt(1333, acc: 22), [home]), AtPlace.out);
      expect(decide(fixAt(160, acc: 69), [home]), AtPlace.unknown, reason: 'OUT needs all of the circle outside');
    });

    group('reading a fix without mobile data or Wi-Fi', () {
      late StreamController<LocationFix> phone;
      late _TestGate gate;
      setUp(() {
        phone = StreamController<LocationFix>();
        gate = _TestGate(phone);
      });
      tearDown(() => LocationGate.wait = const Duration(seconds: 90));
      bool settles(LocationFix f) => decide(f, [home]) != AtPlace.unknown;

      test('a rough first fix (GPS still searching) does not end it: the GPS fix after does', () async {
        final read = gate.read(settles: settles);
        await pumpEventQueue();
        phone.add(fixAt(1333, acc: 1800)); // cell towers
        await pumpEventQueue();
        expect(gate.listening, isTrue, reason: 'still following');
        phone.add(fixAt(1333, acc: 22)); // GPS
        expect((await read)!.accuracy, 22);
        expect(gate.listening, isFalse, reason: 'GPS off again');
        expect(gate.listens, 1, reason: 'one request all along: GPS keeps searching');
      });

      test('nothing settles it in time: the most accurate fix, then GPS off', () async {
        LocationGate.wait = const Duration(milliseconds: 50);
        final read = gate.read(settles: settles);
        await pumpEventQueue();
        phone
          ..add(fixAt(80, acc: 90))
          ..add(fixAt(80, acc: 69))
          ..add(fixAt(80, acc: 120));
        final f = await read;
        expect(f!.accuracy, 69);
        expect(decide(f, [home]), AtPlace.unknown);
        expect(gate.listening, isFalse);
      });

      test('no fix at all: none; old positions are no fix', () async {
        LocationGate.wait = const Duration(milliseconds: 50);
        final read = gate.read(settles: settles);
        await pumpEventQueue();
        phone.add(LocationFix(50.87, 6.15472, 10, Clock.now().subtract(const Duration(minutes: 28))));
        expect(await read, isNull);
        expect(gate.listening, isFalse);
      });

      test('a fresh last known position that settles it: no GPS at all', () async {
        gate.known = fixAt(1333, acc: 15);
        expect((await gate.read(settles: settles))!.accuracy, 15);
        expect(gate.listens, 0);
        expect(gate.before, gate.known);
      });

      test('location off meanwhile: ends at once with what it has', () async {
        final read = gate.read(settles: settles);
        await pumpEventQueue();
        phone
          ..add(fixAt(80, acc: 90))
          ..addError(const LocationServiceDisabledException());
        expect((await read)!.accuracy, 90);
      });

      test('to pin a place: within 50 m', () async {
        final read = gate.read();
        await pumpEventQueue();
        phone
          ..add(fixAt(0, acc: 102))
          ..add(fixAt(0, acc: 40));
        expect((await read)!.accuracy, 40);
      });
    });

    Future<(Store, FakeSteps, FakeGate)> outdoorStore() async {
      final steps = FakeSteps()..isConnected = true;
      final gate = FakeGate();
      final s = await store(
        steps: steps,
        gate: gate,
        places: [home],
        saved: {
          'nur.v1': jsonEncode({'welcomed': true, 'countOnlyOutdoor': true}),
        },
      );
      return (s, steps, gate);
    }

    test('steps at home are dropped; a walk after leaving is counted by the OUT check', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(2, acc: 7);
      await s.refreshPlaceState(); // CHECK → HOME
      expect(s.placeState, AtPlace.home);
      await CreditLog.clear();
      steps.todaySteps = 13;
      await s.refresh(); // HELD +13 after HOME; refresh's own check (still HOME) drops them
      await pumpEventQueue(times: 50);
      expect(s.pendingStepsToday, 0);
      expect(s.outdoorStepsPerDay.values.fold(0, (a, b) => a + b), 0);
      final log = (await CreditLog.read()).reversed.map((l) => l.substring(16)).toList();
      expect(log, [
        startsWith('HELD +13: not watched live, after a HOME check — the step timeline decides (steps last seen '),
        startsWith('CHECK → HOME (fix ±7 m, '),
        matches(RegExp(r'^DROPPED \+13 by HOME fix — batch \d\d:\d\d–\d\d:\d\d, starts \d+ min before the fix$')),
      ]);

      // 07:18: a walk while Nūr was closed, no step timeline. You're outside when Nūr opens.
      await CreditLog.clear();
      gate.fix = fixAt(607, acc: 24);
      s.seenAt = Clock.now().subtract(const Duration(seconds: 1009)); // steps last seen 1009s ago
      steps.todaySteps = 13 + 773;
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect((await CreditLog.read()).reversed.map((l) => l.substring(16)).toList(), [
        startsWith('HELD +773: not watched live, after a HOME check'),
        startsWith("WAIT +773: the step timeline can't tell yet — counted if the next check says OUT; at home, Health Connect has until "),
        startsWith('CHECK → OUT (fix ±24 m, '),
        matches(RegExp(r'^COUNTED \+773 by OUT fix — batch \d\d:\d\d–\d\d:\d\d, starts \d+ min before the fix$')),
      ]);
      expect(s.pendingBatches, isEmpty);
      expect(s.placeState, AtPlace.out);
      expect(s.outdoorStepsPerDay[Store.dayKey(Clock.now())], 773);
      expect(s.todayMetres, metresFor(773, 75));
      expect(s.stepsToday, 786, reason: 'the total still has every step');
    });

    test('the step timeline tells the walk from moving around the house', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(2, acc: 7);
      await s.refreshPlaceState(); // HOME
      final now = Clock.now();
      final start = DateTime(now.year, now.month, now.day);
      steps.records = [
        for (var m = 0; m < 6; m++) (start.add(Duration(minutes: m)), start.add(Duration(minutes: m + 1)), 100), // 6 min walking
        (start.add(const Duration(minutes: 20)), start.add(const Duration(minutes: 21)), 8), // a few steps
      ];
      steps.todaySteps = 608;
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(s.outdoorStepsPerDay[Store.dayKey(now)], 600, reason: 'TIMELINE +608: walking 600, around the house 8');
      expect(s.pendingStepsToday, 0, reason: 'the 8 around the house dropped by the HOME check');
      expect(await CreditLog.read(), contains(endsWith('TIMELINE +608: walking 600, around the house 8')));
    });

    test('16:04–16:34: a walk home while Nūr was closed, then the steps around the house', () async {
      final (s, steps, gate) = await outdoorStore();
      String tail(String l) => l.substring(16);
      Future<List<String>> log() async => (await CreditLog.read()).reversed.map(tail).toList();
      final today = Store.dayKey(Clock.now());

      // 15:36: out, 4.8 km from home.
      gate.fix = fixAt(4756, acc: 52);
      await s.refreshPlaceState();
      expect(s.placeState, AtPlace.out);

      // 16:04:56: Nūr opens; the steps began right after that OUT check (1667 s ago both): counted.
      await CreditLog.clear();
      final checked = Clock.now().subtract(const Duration(seconds: 1667));
      s.lastPlaceCheckAt = checked;
      s.seenAt = checked;
      gate.fix = fixAt(404, acc: 14);
      steps.todaySteps = 51;
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(await log(), [
        'COUNTED +51 at once: not watched live, walk began right after an OUT check (steps last seen 1667s ago, last place check 1667s ago)',
        startsWith('CHECK → OUT (fix ±14 m, '),
      ]);

      // 16:16:53: the walk home, seen 714 s ago, the OUT check 709 s ago: counted at once.
      await CreditLog.clear();
      s.seenAt = Clock.now().subtract(const Duration(seconds: 714));
      s.lastPlaceCheckAt = Clock.now().subtract(const Duration(seconds: 709));
      gate.fix = fixAt(3, acc: 19); // home now
      steps.todaySteps = 51 + 1166;
      await s.refresh();
      await pumpEventQueue(times: 50);
      final walkHome = await log();
      expect(
        walkHome.first,
        'COUNTED +1166 at once: not watched live, walk began right after an OUT check (steps last seen 714s ago, last place check 709s ago)',
      );
      expect(walkHome, contains(startsWith('CHECK → HOME (fix ±19 m, ')));
      expect(s.outdoorStepsPerDay[today], 51 + 1166, reason: 'the walk counts though the check now says HOME');

      // 16:16:55: steps at the door, the last check long ago: held, then dropped by the HOME check.
      await CreditLog.clear();
      s.lastPlaceCheckAt = Clock.now().subtract(const Duration(seconds: 711));
      s.seenAt = Clock.now();
      s.lastVerdict = AtPlace.out; // the 16:05 OUT check was the last word before the walk home
      s.placeState = AtPlace.out;
      steps.todaySteps = 51 + 1166 + 106;
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(await log(), [
        'HELD +106 live: last place check 711s ago — waits for a check',
        startsWith('CHECK → HOME (fix ±19 m, '),
        matches(RegExp(r'^DROPPED \+106 by HOME fix — batch \d\d:\d\d–\d\d:\d\d, starts 0 min before the fix$')),
      ]);
      expect(s.outdoorStepsPerDay[today], 51 + 1166, reason: 'nothing around the house counted');

      // 16:33:45: a few steps at home, just taken: they wait for the check on its way, which drops them.
      await CreditLog.clear();
      s.lastPlaceCheckAt = Clock.now().subtract(const Duration(seconds: 650));
      s.seenAt = Clock.now().subtract(const Duration(seconds: 14));
      steps.todaySteps = 51 + 1166 + 106 + 9;
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(await log(), [
        'HELD +9 live: last place check 650s ago — waits for a check',
        startsWith('CHECK → HOME (fix ±19 m, '),
        matches(RegExp(r'^DROPPED \+9 by HOME fix — batch \d\d:\d\d–\d\d:\d\d, starts 0 min before the fix$')),
      ]);
      expect(s.outdoorStepsPerDay[today], 51 + 1166);
      expect(s.pendingBatches, isEmpty);
      expect(s.stepsToday, 51 + 1166 + 106 + 9, reason: 'the total keeps every step');
    });

    test('Refresh: each place check shows its new fix', () async {
      final (s, _, gate) = await outdoorStore();
      gate.fix = fixAt(2, acc: 7);
      await s.refreshPlaceState();
      var redraws = 0;
      s.addListener(() => redraws++);
      gate.fix = fixAt(5, acc: 19);
      await s.refreshPlaceState();
      expect(s.lastPlaceCheckFix!.accuracy, 19);
      expect(redraws, greaterThan(0), reason: 'Diagnostics redraws with the new check');
    });

    group('"At home now? Pin it": asked once', () {
      final now = Clock.now();
      String daysAgo(int d) => Store.dayKey(DateTime(now.year, now.month, now.day - d));
      Future<Store> installed(int daysAgo_, {Map<String, Object?> more = const {}}) => store(
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'steps': {'installDay': daysAgo(daysAgo_)},
            ...more,
          }),
        },
      );

      test('not while Nūr is new; from the third day, until answered', () async {
        var s = await store(); // installed today
        s.setTodaySteps(1000);
        expect(s.showPlacesHint, isFalse, reason: 'the first day');
        s = await installed(1);
        s.setTodaySteps(1000);
        expect(s.showPlacesHint, isFalse, reason: 'the second day');
        s = await installed(2);
        s.setTodaySteps(1000);
        expect(s.showPlacesHint, isTrue, reason: 'the third day');
        s = await installed(4, more: {'placesHintDay': daysAgo(2)});
        s.setTodaySteps(1200);
        expect(s.showPlacesHint, isTrue, reason: 'not answered yet: still asked');
      });

      test('"No thanks": never again', () async {
        final s = await installed(2);
        s.setTodaySteps(1000);
        s.placesHintDone();
        expect(s.showPlacesHint, isFalse);
        s.setTodaySteps(3500);
        expect(s.showPlacesHint, isFalse);
        final again = await store(
          saved: {
            'nur.v1': jsonEncode({'welcomed': true, 'placesHintDay': 'done'}),
          },
        );
        again.setTodaySteps(4000);
        expect(again.showPlacesHint, isFalse, reason: 'also after a restart');
      });

      test('a place pinned (here or in Settings): never asked, also after unpinning it', () async {
        final s = await installed(2);
        s.setTodaySteps(1000);
        expect(s.showPlacesHint, isTrue);
        await s.addPlace(const Place(id: 'p', lat: 0, lng: 0, radiusM: 250, name: 'Home'));
        expect(s.showPlacesHint, isFalse);
        await s.removePlace('p');
        s.setTodaySteps(2000);
        expect(s.showPlacesHint, isFalse);
        final pinned = await store(
          places: [const Place(id: 'p', lat: 0, lng: 0, radiusM: 250, name: 'Home')],
          saved: {
            'nur.v1': jsonEncode({
              'welcomed': true,
              'steps': {'installDay': daysAgo(5)},
            }),
          },
        );
        pinned.setTodaySteps(1000);
        expect(pinned.showPlacesHint, isFalse, reason: 'pinned before the third day');
      });

      test('not with only outdoor walks already on', () async {
        final s = await installed(3, more: {'countOnlyOutdoor': true});
        s.setTodaySteps(1000);
        expect(s.showPlacesHint, isFalse);
      });
    });

    test('10.12 06:31: Health Connect and the step counter report the same walk: counted once', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(419, acc: 22);
      await s.refreshPlaceState(); // OUT
      s.checkAccess();
      await pumpEventQueue();
      steps.live_.add(50000); // the counter, read before the walk
      await pumpEventQueue();
      final before = s.stepsToday;
      s.stopLive(); // Nūr closed, the walk
      steps
        ..isConnected = true
        ..todaySteps = before + 937; // Health Connect has the walk
      await s.refresh();
      await pumpEventQueue(times: 50);
      s.startLive();
      steps.live_.add(50000 + 951); // and the counter reports it too, a moment later
      await pumpEventQueue(times: 50);
      expect(s.stepsToday, before + 951, reason: 'the larger of the two, not 937 + 951');
    });

    test('10.12 16:56: Health Connect answers first with part of the walk; the rest still counts', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(12678, acc: 12);
      await s.refreshPlaceState(); // OUT, far from home
      s.checkAccess();
      await pumpEventQueue();
      steps.live_.add(80000); // the counter, last read out there
      await pumpEventQueue();
      final before = s.outdoorStepsPerDay[Store.dayKey(Clock.now())] ?? 0;
      s.stopLive();
      // 52 minutes later, home: as on the phone, the counter and the check were last seen back then.
      final then = Clock.now().subtract(const Duration(minutes: 52));
      s
        ..lastPlaceCheckAt = then
        ..seenAt = then;
      s.debugRawAt = then;
      gate.fix = fixAt(4, acc: 18); // the check will say HOME
      steps
        ..isConnected = true
        ..todaySteps =
            s.stepsToday +
            73 // Health Connect is behind: 73 of the walk
        // Its step records: the walk home, about 100 steps a minute for ten minutes, at the end.
        ..records = [for (var m = 41; m < 52; m++) (then.add(Duration(minutes: m)), then.add(Duration(minutes: m + 1)), 95)];
      await CreditLog.clear();
      await s.refresh();
      await pumpEventQueue(times: 50);
      s.startLive();
      steps.live_.add(80000 + 1037); // the counter has all of it
      await pumpEventQueue(times: 50);
      expect(s.outdoorStepsPerDay[Store.dayKey(Clock.now())], before + 1037, reason: 'the walk home counts, none dropped');
      final log = (await CreditLog.read()).reversed.map((l) => l.substring(16)).toList();
      expect(
        log,
        contains(startsWith('HELD +964: not watched live, after a HOME check — the step timeline decides (steps last seen 3120s ago)')),
        reason: 'dated from when the counter was last read, not "0s ago"',
      );
      expect(log, contains(startsWith('TIMELINE +964: walking 964,')));
      expect(log, isNot(contains(startsWith('DROPPED +964'))));
    });

    test('the walk screen counts every step at once', () async {
      final (s, steps, _) = await outdoorStore();
      s.checkAccess();
      await pumpEventQueue();
      s.setWalkMode(true);
      steps.live_.add(10000);
      steps.live_.add(10050);
      await pumpEventQueue();
      expect(s.outdoorStepsPerDay[Store.dayKey(Clock.now())], 50);
    });

    test('the credit log writes the lines as the phone showed them', () async {
      CreditLog.add('CHECK → OUT (fix ±10 m, 0s old, 11984 m from "Home" (r 100))');
      CreditLog.live('COUNTED', 2000, 'walk screen open');
      CreditLog.live('COUNTED', 317, 'walk screen open');
      final lines = await CreditLog.read();
      expect(lines[0], matches(RegExp(r'^\d\d\.\d\d \d\d:\d\d:\d\d  COUNTED \+2317 live: walk screen open$')));
      expect(lines[1], endsWith('  CHECK → OUT (fix ±10 m, 0s old, 11984 m from "Home" (r 100))'));
      await CreditLog.clear();
      expect(await CreditLog.read(), isEmpty);
    });

    test('13:50: steps seen right after an OUT check count at once; the next ones wait for a check', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(11929, acc: 10);
      await s.refreshPlaceState(); // CHECK → OUT
      await CreditLog.clear();
      final checked = Clock.now().subtract(const Duration(seconds: 8275));
      s.lastPlaceCheckAt = checked; // as on the phone: the last check 8275 s ago…
      s.seenAt = checked.add(const Duration(seconds: 6)); // …steps last seen 6 s after it
      steps.todaySteps = 1562;
      await s.refresh(); // COUNTED +1562 at once (its own check comes right after)
      await pumpEventQueue(times: 50);
      final lines = (await CreditLog.read()).reversed.map((l) => l.substring(16)).toList();
      expect(lines.first, startsWith('COUNTED +1562 at once: not watched live, walk began right after an OUT check (steps last seen '));
      expect(lines[1], startsWith('CHECK → OUT (fix ±10 m, '));
      expect(s.outdoorStepsPerDay[Store.dayKey(Clock.now())], 1562);
    });

    test('10.12 19:26: Health Connect behind on a walk after a HOME check: a walking pace all along counts it at once', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(2, acc: 18);
      await s.refreshPlaceState(); // 19:08 HOME
      final left = Clock.now().subtract(const Duration(minutes: 18));
      s
        ..lastPlaceCheckAt = left
        ..seenAt = left;
      // Home again before Nūr opens; Health Connect has only the steps before leaving.
      steps
        ..todaySteps = 2501
        ..records = [(left, left.add(const Duration(minutes: 1)), 12)];
      await CreditLog.clear();
      await s.refresh();
      await pumpEventQueue(times: 50);
      final log = (await CreditLog.read()).reversed.map((l) => l.substring(16)).toList();
      expect(log, isNot(contains(startsWith('TIMELINE'))), reason: 'not "walking 0" from records without the walk');
      expect(log, contains(startsWith('COUNTED +2501: not watched live, after a HOME check — a walking pace all along (139 a minute')));
      expect(s.askSteps, 0, reason: '2501 steps in 18 minutes: no question');
      expect(s.outdoorStepsPerDay[Store.dayKey(Clock.now())], 2501);

      // Health Connect catches up: nothing counted twice.
      steps.records = [for (var m = 0; m < 18; m++) (left.add(Duration(minutes: m)), left.add(Duration(minutes: m + 1)), 139)];
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(s.outdoorStepsPerDay[Store.dayKey(Clock.now())], 2501);
      expect(s.pendingBatches, isEmpty);
    });

    test('Health Connect behind on a slower walk: no question while it may catch up; settled when it does', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(2, acc: 18);
      await s.refreshPlaceState(); // HOME
      final left = Clock.now().subtract(const Duration(minutes: 50));
      s
        ..lastPlaceCheckAt = left
        ..seenAt = left;
      steps
        ..todaySteps =
            1200 // 24 a minute over 50 minutes: no walking pace all along
        ..records = [(left, left.add(const Duration(minutes: 1)), 12)];
      await CreditLog.clear();
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(s.askSteps, 0, reason: 'Health Connect has 20 minutes to place them first');
      expect(s.pendingBatches.single.ask, isTrue);
      expect(await CreditLog.read(), contains(contains('WAIT +1200: home again — Health Connect has until ')));

      // It catches up: a 10-minute walk and the steps around the house.
      steps.records = [
        for (var m = 5; m < 15; m++) (left.add(Duration(minutes: m)), left.add(Duration(minutes: m + 1)), 100),
        for (var m = 20; m < 50; m += 3) (left.add(Duration(minutes: m)), left.add(Duration(minutes: m + 1)), 20),
      ];
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(s.askSteps, 0);
      expect(s.pendingBatches, isEmpty);
      expect(s.outdoorStepsPerDay[Store.dayKey(Clock.now())], 1000, reason: 'the walk, not the steps around the house');
      expect(
        await CreditLog.read(),
        contains(endsWith('TIMELINE +1200: walking 1000, around the house 200 (Health Connect has them now)')),
      );
    });

    test('Health Connect never places them: asked once its grace is over', () async {
      final grace = Store.healthConnectGrace;
      Store.healthConnectGrace = Duration.zero;
      addTearDown(() => Store.healthConnectGrace = grace);
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(2, acc: 18);
      await s.refreshPlaceState(); // HOME
      final left = Clock.now().subtract(const Duration(minutes: 50));
      s
        ..lastPlaceCheckAt = left
        ..seenAt = left;
      steps
        ..todaySteps = 1200
        ..records = const []; // no app writes step records to Health Connect
      await s.refresh();
      await pumpEventQueue(times: 50);
      await s.refresh();
      await pumpEventQueue(times: 50);
      expect(s.askSteps, 1200);
    });

    test('no fix for 10 minutes: held steps go to the step timeline; failed checks are one line', () async {
      final (s, steps, gate) = await outdoorStore();
      gate.fix = fixAt(968, acc: 12);
      await s.refreshPlaceState(); // OUT
      final now = Clock.now();
      s
        ..lastPlaceCheckAt = now.subtract(const Duration(minutes: 60))
        ..seenAt = now.subtract(const Duration(minutes: 11));
      gate.fix = null; // home, indoors, GPS only
      steps.todaySteps = 223;
      await CreditLog.clear();
      await s.refresh(); // held: 11 minutes unseen, long after the last check
      await pumpEventQueue(times: 50); // its check finds no fix; two more tries
      await s.refreshPlaceState();
      await s.refreshPlaceState();
      await pumpEventQueue(times: 50);
      expect(s.pendingStepsToday, 223, reason: 'not 10 minutes old yet');
      expect(s.noFixSince, isNotNull);

      // Ten minutes on, still no fix. Health Connect: the walk home, then a few steps at home.
      final start = now.subtract(const Duration(minutes: 21));
      s.pendingBatches = [PendingBatch(day: Store.dayKey(now), start: start, end: start.add(const Duration(minutes: 11)), steps: 223)];
      steps.records = [
        for (var m = 0; m < 4; m++) (start.add(Duration(minutes: m)), start.add(Duration(minutes: m + 1)), 52),
        (start.add(const Duration(minutes: 9)), start.add(const Duration(minutes: 10)), 15),
      ];
      await s.refreshPlaceState();
      await pumpEventQueue(times: 50);
      expect((await CreditLog.read()).reversed.map((l) => l.substring(16)).toList(), [
        startsWith('HELD +223: not watched live (steps last seen 660s ago, '),
        'CHECK → no usable fix (×4)',
        'TIMELINE +223: walking 208, around the house 15 (no fix for 10 min)',
      ]);
      expect(s.pendingBatches, isEmpty);
      expect(s.outdoorStepsPerDay[Store.dayKey(now)], 208);
    });

    test('a check that repeats the verdict and settles nothing stays out of the log', () async {
      final (s, _, gate) = await outdoorStore();
      await CreditLog.clear();
      gate.fix = fixAt(2, acc: 7);
      await s.refreshPlaceState();
      await s.refreshPlaceState();
      await s.refreshPlaceState();
      expect((await CreditLog.read()).where((l) => l.contains('CHECK →')), hasLength(1));
      gate.fix = fixAt(400, acc: 7);
      await s.refreshPlaceState();
      expect((await CreditLog.read()).first, contains('CHECK → OUT'));
    });

    test('after 48 hours, steps left after a HOME check are dropped; others count', () async {
      final old = Clock.now().subtract(const Duration(hours: 50));
      final day = Store.dayKey(old);
      PendingBatch batch(int steps, {bool afterHome = false}) =>
          PendingBatch(day: day, start: old, end: old, steps: steps, afterHome: afterHome);
      final s = await store(
        places: [home],
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'countOnlyOutdoor': true,
            'pendingBatches': [batch(40, afterHome: true).toJson(), batch(300).toJson()],
          }),
        },
      );
      expect(s.pendingBatches, isEmpty);
      expect(s.outdoorStepsPerDay[day], 300);
    });

    test('a step timeline whose records don\'t begin on the window\'s minute: each step placed once', () {
      final t0 = DateTime(2026, 12, 9, 7);
      // 10 minutes walking (1000 steps), then 600 steps around the house in short bursts.
      final records = [
        for (var m = 0; m < 10; m++) (t0.add(Duration(minutes: m)), t0.add(Duration(minutes: m + 1)), 100),
        for (var m = 15; m < 55; m += 2) (t0.add(Duration(minutes: m)), t0.add(Duration(minutes: m + 1)), 30),
      ];
      final end = t0.add(const Duration(minutes: 60));
      for (final off in [0, 1, 30, 59]) {
        // (A second of the walk can fall in a quiet minute: a step or two either way, never the 600.)
        expect(walkedSteps(t0.subtract(Duration(seconds: off)), end, 1600, records), closeTo(1000, 5), reason: 'window ${off}s before');
      }
    });

    test('a step timeline: 4 minutes at 45 a minute is a walk, a few steps are not', () {
      final t0 = DateTime(2026, 12, 9, 7);
      (DateTime, DateTime, int) min(int m, int steps) => (t0.add(Duration(minutes: m)), t0.add(Duration(minutes: m + 1)), steps);
      final t9 = t0.add(const Duration(minutes: 9));
      expect(walkedSteps(t0, t9, 180, [for (var m = 0; m < 4; m++) min(m, 45)]), 180);
      expect(walkedSteps(t0, t9, 25, [min(0, 12), min(5, 13)]), 0);
      expect(walkedSteps(t0, t9, 900, [(t0, t9, 900)]), 900, reason: 'nine minutes at 100 a minute: a walk, even in one record');
      final t3h = t0.add(const Duration(hours: 3));
      expect(walkedSteps(t0, t3h, 900, [(t0, t3h, 900)]), isNull, reason: 'one record for three hours: too coarse to place');
      expect(walkedSteps(t0, t9, 2501, [min(0, 12), min(5, 13)]), isNull, reason: "Health Connect doesn't have the walk yet");
    });
  });

  group('scenarios: how steps count on the move', () {
    final t0 = DateTime(2026, 12, 11, 12);
    (DateTime, DateTime, int) min(int m, int steps) => (t0.add(Duration(minutes: m)), t0.add(Duration(minutes: m + 1)), steps);
    List<(DateTime, DateTime, int)> minutes(List<int> perMinute, [int from = 0]) => [
      for (final (i, n) in perMinute.indexed)
        if (n > 0) min(from + i, n),
    ];
    int total(List<(DateTime, DateTime, int)> r) => r.fold(0, (s, x) => s + x.$3);
    DateTime at(int m) => t0.add(Duration(minutes: m));

    test('walking (110 a minute) and running (170 a minute): every step', () {
      final walk = minutes(List.filled(20, 110));
      expect(walkedSteps(t0, at(30), total(walk), walk), 2200);
      final run = minutes(List.filled(25, 170));
      expect(walkedSteps(t0, at(30), total(run), run), 4250);
    });

    test('a very slow walk: 30 a minute, steadily, is a walk; a few steps a minute are not', () {
      final slow = minutes(List.filled(12, 30));
      expect(walkedSteps(t0, at(15), 360, slow), 360);
      final pottering = minutes([12, 0, 18, 5, 0, 22, 9, 0, 14, 3]);
      expect(walkedSteps(t0, at(15), total(pottering), pottering), 0);
      final chores = minutes(List.filled(12, 25)); // busy at home, but not walking
      expect(walkedSteps(t0, at(15), 300, chores), 0);
    });

    test('in a car or a bus: the jolts of the road are short bursts, not a walk', () {
      final drive = minutes([0, 14, 0, 0, 31, 6, 0, 0, 0, 12, 0, 40, 0, 0, 9, 0, 0, 22, 0, 0, 0, 11, 0, 0, 7, 0, 0, 0, 18, 0]);
      expect(walkedSteps(t0, at(30), total(drive), drive), 0);
    });

    test('by train: the walk to the platform counts, the ride does not', () {
      final trip = [
        ...minutes(List.filled(8, 105)), // to the station
        ...minutes([8, 0, 15, 0, 0, 12, 19, 0, 0, 6, 0, 14, 0, 0, 0, 10, 0, 0, 13, 0, 0, 9], 8), // the ride
        ...minutes(List.filled(6, 100), 30), // from the station
      ];
      expect(walkedSteps(t0, at(40), total(trip), trip), 8 * 105 + 6 * 100);
    });

    test('a flight: the walk through the airport counts, a few steps in the aisle do not', () {
      final flight = [
        ...minutes(List.filled(12, 95)),
        ...minutes([
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          24,
          18,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
        ], 12),
        ...minutes(List.filled(10, 100), 130),
      ];
      expect(walkedSteps(t0, at(145), total(flight), flight), 12 * 95 + 10 * 100);
    });

    test('Samsung Health and Garmin write 10 to 15 minutes at a time: a walk still shows', () {
      final records = [
        (at(0), at(15), 1500), // walking
        (at(15), at(30), 1400),
        (at(30), at(45), 90), // home
      ];
      expect(walkedSteps(t0, at(45), 2990, records), 2900);
    });

    test('a phone and a watch see the same steps: merged, never added up', () {
      final phone = minutes(List.filled(10, 23)); // moving around the house
      final watch = minutes(List.filled(10, 25));
      final merged = mergeSources(t0, at(10), {'com.phone': phone, 'com.watch': watch})!;
      expect(total(merged), 250, reason: 'the most either saw, minute by minute');
      expect(walkedSteps(t0, at(10), 250, merged), 0, reason: 'added up (48 a minute) it would look like a walk');

      final walkPhone = minutes(List.filled(6, 100));
      final walkWatch = [(at(0), at(6), 610)]; // the watch writes the walk as one record
      final walk = mergeSources(t0, at(10), {'phone': walkPhone, 'watch': walkWatch})!;
      expect(walkedSteps(t0, at(10), 610, walk), inInclusiveRange(600, 610));
      expect(mergeSources(t0, at(10), {'one': walkPhone}), walkPhone, reason: 'one app: its records as they are');
    });

    test('on a bicycle: speed is not known here, so pedalling the phone counts as steps (as the phone counts them)', () {
      // Documented limit: a phone in a pocket may count pedal strokes; Nūr takes what the phone counts.
      final ride = minutes(List.filled(20, 70));
      expect(walkedSteps(t0, at(20), 1400, ride), 1400);
    });
  });

  group('faulty step sensors', () {
    Future<(Store, FakeSteps)> live() async {
      final steps = FakeSteps();
      final s = await store(steps: steps);
      s.startLive();
      steps.live_.add(50000);
      await pumpEventQueue();
      steps.live_.add(50100);
      await pumpEventQueue();
      expect(s.stepsToday, 100);
      return (s, steps);
    }

    test('a reading that jumps back is a glitch, not a restart: no phantom steps', () async {
      final (s, steps) = await live();
      steps.live_.add(49990); // the sensor misreads once
      await pumpEventQueue();
      expect(s.stepsToday, 100, reason: 'not 100 + 49990');
      steps.live_.add(50120);
      await pumpEventQueue();
      expect(s.stepsToday, 120, reason: 'picks up from the last good reading');
    });

    test('a reading that jumps far ahead is ignored; a sensor that stays there counts on from it', () async {
      final (s, steps) = await live();
      steps.live_.add(9000000);
      await pumpEventQueue();
      expect(s.stepsToday, 100);
      steps.live_.add(9000040);
      await pumpEventQueue();
      expect(s.stepsToday, 140);
      expect(await CreditLog.read(), contains(contains('IGNORED counter jump: 50100 → 9000000')));
    });

    test('broken and repeated readings add nothing', () async {
      final (s, steps) = await live();
      steps.live_
        ..add(-1)
        ..add(50100)
        ..add(50100);
      await pumpEventQueue();
      expect(s.stepsToday, 100);
      expect(s.liveCount, 100);
    });

    test('the walk screen counts from the cleaned count', () async {
      final (s, steps) = await live();
      final start = s.liveCount;
      steps.live_.add(1); // glitch to a tiny number right after a reading: counted as a restart (1 step at most)
      await pumpEventQueue();
      steps.live_.add(9999999);
      await pumpEventQueue();
      expect(s.liveCount - start, lessThanOrEqualTo(1));
    });

    test('the first reading of a new day: with Health Connect, last evening is not today', () async {
      final now = Clock.now();
      final yesterday = Store.dayKey(DateTime(now.year, now.month, now.day - 1));
      final steps = FakeSteps()
        ..isConnected = true
        ..todaySteps = 1200;
      final s = await store(
        steps: steps,
        saved: {
          'nur.v1': jsonEncode({
            'welcomed': true,
            'steps': {
              'day': yesterday,
              'n': 6000,
              'rawDay': yesterday,
              'raw': 70000,
              'rawSteps': 6000,
              'rawAt': now.subtract(const Duration(hours: 14)).millisecondsSinceEpoch,
            },
          }),
        },
      );
      await s.refresh();
      s.startLive();
      steps.live_.add(76000); // 6000 since last evening: 4800 of them yesterday
      await pumpEventQueue();
      expect(s.stepsToday, 1200, reason: "Health Connect's count, not the 6000 since last evening");
      steps.live_.add(76050);
      await pumpEventQueue();
      expect(s.stepsToday, 1250);
    });
  });

  group('the light', () {
    test('every light has a text and a reference; ids are unique', () {
      final ids = <String>{};
      for (final l in [...allLights, dawn, ...dawnPool, ...why]) {
        for (final lang in ['en', 'ar', 'de', 'ru']) {
          expect(l.textIn(lang).length, greaterThan(20), reason: '${l.id} $lang');
          expect(l.sourceIn(lang), isNotEmpty);
        }
        expect(l.source, matches(RegExp(r'^(.+ \d+:\d+(–\d+)?|Sahih (Muslim|al-Bukhari) \d+)$')), reason: l.source);
        expect(ids.add(l.id), isTrue, reason: 'duplicate ${l.id}');
        if (l.isQuran) expect(l.source, contains('${l.surah}:${l.ayah}'));
        expect(l.sourceUrl.host, l.isQuran ? 'quran.com' : 'sunnah.com', reason: l.source);
      }
      for (var i = 1; i < dayMarks.length; i++) {
        expect(dayMarks[i], greaterThan(dayMarks[i - 1]));
      }
      expect(signs.map((s) => s.target).toSet(), SignTarget.values.toSet());
    });

    test('each light links to its exact source and translation', () {
      Light byId(String id) => [...allLights, ...why].firstWhere((l) => l.id == id);
      expect(byId('q67_15').sourceUrl.toString(), 'https://quran.com/67/15');
      expect(byId('q94_5').sourceUrl.toString(), 'https://quran.com/94/5-6');
      expect(byId('m898').sourceUrl.toString(), 'https://sunnah.com/muslim:898');
      expect(byId('b6464').sourceUrl.toString(), 'https://sunnah.com/bukhari:6464');
      expect(byId('q2_148').translationSourceUrl('de').toString(), 'https://quranenc.com/en/browse/german_bubenheim/2/148');
      expect(byId('q2_148').translationSourceUrl('en'), isNull);
      expect(byId('b1').translationSourceUrl('de')?.host, 'hadeethenc.com');
      expect(byId('q2_148').textIn('ar'), isNot(contains('\u{FD3F}')));
    });

    test('found along the way, and what comes next, for the daily goal', () {
      final day = DateTime(2026, 10, 21);
      final path = pathFor(day, 2000, {});
      expect(path.map((e) => e.$1), dayMarks);
      expect(pathFor(day, 4000, {}).map((e) => e.$1), [600, 2000, 4000, 6000, 8000]);
      expect(pathFor(day, 1500, {}).map((e) => e.$1), [230, 750, 1500, 2250, 3000]);
      expect(foundToday(0, day, 2000, {}), isEmpty);
      expect(foundToday(1000, day, 2000, {}), [path[0].$2, path[1].$2]);
      expect(nextToday(950, day, 2000, {}), (50, path[1].$2));
      expect(nextToday(20000, day, 2000, {}), isNull);
      expect(foundAt(path[3].$2, day, 2000, {}), 3000);
      expect(foundLong(30).length, 2);
    });

    test('a path every day: five themed lights, never one twice in a day, new ones first', () {
      final start = DateTime(2026, 1, 1);
      final themeOf = {
        for (final x in (jsonDecode(File('assets/content/content.json').readAsStringSync())['pool'] as List))
          x['id'] as String: x['theme'] as String,
      };
      for (var d = 0; d < 400; d++) {
        final day = DateTime(start.year, start.month, start.day + d);
        final path = pathFor(day, 2000, {});
        expect(path.map((e) => e.$2.id).toSet().length, dayMarks.length, reason: 'day $d: a light twice on one path');
        expect([for (final (_, l) in path) themeOf[l.id]], markThemesOn(d), reason: 'day $d');
      }
      // The same day always has the same path (it doesn't change when Nūr is reopened).
      final ids = pathFor(DateTime(2026, 10, 21, 8), 2000, {}).map((e) => e.$2.id).toList();
      expect(pathFor(DateTime(2026, 10, 21, 22), 2000, {}).map((e) => e.$2.id), ids);
      // A light seen before gives way to one not seen yet, within its theme.
      final seen = pathFor(DateTime(2026, 10, 21), 2000, {ids[1]});
      expect(seen[1].$2.id, isNot(ids[1]));
      expect(hardDayFor(DateTime(2026, 3, 2)), isNot(hardDayFor(DateTime(2026, 3, 3))));
      expect(rainFor(DateTime(2026, 3, 2)), isNot(rainFor(DateTime(2026, 3, 3))));
    });

    test('prayer times, the hour, and the light before the first step', () {
      final day = DateTime(2026, 12, 9);
      final t = prayerTimesFor(day, 50.86456, 6.15472)!;
      final order = [t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha];
      for (var i = 1; i < order.length; i++) {
        expect(order[i].isAfter(order[i - 1]), isTrue, reason: '$order');
      }
      expect(prayerTimesFor(day, double.nan, 0), isNull);
      expect(prayerTimesFor(DateTime(2026, 6, 21), 78, 15), isNotNull); // far north: the nearest usable latitude
      expect(hourOf(t.fajr.add(const Duration(minutes: 1)), t), 'fajr');
      expect(hourOf(t.dhuhr.add(const Duration(minutes: 1)), t), isNull);
      expect(hourOf(t.isha.add(const Duration(minutes: 1)), t), 'night');
      expect(beforeFirstStep(t.sunrise, t), dawnFor(t.sunrise));
      expect(beforeFirstStep(t.asr, t), why.first);
      expect(hhmm(DateTime(2026, 1, 1, 6, 5)), '06:05');
      final noon = sunElevationAt(t.dhuhr, 50.86456, 6.15472);
      expect(noon, closeTo(90 - 50.86 - 22.9, 1.5)); // the sun's height at noon in December
    });

    test('distances read plainly', () {
      expect(distanceText(0), '0 m');
      expect(distanceText(648), '650 m');
      expect(distanceText(1000), '1 km');
      expect(distanceText(1450), '1.5 km');
      expect(distanceText(12400), '12.4 km');
      expect(distanceText(123400), '123 km');
      expect(preciseDistance(37), '37 m');
      expect(preciseDistance(1237), '1.24 km');
      expect(preciseDistance(12340), '12.3 km');
      expect(metresFor(1000, 75), 750);
      expect(strideFor(180), 75);
    });

    test('the sky: dark at dawn, bright at the goal; text stays readable on it', () {
      final (top0, _, _) = skyColors(0);
      final (top1, _, _) = skyColors(1);
      expect(top0.computeLuminance(), lessThan(0.02));
      expect(top1.computeLuminance(), greaterThan(0.3));
      for (var p = 0.0; p <= 1.0; p += 0.02) {
        final (top, mid, _) = skyColors(p);
        expect(contrast(inkOn(p), Color.lerp(top, mid, 0.5)!), greaterThan(3.0), reason: 'progress $p');
      }
    });
  });

  group('Arabic', () {
    test('every verse and hadith has its Arabic and an Arabic reference', () {
      final latin = RegExp('[A-Za-z]');
      for (final l in [...allLights, dawn, ...why]) {
        expect(l.arabic, isNotEmpty, reason: l.id);
        expect(latin.hasMatch(l.arabic), isFalse, reason: '${l.id}: Latin letters in the Arabic');
        expect(l.sourceArabic, matches(RegExp(r'^[\u0600-\u06FF ]+ [٠-٩]+(–[٠-٩]+)?$')), reason: l.id);
        expect(l.textIn('ar'), withoutVerseMarkers(l.arabic));
        expect(l.textIn('en'), l.en);
      }
    });
  });

  group('every language', () {
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    final keys = en.keys.where((k) => !k.startsWith('@')).toList();
    Set<String?> blanks(String s) => RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m[1]).toSet();
    // The same in German: names, units and words German shares with English.
    // A name, the same in every language.
    const sameEverywhere = <String>{};
    const sameInGerman = {
      'appTitle',
      'unitM',
      'unitKm',
      'cm',
      'prayerDhuhr',
      'prayerAsr',
      'prayerMaghrib',
      'prayerCountdown',
      'qibla',
      'widgetPanel',
      'placeName',
      'placeRadius',
    };
    // Names that stay in Latin letters inside Arabic and Russian text.
    final names = RegExp(r'Nūr|Health Connect|Android|Play Store|Oppo|Xiaomi|Huawei|Honor|[a-z]+\.com|Saheeh International|\{\w+\}|%s');
    for (final (lang, letters) in [('ar', RegExp('[\u0600-\u06FF]')), ('de', null), ('ru', RegExp('[а-яА-ЯёЁ]'))]) {
      test('$lang: every text of the app is there, with the same blanks, and translated', () {
        final t = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
        expect(t.keys.where((k) => !k.startsWith('@')).toSet(), keys.toSet());
        for (final k in keys) {
          final v = t[k] as String;
          expect(blanks(v), blanks(en[k] as String), reason: k);
          expect(v.trim(), isNotEmpty, reason: k);
          if (!sameEverywhere.contains(k) && !(lang == 'de' && sameInGerman.contains(k))) {
            expect(v, isNot(en[k]), reason: '$lang $k: still English');
          }
          if (letters != null && v.replaceAll(names, '').contains(RegExp('[A-Za-z]'))) {
            fail('$lang $k: Latin letters in "$v"');
          }
        }
      });
    }

    test('every verse has its German and Russian; a hadith without published German shows the English', () {
      final cyrillic = RegExp('[а-яА-ЯёЁ]');
      for (final l in [...allLights, dawn, ...dawnPool, ...why]) {
        // Only published translations: Bubenheim for the Quran, HadeethEnc for hadith, never by hand.
        if (l.isQuran) expect(l.de, isNotNull, reason: '${l.id}: no German');
        expect(l.textIn('de'), l.de ?? l.en, reason: l.id);
        expect(cyrillic.hasMatch(l.textIn('ru')), isTrue, reason: '${l.id}: no Russian');
      }
      for (final s in signs) {
        expect(s.translationIn('de'), isNot(s.translationIn('en')), reason: '${s.surah}:${s.ayah}: no German');
        expect(cyrillic.hasMatch(s.translationIn('ru')), isTrue, reason: '${s.surah}:${s.ayah}: no Russian');
      }
    });
  });

  group('store', () {
    test('steps become metres; each light is found once; the most of the day is kept', () async {
      final s = await store();
      expect(s.setTodaySteps(500), [pathFor(Clock.now(), 2000, {}).first.$2]); // 375 m
      expect(s.setTodaySteps(600), isEmpty);
      expect(s.setTodaySteps(100), isEmpty);
      expect(s.todayMetres, 450, reason: 'a lower reading never takes the day back');
      expect(s.found.keys, [pathFor(Clock.now(), 2000, {}).first.$2.id]);
    });

    test('a hard day: the goal is just outside the door, and it has its own light', () async {
      final s = await store();
      s.setHardDay(true);
      expect(s.todayGoal, hardDayMetres);
      final fresh = s.setTodaySteps(300);
      expect(fresh, contains(hardDayFor(Clock.now())));
      expect(s.progress, greaterThan(1));
      s.setHardDay(false);
      expect(s.todayGoal, 2000);
    });

    test('walks without Health Connect still count; with it, the phone\'s count wins', () async {
      final steps = FakeSteps();
      final s = await store(
        steps: steps,
        saved: {
          'nur.v1': jsonEncode({'welcomed': true}),
        },
      ); // not the install day
      s.addWalk(2000);
      await s.refresh();
      expect(s.connected, isFalse);
      expect(s.todayMetres, 1500);
      steps
        ..isConnected = true
        ..todaySteps = 5000;
      await s.refresh();
      expect(s.connected, isTrue);
      expect(s.todayMetres, 3750);
    });

    test('on the install day only the steps since installing count', () async {
      final steps = FakeSteps()
        ..isConnected = true
        ..todaySteps = 4000;
      final s = await store(steps: steps); // nothing saved: installed today
      await s.refresh();
      expect(s.stepsToday, 0, reason: 'the 4000 before installing are not counted');
      steps.todaySteps = 5000;
      await s.refresh();
      expect(s.stepsToday, 1000);
    });

    test('the long path adds up the days', () async {
      final s = await store(
        saved: {
          'nur.v1': jsonEncode({
            'days': {'2026-10-01': 3000, '2026-10-02': 2500},
          }),
        },
      );
      expect(s.totalKm, 5.5);
      s.setTodaySteps(0);
      expect(s.found.containsKey('q29_20'), isTrue, reason: '5 km in all');
    });

    test('the reminder says when it comes next, and why not today; it speaks the chosen language', () async {
      final r = FakeReminder();
      final s = await store(reminder: r);
      await s.setReminder(on: true, at: 17 * 60);
      final morning = Clock.now().copyWith(hour: 9, minute: 0);
      final evening = Clock.now().copyWith(hour: 20, minute: 0);
      expect(s.reminderNext(morning), ReminderNext.today);
      expect(s.reminderNext(evening), ReminderNext.passed);
      expect(r.lines.first, 'Up for a little walk? Even 5 minutes counts.');
      expect(r.channel, 'Daily walk reminder');
      s.setLanguage('ar');
      await Future<void>.delayed(Duration.zero);
      expect(r.lines.first, 'ما رأيك بمشي قصير؟ حتى خمس دقائق تُحتسب.');
      expect(r.channel, 'تذكير يومي بالمشي');
      s.setTodaySteps(5000);
      expect(s.reminderNext(morning), ReminderNext.full);
      await s.setReminder(on: false);
      expect(s.reminderNext(morning), isNull);
    });

    test('refused notifications: the reminder stays off and says why', () async {
      final s = await store(reminder: _RefusingReminder());
      await s.setReminder(on: true);
      expect(s.remind, isFalse);
      expect(s.reminderRefused, isTrue);
    });

    test('rain is found by going out in it; reminders skip a day already in full light', () async {
      final r = FakeReminder();
      final s = await store(reminder: r);
      s.wentOutInRain();
      expect(s.found.containsKey(rainFor(Clock.now()).id), isTrue);
      await s.setReminder(on: true, at: 18 * 60);
      expect(r.at, 18 * 60);
      expect(r.skippedToday, isFalse);
      s.setTodaySteps(3000);
      await s.planReminder();
      expect(r.skippedToday, isTrue);
    });

    test('damaged saved data: Nūr opens fresh instead of crashing', () async {
      for (final bad in ['x', '[]', '{"days": 4}', '{"goal": "far"}', '{"found": {"a": 1}}']) {
        final s = await store(saved: {'nur.v1': bad});
        expect(() => s.setTodaySteps(100), returnsNormally, reason: bad);
      }
      final s = await store(saved: {'nur.v1': '{"goal": 999999, "stride": 3}'});
      expect(s.goal, 30000);
      expect(s.strideCm, 40);
    });

    test('live steps: each step counts at once, steps while closed are caught up, no double counting', () async {
      final steps = FakeSteps();
      final s = await store(steps: steps);
      s.startLive();
      steps.live_.add(5000); // first reading: nothing walked yet
      await Future<void>.delayed(Duration.zero);
      expect(s.stepsToday, 0);
      steps.live_.add(5400);
      await Future<void>.delayed(Duration.zero);
      expect(s.stepsToday, 400);
      s.stopLive(); // Nūr in the background; the phone keeps counting
      final again = await Store.load(
        steps: steps,
        homeWidget: FakeHomeScreenWidget(),
        location: FakeLocation(),
      ); // Nūr opened again, same saved data
      expect(again.stepsToday, 400);
      again.startLive();
      steps.live_.add(6000); // 600 more while closed
      await Future<void>.delayed(Duration.zero);
      expect(again.stepsToday, 1000);
      // Health Connect catches up with the same steps: the most wins, nothing is added twice.
      steps
        ..isConnected = true
        ..todaySteps = 1000;
      await again.refresh();
      expect(again.stepsToday, 1000);
      steps.live_.add(6100);
      await Future<void>.delayed(Duration.zero);
      expect(again.stepsToday, 1100);
    });

    test('a restarted phone starts its counter at zero: Nūr keeps the day', () async {
      final steps = FakeSteps();
      final s = await store(steps: steps);
      s.startLive();
      steps.live_
        ..add(8000)
        ..add(8500);
      await Future<void>.delayed(Duration.zero);
      s.stopLive();
      s.startLive();
      steps.live_.add(120); // after a restart
      await Future<void>.delayed(Duration.zero);
      expect(s.stepsToday, 620);
    });

    test('the week: seven days, today last', () async {
      final now = Clock.now();
      final s = await store(
        saved: {
          'nur.v1': jsonEncode({
            'days': {Store.dayKey(now): 1200, Store.dayKey(DateTime(now.year, now.month, now.day - 6)): 800},
          }),
        },
      );
      expect(s.lastWeek(now), [800, 0, 0, 0, 0, 0, 1200]);
    });
  });

  group('screens', () {
    testWidgets('welcome: night to dawn in four pages, connect, shape, then Today', (tester) async {
      final (s, steps) = await pump(tester, welcomed: false);
      expect(find.text('Nūr'), findsOneWidget);
      expect(find.textContaining(welcomeLight.en.substring(0, 20)), findsOneWidget, reason: 'Al-Furqan 25:62 first');
      expect(find.text('Skip'), findsNothing);
      await tester.tap(find.text('Begin'));
      await settle(tester);
      expect(find.textContaining('Every step'), findsOneWidget);
      expect(find.textContaining(why.first.en.substring(0, 20)), findsOneWidget, reason: 'then Al-Mulk 67:15');
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.tap(find.text('3 km'));
      await tester.runAsync(() => Scrollable.ensureVisible(tester.element(find.text('Connect Health Connect')), alignment: 0.5));
      await settle(tester, 2);
      await tester.tap(find.text('Connect Health Connect'));
      await settle(tester);
      expect(find.textContaining('Connected. When your phone or a fitness app saves steps there'), findsOneWidget);
      await tester.runAsync(() => Scrollable.ensureVisible(tester.element(find.widgetWithText(FilledButton, 'Next')), alignment: 0.5));
      await settle(tester, 2);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await settle(tester);
      expect(find.text('Shape your Nūr'), findsOneWidget);
      await tester.tap(find.text('Start'));
      await settle(tester);
      expect(s.welcomed, isTrue);
      expect(s.goal, 3000);
      expect(find.text('Go out'), findsOneWidget);
      expect(steps.isConnected, isTrue);
    });

    testWidgets('step counting refused: Start asks for it, Today says so plainly, Go out asks again', (tester) async {
      final steps = FakeSteps()
        ..counter = false
        ..allowWhenAsked = false;
      final (s, _) = await pump(tester, welcomed: false, steps: steps);
      await tester.tap(find.text('Begin'));
      await settle(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(find.text('Allow step counting'), findsWidgets, reason: 'no Start without the step counter');
      await tester.runAsync(() => Scrollable.ensureVisible(tester.element(find.widgetWithText(FilledButton, 'Allow step counting'))));
      await settle(tester, 2);
      await tester.tap(find.widgetWithText(FilledButton, 'Allow step counting'));
      await settle(tester);
      expect(steps.counterAsked, isTrue);
      expect(s.welcomed, isFalse, reason: 'refused: still on the welcome');
      s.welcome(); // e.g. from an earlier version
      await settle(tester);
      expect(find.text('Steps are off'), findsOneWidget);
      steps.counterAsked = false;
      await tester.runAsync(() => Scrollable.ensureVisible(tester.element(find.text('Go out')), alignment: 0.5));
      await settle(tester, 2);
      await tester.tap(find.text('Go out'));
      await settle(tester);
      expect(steps.counterAsked, isTrue);
      expect(find.text('WALKING INTO THE LIGHT'), findsNothing, reason: 'no walk that cannot count');
      // Allowed later (for example in the phone's settings): the banner goes, counting starts.
      steps.counter = true;
      await s.refresh();
      await settle(tester);
      expect(find.text('Steps are off'), findsNothing);
    });

    testWidgets('in Arabic: right to left, Arabic words, the verse in Arabic; English again from Settings', (tester) async {
      final (s, steps) = await pump(tester);
      s.setLanguage('ar');
      await settle(tester);
      expect(Directionality.of(tester.element(find.text('اخرج'))), TextDirection.rtl);
      expect(find.text('نور اليوم'), findsOneWidget);
      final first = beforeFirstStep(DateTime.now(), null); // dawn's light in the morning, else why we walk
      expect(find.textContaining(withoutVerseMarkers(first.arabic).substring(0, 12)), findsOneWidget, reason: 'the verse in Arabic');
      expect(find.text(first.sourceArabic), findsOneWidget);
      await tester.tap(find.text('اخرج'));
      await settle(tester);
      expect(find.text('تمشي نحو النور'), findsOneWidget);
      steps.live_.add(5000);
      await settle(tester, 2);
      steps.live_.add(5600);
      await settle(tester);
      expect(find.textContaining(' م'), findsWidgets, reason: 'metres in Arabic');
      await tester.tap(find.text('إنهاء المشي'));
      await settle(tester);
      await tester.tap(find.text('تم'));
      await settle(tester);
      await tester.tap(find.byTooltip('الإعدادات'));
      await settle(tester);
      await tester.tap(find.text('English'));
      await settle(tester);
      expect(find.text('Settings'), findsOneWidget);
      expect(s.language, 'en');
    });

    testWidgets('Today at dawn: the first verse, the next light, Go out', (tester) async {
      await pump(tester);
      expect(find.text("TODAY'S LIGHT"), findsOneWidget);
      expect(find.text('0 m'), findsOneWidget);
      expect(find.textContaining(beforeFirstStep(DateTime.now(), null).en.substring(0, 20)), findsOneWidget);
      expect(find.text('Next light in 300 m'), findsOneWidget);
    });

    testWidgets('a walk: the sky brightens, light appears on the way, the end says what you found', (tester) async {
      final (s, steps) = await pump(tester);
      await tester.tap(find.text('Go out'));
      await settle(tester);
      expect(find.text('WALKING INTO THE LIGHT'), findsOneWidget);
      steps.live_.add(10000); // the phone's counter as the walk starts
      await settle(tester, 2);
      steps.live_.add(10200);
      await settle(tester, 3);
      expect(find.textContaining('200 steps'), findsOneWidget);
      steps.live_.add(10450); // 337 m: the first light
      await settle(tester);
      expect(find.text('LIGHT FOUND'), findsOneWidget);
      expect(find.textContaining(pathFor(Clock.now(), 2000, {})[0].$2.en.substring(0, 30)), findsOneWidget);
      steps.live_.add(11400); // 1050 m
      await settle(tester);
      await tester.tap(find.text('Finish walk'));
      await settle(tester);
      expect(find.text('You went out.'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await settle(tester);
      expect(find.text('1.1 km'), findsOneWidget);
      expect(s.found.keys, containsAll([for (final e in pathFor(Clock.now(), 2000, {}).take(2)) e.$2.id]));
      expect(
        find.textContaining(pathFor(Clock.now(), 2000, {})[1].$2.en.substring(0, 30)),
        findsOneWidget,
        reason: 'the latest light shows on Today',
      );
    });

    testWidgets('without a step sensor the walk still runs on time', (tester) async {
      final _ = await pump(tester, steps: FakeSteps()..sensorFails = true);
      await tester.tap(find.text('Go out'));
      await settle(tester);
      expect(find.textContaining('steps are counted by your phone'), findsOneWidget);
      await tester.tap(find.text('Finish walk'));
      await settle(tester);
      expect(find.text('You stepped out.'), findsOneWidget);
    });

    testWidgets('the back gesture during a walk finishes it, never loses it', (tester) async {
      final (s, steps) = await pump(tester);
      await tester.tap(find.text('Go out'));
      await settle(tester);
      steps.live_.add(5000);
      await settle(tester, 2);
      steps.live_.add(5800);
      await settle(tester, 3);
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      await nav.maybePop();
      await settle(tester);
      expect(find.text('You went out.'), findsOneWidget);
      expect(s.walkSteps.values.single, 800);
    });

    testWidgets('hard day, new way and the weather', (tester) async {
      final (s, _) = await pump(tester);
      await tester.tap(find.text('Hard day'));
      await settle(tester);
      expect(find.text('A HARD DAY · JUST STEP OUTSIDE'), findsOneWidget);
      expect(find.text('of 200 m'), findsOneWidget);
      expect(find.textContaining(hardDayFor(Clock.now()).en.substring(0, 30)), findsOneWidget);
      await tester.ensureVisible(find.text('New way'));
      await tester.tap(find.text('New way'));
      await settle(tester);
      expect(find.byTooltip('Another way'), findsOneWidget);
      await tester.runAsync(() => Scrollable.ensureVisible(tester.element(find.text('Weather')), alignment: 0.5));
      await settle(tester, 2);
      await tester.tap(find.text('Weather'));
      await settle(tester);
      expect(find.textContaining(rainFor(Clock.now()).en.substring(0, 30)), findsOneWidget);
      await tester.tap(find.text('Go out in the rain'));
      await settle(tester);
      expect(find.text('WALKING IN THE RAIN'), findsOneWidget);
      expect(s.isHardDay, isTrue);
    });

    testWidgets('the collection shows found light and what the rest needs', (tester) async {
      final (s, _) = await pump(tester);
      s.setTodaySteps(1400);
      await settle(tester);
      await tester.tap(find.byTooltip('The light you found'));
      await settle(tester);
      expect(find.byType(Collection), findsOneWidget);
      expect(find.text('2 of ${allLights.length} found'), findsOneWidget); // 1050 m: the lights at 300 m and 1 km
      await tester.scrollUntilVisible(
        find.textContaining('more waiting on your walks'),
        300,
        scrollable: find.descendant(of: find.byType(Collection), matching: find.byType(Scrollable)).first,
      );
      expect(find.textContaining('${pool.length - 2} more waiting on your walks'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await settle(tester, 3);
      expect(find.text('Walk 1000 km in all'), findsOneWidget);
      expect(find.textContaining('${hardDays.length + rains.length} more waiting for hard days'), findsOneWidget);
    });

    testWidgets('settings: goal, height, connect, reminder', (tester) async {
      final (s, steps) = await pump(tester);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      await tester.tap(find.text('5 km'));
      await tester.pump();
      expect(s.goal, 5000);
      await tester.ensureVisible(find.text('Connect Health Connect'));
      await settle(tester);
      await tester.tap(find.text('Connect Health Connect'));
      await settle(tester);
      expect(steps.isConnected, isTrue);
      expect(find.textContaining('Connected. When your phone or a fitness app saves steps there'), findsOneWidget);
      expect(find.text('Remind me to walk'), findsOneWidget);
    });

    testWidgets('signs: hold the hills, the verse comes; let go, it goes', (tester) async {
      final (s, _) = await pump(tester);
      await tester.runAsync(s.allowLocation);
      await settle(tester);
      final size = tester.getSize(find.byType(SignGestureLayer));
      final hills = Offset(8, size.height * 0.66); // bare hills at the edge, beside the cards
      final gesture = await tester.startGesture(hills);
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 300));
      final sign = signFor(SignTarget.mountains, DateTime.now(), prayerTimesFor(DateTime.now(), s.lat!, s.lng!)?.maghrib);
      expect(find.text('A SIGN'), findsOneWidget);
      expect(find.text(sign.translationIn('en')), findsOneWidget);
      expect(find.text('${sign.surahName} · ${sign.surah}:${sign.ayah}'), findsOneWidget);
      double shown() =>
          tester.widget<AnimatedOpacity>(find.ancestor(of: find.text('A SIGN'), matching: find.byType(AnimatedOpacity))).opacity;
      expect(shown(), 1);
      await gesture.up();
      await settle(tester);
      expect(shown(), 0, reason: 'faded out (kept while it fades)');
    });

    testWidgets('hold the distance: Diagnostics', (tester) async {
      final (s, steps) = await pump(tester);
      steps
        ..isConnected = true
        ..todaySteps = 6619;
      await tester.runAsync(s.refresh);
      await settle(tester);
      await tester.longPress(find.byWidgetPredicate((w) => w is GestureDetector && w.onLongPress != null && w.child is FittedBox));
      await settle(tester);
      expect(find.text('Diagnostics'), findsOneWidget);
      expect(find.text('6619'), findsOneWidget);
      expect(find.text('4964 m'), findsOneWidget);
      expect(find.text('75 cm'), findsOneWidget);
      expect(find.text('connected'), findsOneWidget);
      expect(find.text('never this session'), findsOneWidget);
      expect(find.text('Credit log (temporary)'), findsOneWidget); // its lines: the credit log tests
      await tester.ensureVisible(find.text('Unlock all lights'));
      await tester.tap(find.text('Unlock all lights'));
      await settle(tester);
      expect(s.found.length, allLights.length);
      expect(find.text('${allLights.length} of ${allLights.length} found'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await settle(tester);
      expect(find.text('Diagnostics'), findsNothing);
    });

    testWidgets('holding the verse card opens it, not the sign behind it', (tester) async {
      final (s, _) = await pump(tester);
      await tester.runAsync(s.allowLocation);
      await settle(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(LightCard).first));
      await tester.pump(const Duration(milliseconds: 800));
      await gesture.up();
      await settle(tester);
      expect(find.text('A SIGN'), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget, reason: 'the verse, in full');
    });

    testWidgets('steps waiting for a check show as "+… being counted…" under the distance', (tester) async {
      final (s, steps) = await pump(tester);
      s
        ..countOnlyOutdoor = true
        ..lastPlaceCheckAt = Clock.now().subtract(const Duration(minutes: 30));
      await tester.runAsync(() => s.addPlace(const Place(id: 'p', lat: 0, lng: 0, radiusM: 100, name: 'Home')));
      s.seenAt = Clock.now().subtract(const Duration(minutes: 3));
      steps
        ..isConnected = true
        ..todaySteps = 400;
      await tester.runAsync(() async {
        await s.refresh();
        await pumpEventQueue(); // its place check finds no fix: the steps keep waiting
      });
      await settle(tester);
      expect(s.pendingStepsShown, greaterThan(0));
      expect(find.textContaining('being counted…'), findsOneWidget);
    });

    testWidgets('the sky draws only while Today is in front, and only its moving layers', (tester) async {
      await pump(tester);
      expect(
        find.descendant(of: find.byType(Sky), matching: find.byType(RepaintBoundary)),
        findsAtLeastNWidgets(4),
        reason: 'sky, lights, land, walker',
      );
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'the stars twinkle on Today');
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'Settings in front: the sky behind is still');
      await tester.tapAt(const Offset(5, 5)); // close it
      await settle(tester);
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'back on Today: it twinkles again');
    });

    test('what a press on the sky holds', () {
      const size = Size(400, 1000);
      // Night, the moon just over the hills on the right; the sun down.
      expect(signTargetFor(const Offset(320, 562), size, light: 0, sun: 0, moonAltitude: -10), SignTarget.moon);
      expect(signTargetFor(const Offset(40, 700), size, light: 0, sun: 0), SignTarget.mountains);
      expect(signTargetFor(const Offset(40, 300), size, light: 0, sun: 0), SignTarget.stars);
      expect(signTargetFor(const Offset(40, 300), size, light: 1, sun: 0.6), SignTarget.sky);
      expect(signTargetFor(const Offset(200, 640 - 0.6 * 360), size, light: 1, sun: 0.6), SignTarget.sun);
      expect(signTargetFor(const Offset(200, 900), size, light: 1, sun: 0.6), isNull, reason: 'the path');
    });

    testWidgets('settings: more than 8 km, and the reminder after Dhuhr', (tester) async {
      final (s, _) = await pump(tester);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      await tester.tap(find.text('More…'));
      await tester.pump();
      expect(s.goal, 10000);
      expect(find.byWidgetPredicate((w) => w is Slider && w.min == 10 && w.max == 30), findsOneWidget, reason: '10 to 30 km');
      await tester.ensureVisible(find.text('Remind me to walk'));
      await tester.tap(find.text('Remind me to walk'));
      await settle(tester);
      expect(find.text('Fixed time'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      await tester.tap(find.text('After Dhuhr'));
      await settle(tester);
      expect(s.remindAfterDawn, isTrue);
      expect(find.text('Time'), findsNothing, reason: 'the time follows Dhuhr');
    });

    for (final (size, text, lang) in const [
      (Size(360, 640), 1.0, 'en'),
      (Size(360, 640), 2.0, 'en'),
      (Size(320, 568), 1.5, 'en'),
      (Size(412, 915), 1.3, 'en'),
      (Size(360, 640), 1.0, 'ar'),
      (Size(360, 640), 2.0, 'ar'),
      (Size(320, 568), 1.5, 'ar'),
    ]) {
      testWidgets('every screen fits: ${size.width.toInt()}×${size.height.toInt()}, text ×$text, $lang', (tester) async {
        final errors = Errors();
        await errors.run(() async {
          final (s, steps) = await pump(tester, size: size, text: text, welcomed: false);
          s.setLanguage(lang);
          await settle(tester);
          final ar = lang == 'ar';
          // The button is always on screen: only the words above it scroll.
          for (final b in ar ? ['ابدأ', 'التالي'] : ['Begin', 'Next']) {
            await tester.tap(find.text(b));
            await settle(tester);
          }
          s.welcome();
          await settle(tester);
          String t(String en, String arabic) => ar ? arabic : en;
          for (final steps_ in [0, 1500, 3000, 6000]) {
            s.setTodaySteps(steps_);
            await settle(tester, 15);
          }
          await tester.tap(find.byTooltip(t('Settings', 'الإعدادات')));
          await settle(tester);
          await tester.tapAt(const Offset(5, 5));
          await settle(tester);
          await tester.tap(find.byTooltip(t('The light you found', 'النور الذي وجدته')));
          await settle(tester);
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -5000));
          await settle(tester);
          Navigator.of(tester.element(find.byType(Collection))).pop();
          await settle(tester);
          final more = t('Walk a little more', 'امشِ قليلًا بعد');
          await tester.runAsync(() => Scrollable.ensureVisible(tester.element(find.text(more))));
          await settle(tester, 2);
          await tester.tap(find.text(t('New way', 'طريق جديد')));
          await tester.tap(find.text(more));
          await settle(tester);
          steps.live_.add(1000);
          await settle(tester, 2);
          steps.live_.add(9000);
          await settle(tester);
          await tester.tap(find.text(t('Finish walk', 'إنهاء المشي')));
          await settle(tester);
          await tester.tap(find.text(t('Done', 'تم')));
          await settle(tester);
          await tester.pumpWidget(const SizedBox());
        });
      });
    }
  });
}

class _RefusingReminder extends FakeReminder {
  @override
  Future<bool> requestPermission() async => false;
}
