// The sun's day where you are: the prayer times, the sun's height at any moment and the last third of
// the night. Calculated on the phone, nothing downloaded: the sun as in Meeus, "Astronomical
// Algorithms" (the NOAA solar calculator), worked out at the moment of each prayer, good to well under
// a minute. Fajr and Isha by the method chosen (the sun's depth below the horizon, or Isha a fixed time
// after Maghrib, and the minutes some authorities add), Asr by the shadow chosen, and the user's own
// minutes. Pure Dart; android/.../PrayerTimes.kt does the same for the widget and the alarms.

import 'dart:math';

import 'hijri.dart';

/// One day's prayer times, in local time.
typedef PrayerTimes = ({DateTime fajr, DateTime sunrise, DateTime dhuhr, DateTime asr, DateTime maghrib, DateTime isha});

/// How a timetable is worked out: Fajr and Isha when the sun is [fajr] and [isha] degrees below the
/// horizon, or Isha [ishaAfter] minutes after Maghrib ([ramadanIshaAfter] in Ramadan, 0: the same);
/// and the minutes the authority adds to Fajr, sunrise, Dhuhr, Asr, Maghrib and Isha ([shift]).
typedef PrayerMethod = ({String id, double fajr, double isha, int ishaAfter, int ramadanIshaAfter, List<int> shift});

/// The methods to choose from, as the authorities (and the open-source Adhan library) define them.
const prayerMethods = <PrayerMethod>[
  (id: 'mwl', fajr: 18, isha: 17, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 1, 0, 0, 0]),
  (id: 'isna', fajr: 15, isha: 15, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 1, 0, 0, 0]),
  (id: 'egypt', fajr: 19.5, isha: 17.5, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 1, 0, 0, 0]),
  (id: 'makkah', fajr: 18.5, isha: 0, ishaAfter: 90, ramadanIshaAfter: 120, shift: [0, 0, 0, 0, 0, 0]),
  (id: 'karachi', fajr: 18, isha: 18, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 1, 0, 0, 0]),
  (id: 'turkey', fajr: 18, isha: 17, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, -7, 5, 4, 7, 0]),
  (id: 'dubai', fajr: 18.2, isha: 18.2, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, -3, 3, 3, 3, 0]),
  (id: 'qatar', fajr: 18, isha: 0, ishaAfter: 90, ramadanIshaAfter: 0, shift: [0, 0, 0, 0, 0, 0]),
  (id: 'kuwait', fajr: 18, isha: 17.5, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 0, 0, 0, 0]),
  (id: 'seasia', fajr: 20, isha: 18, ishaAfter: 0, ramadanIshaAfter: 0, shift: [0, 0, 1, 0, 0, 0]),
];

/// The Muslim World League's: where no other is chosen, and for the sky (its Maghrib is sunset).
final PrayerMethod mwl = prayerMethods.first;

/// The method most mosques use where the phone is: by its time zone ("Europe/Istanbul"), and in North
/// America by the place. Otherwise the Muslim World League's.
PrayerMethod methodForArea(String? zone, double? lat, double? lng) {
  String? id;
  if (zone != null) {
    id = switch (zone) {
      'Asia/Riyadh' || 'Asia/Aden' || 'Asia/Bahrain' || 'Asia/Muscat' => 'makkah',
      'Asia/Dubai' => 'dubai',
      'Asia/Qatar' => 'qatar',
      'Asia/Kuwait' => 'kuwait',
      'Europe/Istanbul' || 'Asia/Istanbul' => 'turkey',
      'Asia/Karachi' || 'Asia/Kolkata' || 'Asia/Calcutta' || 'Asia/Dhaka' || 'Asia/Kabul' => 'karachi',
      'Asia/Damascus' || 'Asia/Beirut' => 'egypt',
      'Asia/Jakarta' || 'Asia/Pontianak' || 'Asia/Makassar' || 'Asia/Jayapura' => 'seasia',
      'Asia/Kuala_Lumpur' || 'Asia/Kuching' || 'Asia/Singapore' || 'Asia/Brunei' => 'seasia',
      _ when zone.startsWith('Africa/') => 'egypt',
      _ => null,
    };
  }
  if (id == null && lat != null && lng != null && lat > 24 && lng < -50 && lng > -170) id = 'isna';
  return prayerMethods.firstWhere((m) => m.id == id, orElse: () => mwl);
}

double _rad(double deg) => deg * pi / 180;
double _deg(double rad) => rad * 180 / pi;

/// The sun's declination (radians) and the equation of time (minutes) at [t].
(double, double) sunAt(DateTime t) {
  final c = (t.toUtc().millisecondsSinceEpoch / 86400000 + 2440587.5 - 2451545) / 36525; // Julian centuries
  final l0 = (280.46646 + c * (36000.76983 + c * 0.0003032)) % 360;
  final m = 357.52911 + c * (35999.05029 - 0.0001537 * c);
  final e = 0.016708634 - c * (0.000042037 + 0.0000001267 * c);
  final centre =
      sin(_rad(m)) * (1.914602 - c * (0.004817 + 0.000014 * c)) +
      sin(_rad(2 * m)) * (0.019993 - 0.000101 * c) +
      sin(_rad(3 * m)) * 0.000289;
  final omega = 125.04 - 1934.136 * c;
  final lambda = l0 + centre - 0.00569 - 0.00478 * sin(_rad(omega));
  final obliquity = 23 + (26 + (21.448 - c * (46.815 + c * (0.00059 - c * 0.001813))) / 60) / 60 + 0.00256 * cos(_rad(omega));
  final declination = asin(sin(_rad(obliquity)) * sin(_rad(lambda)));
  final y = pow(tan(_rad(obliquity) / 2), 2).toDouble();
  final eqTime =
      4 *
      _deg(
        y * sin(_rad(2 * l0)) -
            2 * e * sin(_rad(m)) +
            4 * e * y * sin(_rad(m)) * cos(_rad(2 * l0)) -
            0.5 * y * y * sin(_rad(4 * l0)) -
            1.25 * e * e * sin(_rad(2 * m)),
      );
  return (declination, eqTime);
}

/// The UTC day whose noon at [lng] falls on [day]'s date on this phone. Mostly the same date; where
/// the clocks run far from the sun (Samoa, Tonga, Kiribati at UTC+14, the Chatham Islands), the day
/// before or after, so that "today" is never tomorrow's times.
DateTime solarDayFor(DateTime day, double lng) {
  final utcDay = DateTime.utc(day.year, day.month, day.day);
  final roughNoon = utcDay.add(Duration(minutes: (720 - 4 * lng).round()));
  final localNoon = DateTime(day.year, day.month, day.day, 12);
  final days = (localNoon.difference(roughNoon).inMinutes / 1440).round();
  return utcDay.add(Duration(days: days));
}

/// Minutes from noon until the sun is at [elevation] degrees at [lat] with the sun at [declination]
/// (radians), or null if it never gets there.
double? _hourAngleMinutes(double lat, double elevation, double declination) {
  final c = (sin(_rad(elevation)) - sin(_rad(lat)) * sin(declination)) / (cos(_rad(lat)) * cos(declination));
  if (c.isNaN || c < -1 || c > 1) return null;
  return _deg(acos(c)) * 4;
}

/// The sun's height when a shadow is [shadow] times its object's length plus the noon shadow (Asr: 1
/// for the Shafi'i, Maliki and Hanbali schools, 2 for the Hanafi).
double _asrElevation(double lat, double declination, int shadow) => _deg(atan(1 / (shadow + tan((_rad(lat) - declination).abs()))));

/// [day]'s prayer times at [lat], [lng] by [method], Asr at [asr] shadows, and [adjust] minutes added
/// to Fajr, Dhuhr, Asr, Maghrib and Isha; or null without a usable place. Far north or south, where
/// the sun doesn't set or rise properly (or the night is under an hour), the times of the nearest
/// latitude where it does are used.
PrayerTimes? prayerTimesFor(
  DateTime day,
  double lat,
  double lng, {
  PrayerMethod? method,
  int asr = 1,
  List<int> adjust = const [0, 0, 0, 0, 0],
}) {
  final by = method ?? mwl;
  if (lat.isNaN || lng.isNaN || lat.abs() > 90 || lng.abs() > 180) return null;
  final utcDay = solarDayFor(day, lng);
  DateTime moment(double minutes) => utcDay.add(Duration(milliseconds: (minutes * 60000).round()));

  // Noon (minutes after [utcDay]'s midnight, UTC), with the equation of time at noon itself.
  var noon = 720 - 4 * lng;
  for (var i = 0; i < 2; i++) {
    noon = 720 - 4 * lng - sunAt(moment(noon)).$2;
  }
  final noonDeclination = sunAt(moment(noon)).$1;

  // Whether sunrise, noon, Asr and sunset are each at least 15 minutes apart, with an hour of night.
  // Asr by either shadow: the latitude used, and so every other time, is the same whichever is chosen.
  bool distinct(double lat) {
    final rise = _hourAngleMinutes(lat, -0.833, noonDeclination);
    if (rise == null || 1440 - 2 * rise < 60) return false;
    for (final shadow in const [1, 2]) {
      final afternoon = _hourAngleMinutes(lat, _asrElevation(lat, noonDeclination, shadow), noonDeclination);
      if (afternoon == null || afternoon < 15 || rise - 15 < afternoon) return false;
    }
    return true;
  }

  while (!distinct(lat) && lat.abs() >= 1) {
    lat -= lat.sign;
  }
  if (!distinct(lat)) return null;

  // When the sun is at [elevation] before ([side] -1) or after (+1) noon: the sun's place worked out
  // again at that moment, as it moves through the day. Null if it doesn't get there.
  double? when(double elevation, int side) {
    var m = noon;
    for (var i = 0; i < 3; i++) {
      final (declination, eqTime) = sunAt(moment(m));
      final h = _hourAngleMinutes(lat, elevation, declination);
      if (h == null) return i == 0 ? null : m; // at the edge of the day: keep the last good answer
      m = 720 - 4 * lng - eqTime + side * h;
    }
    return m;
  }

  final rise = when(-0.833, -1), set = when(-0.833, 1);
  final afternoon = when(_asrElevation(lat, noonDeclination, asr), 1);
  if (rise == null || set == null || afternoon == null) return null;

  // Fajr and Isha keep within a share of the night when twilight lasts long (summer far north).
  final night = 1440 - (set - rise);
  final fajrLimit = rise - night * 0.3;
  final ishaLimit = set + night * 0.2833333333333333;
  final shift = by.shift;
  final fajr = max(when(-by.fajr, -1) ?? fajrLimit, fajrLimit);
  final maghrib = (set + shift[4]).ceilToDouble(); // the end of a fast: never shown early
  // Isha a fixed time after Maghrib (longer in Ramadan where the method says so), or by the angle.
  final after = by.ramadanIshaAfter > 0 && hijriDate(day).month == 9 ? by.ramadanIshaAfter : by.ishaAfter;
  final isha = after > 0 ? min(maghrib + after, ishaLimit) : min(when(-by.isha, 1) ?? ishaLimit, ishaLimit);

  // To the minute; sunrise (the end of Fajr) rounded down and Maghrib up, so neither is shown later or
  // earlier than it is.
  DateTime at(double minutes, [int Function(double) round = _nearest]) => utcDay.add(Duration(minutes: round(minutes))).toLocal();

  return (
    fajr: at(fajr + shift[0] + adjust[0]),
    sunrise: at(rise + shift[1], _down),
    dhuhr: at(noon + shift[2] + adjust[1]),
    asr: at(afternoon + shift[3] + adjust[2]),
    maghrib: at(maghrib + adjust[3]),
    isha: at(isha + shift[5] + adjust[4]),
  );
}

int _nearest(double m) => m.round();
int _down(double m) => m.floor();

/// "06:05".
String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// The part of the day [now] is in, for the light of the hour: fajr, duha, asr, maghrib or night
/// (null between Dhuhr and Asr).
String? hourOf(DateTime now, PrayerTimes t) {
  if (now.isBefore(t.fajr) || !now.isBefore(t.isha)) return 'night';
  if (now.isBefore(t.sunrise)) return 'fajr';
  if (now.isBefore(t.dhuhr)) return 'duha';
  if (now.isBefore(t.asr)) return null;
  if (now.isBefore(t.maghrib)) return 'asr';
  return 'maghrib';
}

/// The sun's height above the horizon at [t], in degrees (negative below it).
double sunElevationAt(DateTime t, double lat, double lng) {
  final u = t.toUtc();
  final minutes = u.hour * 60 + u.minute + u.second / 60 + u.millisecond / 60000;
  final (declination, eqTime) = sunAt(u);
  final hourAngle = _rad((minutes + 4 * lng + eqTime) / 4 - 180);
  final s = sin(_rad(lat)) * sin(declination) + cos(_rad(lat)) * cos(declination) * cos(hourAngle);
  return _deg(asin(s.clamp(-1.0, 1.0)));
}

/// The last third of the night [now] is in or next to: (when it starts, Fajr), or null without times.
(DateTime, DateTime)? lastThirdOfNightFor(DateTime now, double lat, double lng) {
  final today = prayerTimesFor(now, lat, lng);
  if (today == null) return null;
  // Calendar days, not 24 hours: a day with a clock change is 23 or 25 hours long.
  final evening = DateTime(now.year, now.month, now.day - (now.isBefore(today.fajr) ? 1 : 0));
  final maghrib = prayerTimesFor(evening, lat, lng)?.maghrib;
  final fajr = prayerTimesFor(DateTime(evening.year, evening.month, evening.day + 1), lat, lng)?.fajr;
  if (maghrib == null || fajr == null) return null;
  return (maghrib.add(fajr.difference(maghrib) * (2 / 3)), fajr);
}

/// How high something at [altitude] degrees stands, 0 (set) to 1 (overhead): the sine of its height
/// over the horizon line (-0.833°, where it touches it).
double sunHeight(double altitude) => altitude <= -0.833 ? 0 : sin(min(altitude + 0.833, 90) * pi / 180);

/// How light the sky is (0 night, 1 day) with the sun at [altitude] degrees: dark below -18°, through
/// the twilights, full day from 10° up.
double daylightFloor(double altitude) {
  const points = [(-18.0, 0.0), (-12.0, 0.03), (-9.0, 0.1), (-6.0, 0.24), (-4.0, 0.38), (-0.833, 0.62), (4.0, 0.85), (10.0, 1.0)];
  if (altitude <= points.first.$1) return 0;
  for (var i = 1; i < points.length; i++) {
    final (a1, v1) = points[i];
    if (altitude <= a1) {
      final (a0, v0) = points[i - 1];
      return v0 + (v1 - v0) * (altitude - a0) / (a1 - a0);
    }
  }
  return 1;
}

/// Without a place: the middle of the phone's time zone, in degrees east, by its standard time (summer
/// time left out: Berlin's +1 is 15°).
double zoneMeridian(DateTime t) {
  final (january, july) = (DateTime(t.year).timeZoneOffset, DateTime(t.year, 7).timeZoneOffset);
  return (january < july ? january : july).inMinutes / 4;
}

/// Without a place, how high the sun or the moon stands, from its [altitude] seen from the equator at
/// [zoneMeridian]: as at 40°, the same for north and south and all year. The sun rises at about 6 by
/// the time zone's standard time, stands 50° high at noon and sets at about 18; at night it is below
/// the hills. For the sky only, never for the prayer times.
double placelessAltitude(double altitude) => asin(cos(40 * pi / 180) * sin(altitude * pi / 180)) * 180 / pi;
