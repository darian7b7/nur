// The moon as it really is: its phase, its height in your sky, and which way its lit side faces.
// Low-precision formulas (the main terms of the lunar theory), good to a fraction of a degree. Pure Dart.

import 'dart:math';

const _rad = pi / 180;

/// Julian day of [t] (days since noon UTC, 1 January 4713 BC).
double julianDay(DateTime t) => t.toUtc().millisecondsSinceEpoch / 86400000 + 2440587.5;

/// Local sidereal time in degrees, at longitude [lng].
double siderealDeg(double jd, double lng) {
  final d = jd - 2451545;
  final c = d / 36525;
  return (280.46061837 + 360.98564736629 * d + 0.000387933 * c * c + lng) % 360;
}

/// Where the moon is seen from ([lat], [lng]) at [t]: its altitude in degrees (with parallax: it sits
/// up to about a degree lower than from the earth's centre), and the angle of its lit side from
/// straight up, in radians (positive: turned to the left).
({double altitude, double tilt}) moonView(DateTime t, double lat, double lng) {
  final jd = julianDay(t);
  final c = (jd - 2451545) / 36525;

  // The sun: its ecliptic longitude, then right ascension and declination.
  final l0 = (280.46646 + 36000.76983 * c) * _rad;
  final m = (357.52911 + 35999.05029 * c) * _rad;
  final centre = (1.914602 - 0.004817 * c) * sin(m) + 0.019993 * sin(2 * m) + 0.000289 * sin(3 * m);
  final sunLon = l0 + centre * _rad;
  final eps = (23.439291 - 0.0130042 * c) * _rad;
  final sunRa = atan2(cos(eps) * sin(sunLon), cos(sunLon));
  final sunDec = asin(sin(eps) * sin(sunLon));

  // The moon: mean longitude, elongation, anomalies, argument of latitude; the main periodic terms.
  final lm = (218.3164477 + 481267.88123421 * c) * _rad;
  final d = (297.8501921 + 445267.1114034 * c) * _rad;
  final mm = (134.9633964 + 477198.8675055 * c) * _rad;
  final f = (93.272095 + 483202.0175233 * c) * _rad;
  final ms = (357.5291092 + 35999.0502909 * c) * _rad;
  final lon =
      lm +
      (6.289 * sin(mm) -
              1.274 * sin(mm - 2 * d) +
              0.658 * sin(2 * d) -
              0.186 * sin(ms) -
              0.059 * sin(2 * mm - 2 * d) -
              0.057 * sin(mm - 2 * d + ms) +
              0.053 * sin(mm + 2 * d)) *
          _rad;
  final latM = (5.128 * sin(f) + 0.281 * sin(mm + f) + 0.278 * sin(mm - f) + 0.173 * sin(2 * d - f)) * _rad;
  final ra = atan2(sin(lon) * cos(eps) - tan(latM) * sin(eps), cos(lon));
  final dec = asin(sin(latM) * cos(eps) + cos(latM) * sin(eps) * sin(lon));

  // The lit side's position angle (towards the sun), from celestial north.
  final dRa = sunRa - ra;
  final brightLimb = atan2(cos(sunDec) * sin(dRa), sin(sunDec) * cos(dec) - cos(sunDec) * sin(dec) * cos(dRa));

  // Where you are: hour angle, the parallactic angle (celestial north against straight up), altitude.
  final h = siderealDeg(jd, lng) * _rad - ra;
  final phi = lat * _rad;
  final parallactic = atan2(sin(h), tan(phi) * cos(dec) - sin(dec) * cos(h));
  final alt = asin(sin(phi) * sin(dec) + cos(phi) * cos(dec) * cos(h)) / _rad;
  return (altitude: alt - 0.95 * cos(alt * _rad), tilt: brightLimb - parallactic);
}

/// The moon's age as a part of its month: 0 new, 0.25 first quarter, 0.5 full, 0.75 last quarter.
double moonPhase(DateTime t) {
  final days = t.toUtc().difference(DateTime.utc(2000, 1, 1, 12)).inMilliseconds / 86400000;
  final c = days / 36525;
  final d = 297.8501921 + 445267.1114034 * c;
  final m = 357.5291092 + 35999.0502909 * c;
  final mm = 134.9633964 + 477198.8675055 * c;
  final x =
      -6.289 * sin(mm * _rad) +
      2.1 * sin(m * _rad) -
      1.274 * sin((2 * d - mm) * _rad) -
      0.658 * sin(2 * d * _rad) -
      0.214 * sin(2 * mm * _rad) -
      0.11 * sin(d * _rad);
  final phase = ((d - x) / 360) % 1;
  return phase < 0 ? phase + 1 : phase;
}

/// How much of the disc is lit at [phase] (0 to 1).
double litFraction(double phase) => (1 - cos(2 * pi * phase)) / 2;

/// How far (in moon radii) a dark disc the moon's size sits from it so that [lit] of the moon shows.
double moonShadowOffset(double lit) {
  var lo = 0.0, hi = 2.0;
  for (var i = 0; i < 40; i++) {
    final mid = (lo + hi) / 2;
    // The overlap of two unit circles [mid] apart, as a part of one circle; the rest is lit.
    final shown = 1 - (2 * acos(mid / 2) - mid / 2 * sqrt(4 - mid * mid)) / pi;
    if (lit > shown) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return (lo + hi) / 2;
}

/// The moon's light on the night (0 to 1): full moon high up is brightest; none below the horizon.
double moonlight(double phase, double? altitude) => litFraction(phase) * (altitude == null ? 1 : (altitude / 10).clamp(0.0, 1.0));

/// Dims the moon as it sets: full above the horizon, 60% from 4° below it.
double moonSetFade(double? altitude) => altitude == null ? 1 : 0.6 + 0.4 * ((altitude + 4) / 4).clamp(0.0, 1.0);
