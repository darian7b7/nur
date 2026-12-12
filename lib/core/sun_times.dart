// The sun's day where you are: the prayer times, the sun's height at any moment and the last third of
// the night. Calculated on the phone, nothing downloaded: the sun as in Meeus, "Astronomical
// Algorithms" (the NOAA solar calculator), worked out at the moment of each prayer, good to well under
// a minute. Fajr at 18° and Isha at 17° below the horizon, Asr by the standard (Shafi'i) shadow
// length. Pure Dart; android/.../PrayerTimes.kt does the same for the widget and the alarms.

import 'dart:math';

/// One day's prayer times, in local time.
typedef PrayerTimes = ({DateTime fajr, DateTime sunrise, DateTime dhuhr, DateTime asr, DateTime maghrib, DateTime isha});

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

/// The sun's height when a shadow is its object's length plus the noon shadow (Asr, Shafi'i).
double _asrElevation(double lat, double declination) => _deg(atan(1 / (1 + tan((_rad(lat) - declination).abs()))));

/// [day]'s prayer times at [lat], [lng], or null without a usable place. Far north or south, where
/// the sun doesn't set or rise properly (or the night is under an hour), the times of the nearest
/// latitude where it does are used.
PrayerTimes? prayerTimesFor(DateTime day, double lat, double lng) {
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
  bool distinct(double lat) {
    final rise = _hourAngleMinutes(lat, -0.833, noonDeclination);
    final asr = _hourAngleMinutes(lat, _asrElevation(lat, noonDeclination), noonDeclination);
    return rise != null && asr != null && asr >= 15 && rise - 15 >= asr && 1440 - 2 * rise >= 60;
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
  final asr = when(_asrElevation(lat, noonDeclination), 1);
  if (rise == null || set == null || asr == null) return null;

  // Fajr and Isha keep within a share of the night when twilight lasts long (summer far north).
  final night = 1440 - (set - rise);
  final fajrLimit = rise - night * 0.3;
  final ishaLimit = set + night * 0.2833333333333333;
  final fajr = max(when(-18, -1) ?? fajrLimit, fajrLimit);
  final isha = min(when(-17, 1) ?? ishaLimit, ishaLimit);

  // To the minute; sunrise (the end of Fajr) rounded down and Maghrib (the end of a fast) up, so
  // neither is shown later or earlier than it is.
  DateTime at(double minutes, [int Function(double) round = _nearest]) => utcDay.add(Duration(minutes: round(minutes))).toLocal();

  return (fajr: at(fajr), sunrise: at(rise, _down), dhuhr: at(noon), asr: at(asr), maghrib: at(set, _up), isha: at(isha));
}

int _nearest(double m) => m.round();
int _down(double m) => m.floor();
int _up(double m) => m.ceil();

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

/// Without a place: the day by the clock alone, 0 at midnight and 1 at noon.
double clockBaseline(DateTime t) => (1 - cos(2 * pi * (t.hour + t.minute / 60) / 24)) / 2;
