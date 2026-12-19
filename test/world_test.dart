// Nūr around the world: prayer times, the sun, the moon, the Qibla, the Hijri date and the days the
// steps are kept by, at places on every continent, at both poles, on both sides of the date line and
// in every odd time zone (+5:45, +8:45, +12:45, +14, −9:30, …).
//
// Each check holds in any time zone. Run under each place's own zone (tool/world_tests.sh), the
// checks for that place also read its clock: Dhuhr on today's date, near midday.
//
// The prayer times and the moon are checked against independent, more precise formulas written
// here (Meeus, "Astronomical Algorithms"; the NOAA solar calculator), the Hijri date against the
// arithmetic calendar of Calendrical Calculations, the Qibla against a vector derivation.

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:nur/core/hijri.dart';
import 'package:nur/core/moon.dart';
import 'package:nur/core/qibla.dart';
import 'package:nur/core/quran_refs.dart';
import 'package:nur/core/sun_times.dart';
import 'package:nur/core/walk_timeline.dart';
import 'package:nur/places.dart';
import 'package:nur/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeGate, FakeHomeScreenWidget, FakeLocation, FakeReminder, FakeSteps;

typedef City = ({String name, double lat, double lng, String tz});

const List<City> cities = [
  // The Arabian Peninsula, the Middle East, Iran, Central and South Asia
  (name: 'Mecca', lat: 21.4225, lng: 39.8262, tz: 'Asia/Riyadh'),
  (name: 'Medina', lat: 24.4686, lng: 39.6142, tz: 'Asia/Riyadh'),
  (name: 'Dubai', lat: 25.2048, lng: 55.2708, tz: 'Asia/Dubai'),
  (name: 'Baghdad', lat: 33.3152, lng: 44.3661, tz: 'Asia/Baghdad'),
  (name: 'Beirut (clocks change at midnight)', lat: 33.8938, lng: 35.5018, tz: 'Asia/Beirut'),
  (name: 'Jerusalem', lat: 31.7683, lng: 35.2137, tz: 'Asia/Jerusalem'),
  (name: 'Istanbul', lat: 41.0082, lng: 28.9784, tz: 'Europe/Istanbul'),
  (name: 'Tehran (+3:30)', lat: 35.6892, lng: 51.389, tz: 'Asia/Tehran'),
  (name: 'Kabul (+4:30)', lat: 34.5553, lng: 69.2075, tz: 'Asia/Kabul'),
  (name: 'Tashkent', lat: 41.2995, lng: 69.2401, tz: 'Asia/Tashkent'),
  (name: 'Almaty', lat: 43.2389, lng: 76.8897, tz: 'Asia/Almaty'),
  (name: 'Karachi', lat: 24.8607, lng: 67.0011, tz: 'Asia/Karachi'),
  (name: 'Delhi (+5:30)', lat: 28.6139, lng: 77.209, tz: 'Asia/Kolkata'),
  (name: 'Colombo (+5:30)', lat: 6.9271, lng: 79.8612, tz: 'Asia/Colombo'),
  (name: 'Kathmandu (+5:45)', lat: 27.7172, lng: 85.324, tz: 'Asia/Kathmandu'),
  (name: 'Dhaka', lat: 23.8103, lng: 90.4125, tz: 'Asia/Dhaka'),
  (name: 'Yangon (+6:30)', lat: 16.8409, lng: 96.1735, tz: 'Asia/Yangon'),
  // East and South-East Asia
  (name: 'Kashgar (Beijing time, the sun 3 hours behind)', lat: 39.4704, lng: 75.9898, tz: 'Asia/Shanghai'),
  (name: 'Urumqi', lat: 43.8256, lng: 87.6168, tz: 'Asia/Urumqi'),
  (name: 'Beijing', lat: 39.9042, lng: 116.4074, tz: 'Asia/Shanghai'),
  (name: 'Kuala Lumpur', lat: 3.139, lng: 101.6869, tz: 'Asia/Kuala_Lumpur'),
  (name: 'Singapore', lat: 1.3521, lng: 103.8198, tz: 'Asia/Singapore'),
  (name: 'Jakarta', lat: -6.2088, lng: 106.8456, tz: 'Asia/Jakarta'),
  (name: 'Makassar', lat: -5.1477, lng: 119.4327, tz: 'Asia/Makassar'),
  (name: 'Jayapura', lat: -2.5337, lng: 140.7181, tz: 'Asia/Jayapura'),
  (name: 'Manila', lat: 14.5995, lng: 120.9842, tz: 'Asia/Manila'),
  (name: 'Seoul', lat: 37.5665, lng: 126.978, tz: 'Asia/Seoul'),
  (name: 'Tokyo', lat: 35.6762, lng: 139.6503, tz: 'Asia/Tokyo'),
  // Russia, the Arctic
  (name: 'Moscow', lat: 55.7558, lng: 37.6173, tz: 'Europe/Moscow'),
  (name: 'Kazan', lat: 55.7963, lng: 49.1088, tz: 'Europe/Moscow'),
  (name: 'Grozny', lat: 43.3178, lng: 45.6949, tz: 'Europe/Moscow'),
  (name: 'Yakutsk', lat: 62.0355, lng: 129.6755, tz: 'Asia/Yakutsk'),
  (name: 'Anadyr (+12)', lat: 64.7337, lng: 177.4968, tz: 'Asia/Anadyr'),
  (name: 'Murmansk (polar night)', lat: 68.9585, lng: 33.0827, tz: 'Europe/Moscow'),
  (name: 'Tromsø (midnight sun)', lat: 69.6492, lng: 18.9553, tz: 'Europe/Oslo'),
  (name: 'Longyearbyen (78° N)', lat: 78.2232, lng: 15.6267, tz: 'Arctic/Longyearbyen'),
  (name: 'Utqiagvik (71° N)', lat: 71.2906, lng: -156.7886, tz: 'America/Anchorage'),
  (name: 'Nuuk', lat: 64.1814, lng: -51.6941, tz: 'America/Nuuk'),
  (name: 'Reykjavík', lat: 64.1466, lng: -21.9426, tz: 'Atlantic/Reykjavik'),
  (name: 'North Pole', lat: 90, lng: 0, tz: 'UTC'),
  // Europe
  (name: 'Aachen', lat: 50.86456, lng: 6.15472, tz: 'Europe/Berlin'),
  (name: 'London', lat: 51.5074, lng: -0.1278, tz: 'Europe/London'),
  (name: 'Paris', lat: 48.8566, lng: 2.3522, tz: 'Europe/Paris'),
  (name: 'Vigo (Spain: the sun 2½ hours behind the clock)', lat: 42.2406, lng: -8.7207, tz: 'Europe/Madrid'),
  (name: 'Sarajevo', lat: 43.8563, lng: 18.4131, tz: 'Europe/Sarajevo'),
  (name: 'Helsinki', lat: 60.1699, lng: 24.9384, tz: 'Europe/Helsinki'),
  // Africa
  (name: 'Cairo (clocks change at midnight)', lat: 30.0444, lng: 31.2357, tz: 'Africa/Cairo'),
  (name: 'Casablanca (clocks change for Ramadan)', lat: 33.5731, lng: -7.5898, tz: 'Africa/Casablanca'),
  (name: 'Dakar', lat: 14.7167, lng: -17.4677, tz: 'Africa/Dakar'),
  (name: 'Lagos', lat: 6.5244, lng: 3.3792, tz: 'Africa/Lagos'),
  (name: 'Khartoum', lat: 15.5007, lng: 32.5599, tz: 'Africa/Khartoum'),
  (name: 'Mogadishu', lat: 2.0469, lng: 45.3182, tz: 'Africa/Mogadishu'),
  (name: 'Nairobi', lat: -1.2921, lng: 36.8219, tz: 'Africa/Nairobi'),
  (name: 'Johannesburg', lat: -26.2041, lng: 28.0473, tz: 'Africa/Johannesburg'),
  (name: 'Cape Town', lat: -33.9249, lng: 18.4241, tz: 'Africa/Johannesburg'),
  // The Americas
  (name: 'New York', lat: 40.7128, lng: -74.006, tz: 'America/New_York'),
  (name: 'Toronto', lat: 43.6532, lng: -79.3832, tz: 'America/Toronto'),
  (name: "St. John's (−3:30)", lat: 47.5615, lng: -52.7126, tz: 'America/St_Johns'),
  (name: 'Chicago', lat: 41.8781, lng: -87.6298, tz: 'America/Chicago'),
  (name: 'Los Angeles', lat: 34.0522, lng: -118.2437, tz: 'America/Los_Angeles'),
  (name: 'Anchorage', lat: 61.2181, lng: -149.9003, tz: 'America/Anchorage'),
  (name: 'Havana (clocks change at midnight)', lat: 23.1136, lng: -82.3666, tz: 'America/Havana'),
  (name: 'Mexico City', lat: 19.4326, lng: -99.1332, tz: 'America/Mexico_City'),
  (name: 'Bogotá', lat: 4.711, lng: -74.0721, tz: 'America/Bogota'),
  (name: 'Quito (on the equator)', lat: -0.1807, lng: -78.4678, tz: 'America/Guayaquil'),
  (name: 'Lima', lat: -12.0464, lng: -77.0428, tz: 'America/Lima'),
  (name: 'São Paulo', lat: -23.5505, lng: -46.6333, tz: 'America/Sao_Paulo'),
  (name: 'Asunción', lat: -25.2637, lng: -57.5759, tz: 'America/Asuncion'),
  (name: 'Santiago (clocks change at midnight)', lat: -33.4489, lng: -70.6693, tz: 'America/Santiago'),
  (name: 'Buenos Aires', lat: -34.6037, lng: -58.3816, tz: 'America/Argentina/Buenos_Aires'),
  (name: 'Ushuaia (55° S)', lat: -54.8019, lng: -68.303, tz: 'America/Argentina/Ushuaia'),
  // Oceania, the Pacific and the date line
  (name: 'Perth', lat: -31.9505, lng: 115.8605, tz: 'Australia/Perth'),
  (name: 'Eucla (+8:45)', lat: -31.6772, lng: 128.889, tz: 'Australia/Eucla'),
  (name: 'Adelaide (+9:30)', lat: -34.9285, lng: 138.6007, tz: 'Australia/Adelaide'),
  (name: 'Sydney', lat: -33.8688, lng: 151.2093, tz: 'Australia/Sydney'),
  (name: 'Lord Howe (half-hour clock change)', lat: -31.5553, lng: 159.0821, tz: 'Australia/Lord_Howe'),
  (name: 'Auckland', lat: -36.8485, lng: 174.7633, tz: 'Pacific/Auckland'),
  (name: 'Chatham Islands (+12:45, west of the date line)', lat: -43.9535, lng: -176.5597, tz: 'Pacific/Chatham'),
  (name: 'Suva', lat: -18.1416, lng: 178.4419, tz: 'Pacific/Fiji'),
  (name: 'Tarawa (+12)', lat: 1.4518, lng: 172.9717, tz: 'Pacific/Tarawa'),
  (name: 'Apia, Samoa (+13, west of the date line)', lat: -13.8333, lng: -171.7667, tz: 'Pacific/Apia'),
  (name: "Nuku'alofa, Tonga (+13)", lat: -21.1394, lng: -175.2049, tz: 'Pacific/Tongatapu'),
  (name: 'Kiritimati (+14)', lat: 1.8721, lng: -157.4278, tz: 'Pacific/Kiritimati'),
  (name: 'Pago Pago (−11)', lat: -14.2756, lng: -170.702, tz: 'Pacific/Pago_Pago'),
  (name: 'Honolulu', lat: 21.3069, lng: -157.8583, tz: 'Pacific/Honolulu'),
  (name: 'Marquesas (−9:30)', lat: -8.911, lng: -140.0997, tz: 'Pacific/Marquesas'),
  (name: 'McMurdo (78° S)', lat: -77.8463, lng: 166.6682, tz: 'Antarctica/McMurdo'),
  (name: 'South Pole', lat: -90, lng: 0, tz: 'UTC'),
  (name: 'Null Island', lat: 0, lng: 0, tz: 'UTC'),
  (name: 'On the date line, east (UTC+12)', lat: 10, lng: 180, tz: 'Etc/GMT-12'),
  (name: 'On the date line, west (UTC−12)', lat: -10, lng: -180, tz: 'Etc/GMT+12'),
];

/// The zone this run is in (tool/world_tests.sh sets it), or null.
final String? runZone = Platform.environment['TZ'];

bool isLocal(City c) => runZone == c.tz;

/// Every day of [year], as the phone's calendar has them.
Iterable<DateTime> daysOf(int year) sync* {
  for (var d = DateTime(year); d.year == year; d = DateTime(d.year, d.month, d.day + 1)) {
    yield d;
  }
}

// ---- An independent sun (Meeus ch. 25, as the NOAA solar calculator), precise to under a minute ----

const _r = pi / 180;

double _jd(DateTime t) => t.toUtc().millisecondsSinceEpoch / 86400000 + 2440587.5;

/// The sun's declination (degrees) and the equation of time (minutes) at [t].
(double, double) refSun(DateTime t) {
  final c = (_jd(t) - 2451545) / 36525;
  final l0 = (280.46646 + c * (36000.76983 + c * 0.0003032)) % 360;
  final m = 357.52911 + c * (35999.05029 - 0.0001537 * c);
  final e = 0.016708634 - c * (0.000042037 + 0.0000001267 * c);
  final centre =
      sin(m * _r) * (1.914602 - c * (0.004817 + 0.000014 * c)) + sin(2 * m * _r) * (0.019993 - 0.000101 * c) + sin(3 * m * _r) * 0.000289;
  final omega = 125.04 - 1934.136 * c;
  final lambda = l0 + centre - 0.00569 - 0.00478 * sin(omega * _r);
  final eps0 = 23 + (26 + (21.448 - c * (46.815 + c * (0.00059 - c * 0.001813))) / 60) / 60;
  final eps = eps0 + 0.00256 * cos(omega * _r);
  final decl = asin(sin(eps * _r) * sin(lambda * _r)) / _r;
  final y = pow(tan(eps * _r / 2), 2).toDouble();
  final eq =
      y * sin(2 * l0 * _r) -
      2 * e * sin(m * _r) +
      4 * e * y * sin(m * _r) * cos(2 * l0 * _r) -
      0.5 * y * y * sin(4 * l0 * _r) -
      1.25 * e * e * sin(2 * m * _r);
  return (decl, 4 * eq / _r);
}

/// When the sun is at its highest near [around].
DateTime refNoon(DateTime around, double lng) {
  var t = around;
  for (var i = 0; i < 3; i++) {
    final utcDay = DateTime.utc(t.toUtc().year, t.toUtc().month, t.toUtc().day);
    final (_, eq) = refSun(t);
    final noon = utcDay.add(Duration(milliseconds: ((720 - 4 * lng - eq) * 60000).round()));
    // Stay on the same noon: the one nearest the guess.
    t = noon.difference(around).inHours > 12
        ? noon.subtract(const Duration(days: 1))
        : noon.difference(around).inHours < -12
        ? noon.add(const Duration(days: 1))
        : noon;
  }
  return t;
}

/// When the sun is at [elevation] degrees before (rising) or after [noon], or null if it isn't that day.
DateTime? refAt(DateTime noon, double lat, double elevation, {required bool rising}) {
  var t = noon;
  for (var i = 0; i < 4; i++) {
    final (decl, _) = refSun(t);
    final c = (sin(elevation * _r) - sin(lat * _r) * sin(decl * _r)) / (cos(lat * _r) * cos(decl * _r));
    if (c.abs() > 1) return null;
    final minutes = acos(c) / _r * 4;
    t = noon.add(Duration(milliseconds: ((rising ? -minutes : minutes) * 60000).round()));
  }
  return t;
}

/// The Asr elevation (a shadow its object's length plus the noon shadow) on the day of [noon].
double refAsrElevation(DateTime noon, double lat) {
  final (decl, _) = refSun(noon);
  return atan(1 / (1 + tan(((lat - decl) * _r).abs()))) / _r;
}

// ---- Independent moon phases (Meeus ch. 49): the true new and full moons, to a few minutes ----

DateTime meeusPhase(double k) {
  final t = k / 1236.85;
  var jde = 2451550.09766 + 29.530588861 * k + 0.00015437 * t * t - 0.00000015 * t * t * t + 0.00000000073 * t * t * t * t;
  final e = 1 - 0.002516 * t - 0.0000074 * t * t;
  final m = (2.5534 + 29.1053567 * k - 0.0000014 * t * t) * _r;
  final mp = (201.5643 + 385.81693528 * k + 0.0107582 * t * t + 0.00001238 * t * t * t) * _r;
  final f = (160.7108 + 390.67050284 * k - 0.0016118 * t * t - 0.00000227 * t * t * t) * _r;
  final om = (124.7746 - 1.56375588 * k + 0.0020672 * t * t) * _r;
  final full = (k - k.floor()).abs() > 0.25;
  jde +=
      (full ? -0.40614 : -0.4072) * sin(mp) +
      (full ? 0.17302 : 0.17241) * e * sin(m) +
      (full ? 0.01614 : 0.01608) * sin(2 * mp) +
      (full ? 0.01043 : 0.01039) * sin(2 * f) +
      (full ? 0.00734 : 0.00739) * e * sin(mp - m) -
      (full ? 0.00515 : 0.00514) * e * sin(mp + m) +
      (full ? 0.00209 : 0.00208) * e * e * sin(2 * m) -
      0.00111 * sin(mp - 2 * f) -
      0.00057 * sin(mp + 2 * f) +
      0.00056 * e * sin(2 * mp + m) -
      0.00042 * sin(3 * mp) +
      0.00042 * e * sin(m + 2 * f) +
      0.00038 * e * sin(m - 2 * f) -
      0.00024 * e * sin(2 * mp - m) -
      0.00017 * sin(om);
  return DateTime.fromMillisecondsSinceEpoch(((jde - 2440587.5) * 86400000).round(), isUtc: true);
}

// ---- The arithmetic Islamic calendar of Calendrical Calculations (Reingold & Dershowitz) ----

int _floorDiv(int a, int b) => (a / b).floor();

int fixedFromGregorian(int y, int m, int d) {
  final leap = y % 4 == 0 && (y % 100 != 0 || y % 400 == 0);
  return 365 * (y - 1) +
      _floorDiv(y - 1, 4) -
      _floorDiv(y - 1, 100) +
      _floorDiv(y - 1, 400) +
      _floorDiv(367 * m - 362, 12) +
      (m <= 2 ? 0 : (leap ? -1 : -2)) +
      d;
}

const islamicEpoch = 227015; // 16 July 622 (Julian)

int fixedFromIslamic(int y, int m, int d) =>
    d + 29 * (m - 1) + _floorDiv(6 * m - 1, 11) + (y - 1) * 354 + _floorDiv(3 + 11 * y, 30) + islamicEpoch - 1;

({int day, int month, int year}) refHijri(int fixed) {
  final year = _floorDiv(30 * (fixed - islamicEpoch) + 10646, 10631);
  final prior = fixed - fixedFromIslamic(year, 1, 1);
  final month = _floorDiv(11 * prior + 330, 325);
  return (day: fixed - fixedFromIslamic(year, month, 1) + 1, month: month, year: year);
}

// ---- The Qibla, by vectors: the direction to the Kaaba projected on the ground ----

(double, double) refQibla(double lat, double lng) {
  List<double> unit(double la, double ln) => [cos(la * _r) * cos(ln * _r), cos(la * _r) * sin(ln * _r), sin(la * _r)];
  double dot(List<double> a, List<double> b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  final p = unit(lat, lng), k = unit(21.4225, 39.8262);
  final north = [-sin(lat * _r) * cos(lng * _r), -sin(lat * _r) * sin(lng * _r), cos(lat * _r)];
  final east = [-sin(lng * _r), cos(lng * _r), 0.0];
  final along = dot(k, p);
  final d = [k[0] - along * p[0], k[1] - along * p[1], k[2] - along * p[2]];
  final bearing = (atan2(dot(d, east), dot(d, north)) / _r + 360) % 360;
  final cross = [p[1] * k[2] - p[2] * k[1], p[2] * k[0] - p[0] * k[2], p[0] * k[1] - p[1] * k[0]];
  final km = 6371 * atan2(sqrt(dot(cross, cross)), along);
  return (bearing, km);
}

double minutesApart(DateTime a, DateTime b) => a.difference(b).inSeconds.abs() / 60;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the run: its time zone, and which places are local to it', () {
    final zone = runZone ?? '(the machine\'s zone)';
    final local = [
      for (final c in cities)
        if (isLocal(c)) c.name,
    ];
    // ignore: avoid_print
    print('Time zone: $zone (${DateTime(2026, 1, 15).timeZoneName} / ${DateTime(2026, 7, 15).timeZoneName}); local: ${local.join(', ')}');
  });

  group('prayer times around the world', () {
    for (final c in cities) {
      test('${c.name}: every day of 2026 and 29 February 2028, in order, near the right day', () {
        final failures = <String>[];
        for (final day in [...daysOf(2026), DateTime(2028, 2, 29)]) {
          final t = prayerTimesFor(day, c.lat, c.lng);
          if (t == null) {
            failures.add('${Store.dayKey(day)}: none');
            continue;
          }
          final order = [t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha];
          for (var i = 1; i < order.length; i++) {
            if (!order[i].isAfter(order[i - 1])) failures.add('${Store.dayKey(day)}: out of order at $i: ${order.map(hhmm).join(' ')}');
          }
          if (t.isha.difference(t.fajr) >= const Duration(hours: 24)) failures.add('${Store.dayKey(day)}: more than a day long');
          // Dhuhr belongs to this day on the phone: within 12 hours of its midday.
          final midday = DateTime(day.year, day.month, day.day, 12);
          // (Up to 12 hours, plus the equation of time for a place half a world from the phone.)
          if (t.dhuhr.difference(midday).inMinutes.abs() > 12 * 60 + 20) {
            failures.add('${Store.dayKey(day)}: Dhuhr ${t.dhuhr} is another day');
          }
          if (isLocal(c)) {
            // On the place's own clock: Dhuhr today, around midday (Kashgar and Vigo run late).
            final d = t.dhuhr;
            if (Store.dayKey(d) != Store.dayKey(day)) failures.add('${Store.dayKey(day)}: Dhuhr falls on ${Store.dayKey(d)}');
            final clock = d.hour * 60 + d.minute;
            if (clock < 10 * 60 || clock >= 16 * 60) failures.add('${Store.dayKey(day)}: Dhuhr at ${hhmm(d)}');
            if (c.lat.abs() <= 60) {
              for (final (name, x) in [('sunrise', t.sunrise), ('maghrib', t.maghrib)]) {
                if (Store.dayKey(x) != Store.dayKey(day)) failures.add('${Store.dayKey(day)}: $name on ${Store.dayKey(x)}');
              }
            }
          }
        }
        expect(failures.take(10), isEmpty, reason: '${failures.length} days wrong');
      });
    }

    test("the sun's place as in Meeus's worked examples (13 October 1992)", () {
      // Example 25.a: declination −7.78507°; example 28.b: equation of time +13 min 42.7 s.
      final (declination, eqTime) = sunAt(DateTime.utc(1992, 10, 13));
      expect(declination * 180 / pi, closeTo(-7.78507, 0.005));
      expect(eqTime, closeTo(13.712, 0.05));
      final (refDecl, refEq) = refSun(DateTime.utc(1992, 10, 13));
      expect(refDecl, closeTo(-7.78507, 0.005));
      expect(refEq, closeTo(13.712, 0.05));
    });

    test('against an independent, more precise sun: within a minute', () {
      final worst = <String, (double, String)>{};
      void note(String what, double off, String where) {
        if (off > (worst[what]?.$1 ?? -1)) worst[what] = (off, where);
      }

      final failures = <String>[];
      // The sun alone: 18° and 17°, without the minute after noon the methods add to Dhuhr.
      const sun = (id: 'sun', fajr: 18.0, isha: 17.0, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 0, 0, 0, 0]);
      for (final c in cities) {
        if (c.lat.abs() > 60) continue; // far north and south the times are adjusted by design
        for (final day in daysOf(2026)) {
          final t = prayerTimesFor(day, c.lat, c.lng, method: sun)!;
          final noon = refNoon(t.dhuhr, c.lng);
          final rise = refAt(noon, c.lat, -0.833, rising: true);
          final set = refAt(noon, c.lat, -0.833, rising: false);
          final asr = refAt(noon, c.lat, refAsrElevation(noon, c.lat), rising: false);
          final fajr = refAt(noon, c.lat, -18, rising: true);
          final isha = refAt(noon, c.lat, -17, rising: false);
          final where = '${c.name} ${Store.dayKey(day)}';
          void check(String what, DateTime app, DateTime? ref, double limit) {
            if (ref == null) return; // no true twilight that night: the app's limit applies
            final off = minutesApart(app, ref);
            note(what, off, where);
            if (off > limit) failures.add('$where $what: ${hhmm(app)} vs ${hhmm(ref)} (${off.toStringAsFixed(1)} min)');
          }

          // To the minute; sunrise is rounded down and Maghrib up, so those two may be up to a minute more.
          check('dhuhr', t.dhuhr, noon, 1);
          check('sunrise', t.sunrise, rise, 1.6);
          check('maghrib', t.maghrib, set, 1.6);
          check('asr', t.asr, asr, 1);
          // Never early: a fast ends at Maghrib. Never late: the time of Fajr ends at sunrise.
          // (Two calculations of the sun agree to a few seconds: 10 s is the margin.)
          const margin = Duration(seconds: 10);
          if (set != null && t.maghrib.isBefore(set.subtract(margin))) failures.add('$where maghrib ${t.maghrib} before sunset $set');
          if (rise != null && t.sunrise.isAfter(rise.add(margin))) failures.add('$where sunrise ${t.sunrise} after $rise');
          // Where twilight lasts long into the night, Fajr and Isha keep within a share of it (by design:
          // 30% of the night before sunrise, 28⅓% after sunset).
          if (rise != null && set != null) {
            final night = const Duration(days: 1) - set.difference(rise);
            final earliestFajr = rise.subtract(night * 0.3), latestIsha = set.add(night * 0.2833333333333333);
            check('fajr', t.fajr, fajr == null || fajr.isBefore(earliestFajr) ? earliestFajr : fajr, 1);
            check('isha', t.isha, isha == null || isha.isAfter(latestIsha) ? latestIsha : isha, 1);
          }
        }
      }
      // ignore: avoid_print
      print('Largest differences: ${worst.entries.map((e) => '${e.key} ${e.value.$1.toStringAsFixed(1)} min (${e.value.$2})').join('; ')}');
      expect(failures.take(10), isEmpty, reason: '${failures.length} times off');
    });

    test('far north and south: times every day, even in polar night and midnight sun', () {
      for (final c in cities.where((c) => c.lat.abs() >= 60)) {
        for (final day in daysOf(2026)) {
          final t = prayerTimesFor(day, c.lat, c.lng);
          expect(t, isNotNull, reason: '${c.name} ${Store.dayKey(day)}');
          expect(t!.maghrib.difference(t.sunrise).inMinutes, greaterThanOrEqualTo(30), reason: '${c.name} ${Store.dayKey(day)}');
        }
      }
    });

    test('no place, or a wrong one: no times, no crash', () {
      expect(prayerTimesFor(DateTime(2026, 6, 1), double.nan, 0), isNull);
      expect(prayerTimesFor(DateTime(2026, 6, 1), 0, double.nan), isNull);
      expect(prayerTimesFor(DateTime(2026, 6, 1), 91, 0), isNull);
      expect(prayerTimesFor(DateTime(2026, 6, 1), 0, 181), isNull);
      expect(lastThirdOfNightFor(DateTime(2026, 6, 1), double.nan, 0), isNull);
    });

    test('the hours of the day follow each other, and the last third of the night ends at the next Fajr', () {
      final failures = <String>[];
      for (final c in cities) {
        for (final day in [
          for (final d in daysOf(2026))
            if (d.day == 1 || d.day == 15) d,
          ...dstDays(),
        ]) {
          final t = prayerTimesFor(day, c.lat, c.lng)!;
          final tomorrow = prayerTimesFor(DateTime(day.year, day.month, day.day + 1), c.lat, c.lng)!;
          final yesterday = prayerTimesFor(DateTime(day.year, day.month, day.day - 1), c.lat, c.lng)!;
          for (var m = 0; m < 25 * 60; m += 20) {
            final now = DateTime(day.year, day.month, day.day).add(Duration(minutes: m));
            if (now.day != day.day) break; // a day with a clock change has 23 or 25 hours
            final hour = hourOf(now, t);
            final expected = now.isBefore(t.fajr) || !now.isBefore(t.isha)
                ? 'night'
                : now.isBefore(t.sunrise)
                ? 'fajr'
                : now.isBefore(t.dhuhr)
                ? 'duha'
                : now.isBefore(t.asr)
                ? null
                : now.isBefore(t.maghrib)
                ? 'asr'
                : 'maghrib';
            if (hour != expected) failures.add('${c.name} $now: $hour');
            final third = lastThirdOfNightFor(now, c.lat, c.lng);
            if (third == null) {
              failures.add('${c.name} $now: no last third');
              continue;
            }
            final (start, fajr) = third;
            // Before today's Fajr: last night's; after it: tonight's, ending at tomorrow's Fajr.
            final wantFajr = now.isBefore(t.fajr) ? t.fajr : tomorrow.fajr;
            final wantMaghrib = now.isBefore(t.fajr) ? yesterday.maghrib : t.maghrib;
            if (fajr != wantFajr) failures.add('${c.name} $now: ends ${Store.dayKey(fajr)} ${hhmm(fajr)}');
            final want = wantMaghrib.add(wantFajr.difference(wantMaghrib) * (2 / 3));
            if (minutesApart(start, want) > 1) failures.add('${c.name} $now: starts ${hhmm(start)}, not ${hhmm(want)}');
          }
        }
      }
      expect(failures.take(10), isEmpty, reason: '${failures.length} wrong');
    });

    test('the sun is highest at Dhuhr, and on the horizon at sunrise and Maghrib', () {
      for (final c in cities.where((c) => c.lat.abs() <= 60)) {
        for (final day in [DateTime(2026, 3, 20), DateTime(2026, 6, 21), DateTime(2026, 9, 23), DateTime(2026, 12, 21)]) {
          final t = prayerTimesFor(day, c.lat, c.lng)!;
          final atNoon = sunElevationAt(t.dhuhr, c.lat, c.lng);
          for (final m in [-60, -20, 20, 60]) {
            expect(sunElevationAt(t.dhuhr.add(Duration(minutes: m)), c.lat, c.lng), lessThan(atNoon + 0.05), reason: '${c.name} $day');
          }
          expect(sunElevationAt(t.sunrise, c.lat, c.lng), closeTo(-0.833, 0.6), reason: '${c.name} $day sunrise');
          expect(sunElevationAt(t.maghrib, c.lat, c.lng), closeTo(-0.833, 0.6), reason: '${c.name} $day maghrib');
        }
      }
    });

    test('the reminder after Dhuhr: 10 minutes after it, on the clock of the day', () async {
      for (final c in cities.where((c) => c.lat.abs() <= 60)) {
        SharedPreferences.setMockInitialValues({});
        final s = await Store.load(
          steps: FakeSteps(),
          reminder: FakeReminder(),
          homeWidget: FakeHomeScreenWidget(),
          location: FakeLocation(place: (c.lat, c.lng)),
          places: Places(null, []),
          gate: FakeGate(),
        );
        await s.allowLocation();
        await s.setRemindAfterDawn(true);
        for (final day in [DateTime(2026, 1, 10), DateTime(2026, 4, 10), DateTime(2026, 7, 10), DateTime(2026, 10, 10)]) {
          final dhuhr = prayerTimesFor(day, c.lat, c.lng)!.dhuhr;
          final at = s.remindAtNow(day);
          final want = (dhuhr.hour * 60 + dhuhr.minute + 10) % (24 * 60);
          expect(at, want, reason: '${c.name} $day');
        }
      }
    });
  });

  group('prayer times by method, Asr and the mosque\'s minutes', () {
    const lat = 41.0082, lng = 28.9784; // Istanbul
    final day = DateTime(2026, 6, 10);
    const sun = (id: 'sun', fajr: 18.0, isha: 17.0, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 0, 0, 0, 0]);
    PrayerMethod by(String id) => prayerMethods.firstWhere((m) => m.id == id);
    Duration apart(DateTime a, DateTime b) => a.difference(b);

    test('each method: its angles, its fixed Isha, the minutes it adds', () {
      final plain = prayerTimesFor(day, lat, lng, method: sun)!;
      final turkey = prayerTimesFor(day, lat, lng, method: by('turkey'))!;
      expect(apart(turkey.sunrise, plain.sunrise).inMinutes, inInclusiveRange(-8, -7));
      expect(apart(turkey.dhuhr, plain.dhuhr).inMinutes, 5);
      expect(apart(turkey.asr, plain.asr).inMinutes, 4);
      expect(apart(turkey.maghrib, plain.maghrib).inMinutes, 7);
      expect(turkey.fajr, plain.fajr);
      expect(apart(prayerTimesFor(day, lat, lng)!.dhuhr, plain.dhuhr).inMinutes, 1, reason: 'the Muslim World League: a minute after noon');
      final isna = prayerTimesFor(day, lat, lng, method: by('isna'))!, egypt = prayerTimesFor(day, lat, lng, method: by('egypt'))!;
      expect(isna.fajr.isAfter(plain.fajr) && egypt.fajr.isBefore(plain.fajr), isTrue, reason: '15° later, 19.5° earlier than 18°');
      expect(isna.isha.isBefore(plain.isha), isTrue);
      final makkah = prayerTimesFor(day, lat, lng, method: by('makkah'))!;
      expect(apart(makkah.isha, makkah.maghrib).inMinutes, 90);
      final ramadan = [for (var d = 0; d < 400; d++) DateTime(2026, 1, 1 + d)].firstWhere((d) => hijriDate(d).month == 9);
      final fasting = prayerTimesFor(ramadan, 21.4225, 39.8262, method: by('makkah'))!;
      expect(apart(fasting.isha, fasting.maghrib).inMinutes, 120, reason: 'Umm al-Qura: Isha later in Ramadan');
      final qatar = prayerTimesFor(ramadan, 25.29, 51.53, method: by('qatar'))!;
      expect(apart(qatar.isha, qatar.maghrib).inMinutes, 90, reason: 'Qatar: the same all year');
    });

    test('every method, both Asr, every place, every day of 2026 (Ramadan too): in order, the Hanafi Asr later; '
        'on the place\'s own clock, Fajr after the night\'s Isha', () {
      final failures = <String>[];
      for (final c in cities) {
        for (final m in prayerMethods) {
          PrayerTimes? last;
          for (final day in daysOf(2026)) {
            final at = '${c.name} ${m.id} ${Store.dayKey(day)}';
            final t = prayerTimesFor(day, c.lat, c.lng, method: m), h = prayerTimesFor(day, c.lat, c.lng, method: m, asr: 2);
            if (t == null || h == null) {
              failures.add('$at: none');
              last = null;
              continue;
            }
            for (final (name, x) in [('', t), (' Hanafi', h)]) {
              final order = [x.fajr, x.sunrise, x.dhuhr, x.asr, x.maghrib, x.isha];
              for (var i = 1; i < order.length; i++) {
                if (!order[i].isAfter(order[i - 1])) failures.add('$at$name: out of order at $i: ${order.map(hhmm).join(' ')}');
              }
            }
            if (!h.asr.isAfter(t.asr)) failures.add('$at: the Hanafi Asr ${hhmm(h.asr)} not after ${hhmm(t.asr)}');
            // (Half a world from the phone's clock, a clock-change day can hold no noon of the place, or two:
            // its times are those of the day before, or a day is left out.)
            if (isLocal(c) && last != null && !t.fajr.isAfter(last.isha)) {
              failures.add('$at: Fajr ${t.fajr} not after the night\'s Isha ${last.isha}');
            }
            last = t;
          }
        }
      }
      expect(failures.take(15), isEmpty, reason: '${failures.length} wrong');
    });

    test('Asr by the Hanafi shadow is later; the mosque\'s minutes move each prayer, sunrise stays', () {
      final standard = prayerTimesFor(day, lat, lng)!, hanafi = prayerTimesFor(day, lat, lng, asr: 2)!;
      expect(apart(hanafi.asr, standard.asr).inMinutes, inInclusiveRange(40, 90));
      expect(hanafi.dhuhr, standard.dhuhr);
      final moved = prayerTimesFor(day, lat, lng, adjust: [3, -2, 1, 2, -5])!;
      expect(
        [
          apart(moved.fajr, standard.fajr).inMinutes,
          apart(moved.dhuhr, standard.dhuhr).inMinutes,
          apart(moved.asr, standard.asr).inMinutes,
          apart(moved.maghrib, standard.maghrib).inMinutes,
          apart(moved.isha, standard.isha).inMinutes,
        ],
        [3, -2, 1, 2, -5],
      );
      expect(moved.sunrise, standard.sunrise);
    });

    test('the method of the area: by the time zone, North America by the place, else the Muslim World League', () {
      String area(String? zone, [double? lat, double? lng]) => methodForArea(zone, lat, lng).id;
      expect(area('Europe/Istanbul'), 'turkey');
      expect(area('Asia/Riyadh'), 'makkah');
      expect(area('Asia/Dubai'), 'dubai');
      expect(area('Asia/Karachi'), 'karachi');
      expect(area('Asia/Jakarta'), 'seasia');
      expect(area('Africa/Cairo'), 'egypt');
      expect(area('Africa/Casablanca'), 'egypt');
      expect(area('America/New_York', 40.71, -74.0), 'isna');
      expect(area(null, 43.65, -79.38), 'isna', reason: 'Toronto, without a time zone');
      expect(area('America/Sao_Paulo', -23.55, -46.63), 'mwl');
      expect(area('Europe/Berlin', 52.52, 13.4), 'mwl');
      expect(area('Europe/Moscow'), 'mwl');
      expect(area(null), 'mwl');
    });
  });

  group('the moon around the world', () {
    final news = [for (var k = 300; k <= 380; k++) meeusPhase(k.toDouble())]; // 2024 to 2030
    final fulls = [for (var k = 300; k <= 380; k++) meeusPhase(k + 0.5)];

    test('the reference itself: the eclipses of 2026 (new moon 12 August, full moon 3 March)', () {
      expect(news.any((t) => t.difference(DateTime.utc(2026, 8, 12, 17, 37)).inMinutes.abs() <= 15), isTrue);
      expect(fulls.any((t) => t.difference(DateTime.utc(2026, 3, 3, 11, 38)).inMinutes.abs() <= 15), isTrue);
    });

    test('new and full: dark at every new moon, full at every full moon, 2024 to 2030', () {
      for (final t in news) {
        expect(litFraction(moonPhase(t)), lessThan(0.01), reason: 'new moon $t');
        expect(moonPhase(t) < 0.03 || moonPhase(t) > 0.97, isTrue, reason: 'new moon $t: phase ${moonPhase(t)}');
      }
      for (final t in fulls) {
        expect(litFraction(moonPhase(t)), greaterThan(0.99), reason: 'full moon $t');
        expect(moonPhase(t), closeTo(0.5, 0.03), reason: 'full moon $t');
      }
    });

    test('waxing after the new moon, waning after the full: everywhere the same', () {
      for (final t in news) {
        expect(moonPhase(t.add(const Duration(days: 4))), inInclusiveRange(0.08, 0.2), reason: 'four days after $t');
      }
      for (final t in fulls) {
        expect(moonPhase(t.add(const Duration(days: 4))), inInclusiveRange(0.58, 0.7), reason: 'four days after $t');
      }
    });

    test('from every place: with the sun at new moon, opposite it at full moon', () {
      final failures = <String>[];
      for (final c in cities) {
        for (final t in [...news.take(30), ...fulls.take(30)]) {
          final moon = moonView(t, c.lat, c.lng);
          final sun = sunElevationAt(t, c.lat, c.lng);
          if (!moon.altitude.isFinite || !moon.tilt.isFinite) failures.add('${c.name} $t: not a number');
          final full = fulls.contains(t);
          // The moon is within about 5° of the ecliptic, and up to a degree lower by parallax.
          final off = full ? (moon.altitude + sun).abs() : (moon.altitude - sun).abs();
          if (off > 7.5) {
            failures.add(
              '${c.name} $t (${full ? 'full' : 'new'}): moon ${moon.altitude.toStringAsFixed(1)}°, sun ${sun.toStringAsFixed(1)}°',
            );
          }
        }
      }
      expect(failures.take(10), isEmpty, reason: '${failures.length} wrong');
    });

    test('every three hours of 2026, from every place: a height between the horizons and a direction', () {
      for (final c in cities) {
        for (var t = DateTime.utc(2026); t.year == 2026; t = t.add(const Duration(hours: 3))) {
          final v = moonView(t, c.lat, c.lng);
          expect(v.altitude.isFinite && v.altitude >= -91 && v.altitude <= 91, isTrue, reason: '${c.name} $t: ${v.altitude}');
          expect(v.tilt.isFinite, isTrue, reason: '${c.name} $t');
          final s = sunElevationAt(t, c.lat, c.lng);
          expect(s.isFinite && s >= -90 && s <= 90, isTrue, reason: '${c.name} $t: sun $s');
        }
      }
    });
  });

  group('the Qibla around the world', () {
    test('every place: the same as a vector derivation, to a hundredth of a degree and a kilometre', () {
      for (final c in cities) {
        final b = qiblaBearing(c.lat, c.lng), km = qiblaDistanceKm(c.lat, c.lng);
        expect(b.isFinite && b >= 0 && b < 360, isTrue, reason: '${c.name}: $b');
        expect(km.isFinite && km >= 0 && km <= 20040, isTrue, reason: '${c.name}: $km km');
        final (rb, rkm) = refQibla(c.lat, c.lng);
        if (c.lat.abs() < 89.9 && km > 1) {
          final diff = ((b - rb + 540) % 360) - 180;
          expect(diff.abs(), lessThan(0.01), reason: '${c.name}: $b vs $rb');
        }
        expect(km, closeTo(rkm, 1), reason: c.name);
      }
    });

    test('as published: New York 58.5°, London 119°, Jakarta 295°, Sydney 277.5°', () {
      expect(qiblaBearing(40.7128, -74.006), closeTo(58.5, 0.5));
      expect(qiblaBearing(51.5074, -0.1278), closeTo(119.0, 0.5));
      expect(qiblaBearing(-6.2088, 106.8456), closeTo(295.2, 0.5));
      expect(qiblaBearing(-33.8688, 151.2093), closeTo(277.5, 0.5));
    });

    test('at the Kaaba, at its antipode and at the poles: a number, never a crash', () {
      for (final (lat, lng) in [(21.4225, 39.8262), (-21.4225, -140.1738), (90.0, 0.0), (-90.0, 0.0), (0.0, 180.0), (0.0, -180.0)]) {
        expect(qiblaBearing(lat, lng).isFinite, isTrue, reason: '$lat, $lng');
        expect(qiblaDistanceKm(lat, lng).isFinite, isTrue, reason: '$lat, $lng');
      }
      expect(qiblaDistanceKm(21.4225, 39.8262), lessThan(0.01));
      expect(qiblaDistanceKm(-21.4225, -140.1738), closeTo(20015, 10));
    });
  });

  group('the Hijri date', () {
    test('every day from 1900 to 2100 as Calendrical Calculations has it', () {
      final failures = <String>[];
      for (var d = DateTime.utc(1900); d.year <= 2100; d = d.add(const Duration(days: 1))) {
        final app = hijriDate(d);
        final ref = refHijri(fixedFromGregorian(d.year, d.month, d.day));
        if (app != ref) failures.add('${Store.dayKey(d)}: $app, not $ref');
      }
      expect(failures.take(10), isEmpty, reason: '${failures.length} days differ');
    });

    test('it counts on by one day, months of 29 or 30 days, years of 354 or 355', () {
      var last = hijriDate(DateTime.utc(1999, 12, 31));
      var monthLength = -1000, yearLength = -1000; // the first month and year are seen only in part
      for (var d = DateTime.utc(2000); d.year <= 2060; d = d.add(const Duration(days: 1))) {
        final h = hijriDate(d);
        monthLength++;
        yearLength++;
        if (h.month != last.month) {
          expect(h.day, 1, reason: '$d');
          if (monthLength > 0) expect(monthLength - 1, anyOf(29, 30), reason: 'month before $d');
          monthLength = 1;
        } else {
          expect(h.day, last.day + 1, reason: '$d');
        }
        if (h.year != last.year) {
          expect(h.year, last.year + 1);
          expect(h.month, 1);
          if (yearLength > 0) expect(yearLength - 1, anyOf(354, 355), reason: 'year before $d');
          yearLength = 1;
        }
        last = h;
      }
    });

    test('the epoch: 1 Muharram 1 AH is 16 July 622 (Julian), 19 July 622 (Gregorian)', () {
      expect(hijriDate(DateTime.utc(622, 7, 19)), (day: 1, month: 1, year: 1));
    });

    test('the same date on every phone, whatever its time zone, from the first to the last minute of the day', () {
      for (final day in daysOf(2026)) {
        final h = hijriDate(day);
        // (The last minute of the day: in Nuuk the clocks skip from 23:00 to midnight one night a year.)
        final lastMinute = DateTime(day.year, day.month, day.day + 1).subtract(const Duration(minutes: 1));
        expect(hijriDate(lastMinute), h);
        expect(h, refHijri(fixedFromGregorian(day.year, day.month, day.day)));
      }
    });
  });

  group('steps: the days they are kept by, in this time zone', () {
    test('each day of 2026 and 2028 has its own key, one day after the last', () {
      for (final year in [2026, 2028]) {
        String? before;
        var n = 0;
        for (final day in daysOf(year)) {
          final key = Store.dayKey(day);
          if (before != null) expect(Store.gapDays(before, key), 1, reason: '$before → $key');
          expect(Store.dayKey(DateTime(day.year, day.month, day.day + 1).subtract(const Duration(minutes: 1))), key);
          before = key;
          n++;
        }
        expect(n, year == 2028 ? 366 : 365);
      }
    });

    test('the clock-change days of this zone are whole days for steps', () {
      for (final day in dstDays()) {
        final key = Store.dayKey(day);
        final next = Store.dayKey(DateTime(day.year, day.month, day.day + 1));
        final prev = Store.dayKey(DateTime(day.year, day.month, day.day - 1));
        expect(Store.gapDays(prev, key), 1, reason: '$prev → $key');
        expect(Store.gapDays(key, next), 1, reason: '$key → $next');
      }
    });

    test('the week: seven different days, today last, on every day of the year', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await Store.load(
        steps: FakeSteps(),
        homeWidget: FakeHomeScreenWidget(),
        location: FakeLocation(),
        places: Places(null, []),
        gate: FakeGate(),
      );
      s.days = {for (final (i, d) in daysOf(2026).indexed) Store.dayKey(d): i + 1};
      for (final (i, day) in daysOf(2026).indexed) {
        if (i < 6) continue;
        for (final at in [
          DateTime(day.year, day.month, day.day),
          DateTime(day.year, day.month, day.day, 12),
          DateTime(day.year, day.month, day.day + 1).subtract(const Duration(minutes: 1)),
        ]) {
          expect(s.lastWeek(at), [for (var k = i - 5; k <= i + 1; k++) k], reason: '$at');
        }
      }
    });

    test('the next reminder: today, or tomorrow at the same time, also across a clock change', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await Store.load(
        steps: FakeSteps(),
        reminder: FakeReminder(),
        homeWidget: FakeHomeScreenWidget(),
        location: FakeLocation(),
        places: Places(null, []),
        gate: FakeGate(),
      );
      await s.setReminder(on: true, at: 18 * 60);
      for (final day in daysOf(2026)) {
        final next = s.nextReminder(DateTime(day.year, day.month, day.day, 20))!;
        final want = DateTime(day.year, day.month, day.day + 1, 18);
        expect(next, want, reason: '$day');
        expect(s.nextReminder(DateTime(day.year, day.month, day.day, 9)), DateTime(day.year, day.month, day.day, 18));
      }
    });

    test('the verse of the day turns over at Maghrib, one a day, never two or none', () {
      // This zone's own places (not past 60°, where summer's Maghrib can come after midnight); without
      // one, a place whose sun keeps this phone's clock.
      final offset = DateTime(2026, 1, 15).timeZoneOffset.inMinutes / 60;
      final local = [
        for (final c in cities)
          if (isLocal(c) && c.lat.abs() <= 60) c,
      ];
      final lng = (offset * 15 + 180) % 360 - 180; // UTC+13 is 165° W, as in Samoa
      for (final c in local.isEmpty ? [(name: 'here', lat: 30.0, lng: lng, tz: '')] : local) {
        int? last;
        for (final day in daysOf(2026)) {
          final t = prayerTimesFor(day, c.lat, c.lng)!;
          final morning = dailyRotationIndex(DateTime(day.year, day.month, day.day, 0, 30), t.maghrib);
          final evening = dailyRotationIndex(t.maghrib.add(const Duration(minutes: 1)), t.maghrib);
          expect(evening, morning + 1, reason: '${c.name} $day');
          if (last != null) expect(morning, last, reason: '${c.name} $day: the night before is the same day');
          last = evening;
        }
      }
    });

    test('a walk across the clock change counts every minute of it', () {
      for (final change in dstChanges()) {
        // 40 minutes of walking at 100 a minute around the moment the clocks change.
        final start = change.subtract(const Duration(minutes: 20)).toLocal();
        final records = [for (var m = 0; m < 40; m++) (start.add(Duration(minutes: m)), start.add(Duration(minutes: m + 1)), 100)];
        final end = start.add(const Duration(minutes: 40));
        expect(walkedSteps(start, end, 4000, records), 4000, reason: 'around $change');
      }
    });
  });
}

/// The moments (UTC) this zone's clocks change in 2026.
List<DateTime> dstChanges() {
  final out = <DateTime>[];
  var t = DateTime.utc(2026);
  var offset = t.toLocal().timeZoneOffset;
  while (t.year == 2026) {
    final next = t.add(const Duration(minutes: 15));
    final o = next.toLocal().timeZoneOffset;
    if (o != offset) out.add(next);
    offset = o;
    t = next;
  }
  return out;
}

/// The days of 2026 on which this zone's clocks change.
List<DateTime> dstDays() => [for (final t in dstChanges()) DateTime(t.toLocal().year, t.toLocal().month, t.toLocal().day)];
