// The sun's day where you are: the prayer times, the sun's height at any moment and the last third of
// the night. Calculated on the phone (NOAA solar formulas), nothing downloaded: Fajr at 18° and Isha
// at 17° below the horizon, Asr by the standard (Shafi'i) shadow length. Pure Dart.

import 'dart:math';

/// One day's prayer times, in local time.
typedef PrayerTimes = ({DateTime fajr, DateTime sunrise, DateTime dhuhr, DateTime asr, DateTime maghrib, DateTime isha});

/// The equation of time (minutes) and the sun's declination (radians) at [gamma], the fractional
/// year in radians.
(double, double) _solar(double gamma) {
  final eqTime = 229.18 *
      (0.000075 + 0.001868 * cos(gamma) - 0.032077 * sin(gamma) - 0.014615 * cos(2 * gamma) - 0.040849 * sin(2 * gamma));
  final declination = 0.006918 -
      0.399912 * cos(gamma) +
      0.070257 * sin(gamma) -
      0.006758 * cos(2 * gamma) +
      0.000907 * sin(2 * gamma) -
      0.002697 * cos(3 * gamma) +
      0.00148 * sin(3 * gamma);
  return (eqTime, declination);
}

int _dayOfYear(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(d.year)).inDays + 1;

double _rad(double deg) => deg * pi / 180;
double _deg(double rad) => rad * 180 / pi;

/// [day]'s prayer times at [lat], [lng], or null without a usable place. Far north or south, where
/// the sun doesn't set or rise properly, the times of the nearest latitude where they do are used.
PrayerTimes? prayerTimesFor(DateTime day, double lat, double lng) {
  if (lat.isNaN || lng.isNaN || lat.abs() > 90) return null;
  final (eqTime, declination) = _solar(2 * pi / 365 * (_dayOfYear(day) - 1));
  final noon = 720 - 4 * lng - eqTime; // minutes after midnight, UTC

  // Minutes from noon until the sun is at [elevation] degrees, or null if it never gets there.
  double? minutesFromNoonFor(double lat, double elevation) {
    final c = (sin(_rad(elevation)) - sin(_rad(lat)) * sin(declination)) / (cos(_rad(lat)) * cos(declination));
    if (c < -1 || c > 1) return null;
    return _deg(acos(c)) * 4;
  }

  // The sun's height when a shadow is its object's length plus the noon shadow.
  double asrElevationFor(double lat) => _deg(atan(1 / (1 + tan((_rad(lat) - declination).abs()))));

  // Whether sunrise, noon, Asr and sunset are each at least 15 minutes apart.
  bool distinct(double lat) {
    final rise = minutesFromNoonFor(lat, -0.833);
    final asr = minutesFromNoonFor(lat, asrElevationFor(lat));
    return rise != null && asr != null && asr >= 15 && rise - 15 >= asr;
  }

  while (!distinct(lat) && lat.abs() >= 1) {
    lat -= lat.sign;
  }
  final rise = minutesFromNoonFor(lat, -0.833);
  final asr = minutesFromNoonFor(lat, asrElevationFor(lat));
  if (rise == null || asr == null) return null;

  // Fajr and Isha keep within a share of the night when twilight never ends (summer far north).
  final night = 1440 - rise * 2;
  final fajrLimit = rise + night * 0.3;
  final fajr = min(minutesFromNoonFor(lat, -18) ?? fajrLimit, fajrLimit);
  final ishaLimit = rise + night * 0.2833333333333333;
  final isha = min(minutesFromNoonFor(lat, -17) ?? ishaLimit, ishaLimit);

  DateTime at(double minutes) =>
      DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: minutes.round())).toLocal();

  return (
    fajr: at(noon - fajr),
    sunrise: at(noon - rise),
    dhuhr: at(noon),
    asr: at(noon + asr),
    maghrib: at(noon + rise),
    isha: at(noon + isha),
  );
}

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
  final minutes = u.hour * 60 + u.minute + u.second / 60;
  final (eqTime, declination) = _solar(2 * pi / 365 * (_dayOfYear(u) - 1 + (minutes / 60 - 12) / 24));
  final hourAngle = _rad((minutes + 4 * lng + eqTime) / 4 - 180);
  final s = sin(_rad(lat)) * sin(declination) + cos(_rad(lat)) * cos(declination) * cos(hourAngle);
  return _deg(asin(s.clamp(-1.0, 1.0)));
}

/// The last third of the night [now] is in or next to: (when it starts, Fajr), or null without times.
(DateTime, DateTime)? lastThirdOfNightFor(DateTime now, double lat, double lng) {
  const day = Duration(days: 1);
  final today = prayerTimesFor(now, lat, lng);
  if (today == null) return null;
  final evening = now.isBefore(today.fajr) ? now.subtract(day) : now;
  final maghrib = prayerTimesFor(evening, lat, lng)?.maghrib;
  final fajr = prayerTimesFor(evening.add(day), lat, lng)?.fajr;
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

