// The sky as it is now where you are: night, the twilights and day follow the real sun, and the sun
// and the moon stand where they really are. The hills and the path you walked light up as you walk.
import 'dart:async';
import 'dart:math';
import 'dart:ui' show PointMode, lerpDouble;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../clock.dart';
import '../core/moon.dart';
import '../core/sun_times.dart';
import 'night_skies.dart';
import 'sign_overlay.dart';

/// The sky's colours at points of the day's progress: (progress, top, middle, bottom).
const _keys = [
  (0.0, Color(0xFF070B1E), Color(0xFF111A3A), Color(0xFF1C2550)),
  (0.3, Color(0xFF141E4A), Color(0xFF3A3570), Color(0xFF7A4E7E)),
  (0.6, Color(0xFF34508E), Color(0xFFB0708A), Color(0xFFF4A576)),
  (0.85, Color(0xFF5E9AD6), Color(0xFFA9CBEB), Color(0xFFFFD9A6)),
  (1.0, Color(0xFF7FB8EC), Color(0xFFC4E0F5), Color(0xFFFFF0D2)),
];

(Color, Color, Color) skyColors(double p) {
  final x = p.clamp(0.0, 1.0);
  for (var i = 1; i < _keys.length; i++) {
    final (p1, t1, m1, b1) = _keys[i];
    final (p0, t0, m0, b0) = _keys[i - 1];
    if (x <= p1) {
      final u = (x - p0) / (p1 - p0);
      return (Color.lerp(t0, t1, u)!, Color.lerp(m0, m1, u)!, Color.lerp(b0, b1, u)!);
    }
  }
  final (_, t, m, b) = _keys.last;
  return (t, m, b);
}

/// The sky behind text and glass: halfway between its top and the middle.
Color skyBehind(double p) {
  final (top, mid, _) = skyColors(p);
  return Color.lerp(top, mid, 0.5)!;
}

/// Text on the sky: cream at night, deep blue by day — whichever reads better on the sky behind it.
Color inkOn(double p) {
  const light = Color(0xFFFFFCF5), dark = Color(0xFF0F1630);
  final behind = skyBehind(p);
  // No blend: halfway between cream and blue is a grey that reads on nothing.
  return contrast(dark, behind) > contrast(light, behind) ? dark : light;
}

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

/// Softer text on the sky.
Color mutedOn(double p) => inkOn(p).withValues(alpha: 0.72);

/// The two lower hills: at night (no steps yet), and lit (today's goal walked).
const _middleHill = (Color(0xFF131936), Color(0xFF7DA27F)), _frontHill = (Color(0xFF0C1028), Color(0xFF5E8A66));

/// Text low on the screen, on the hills (Next light, the pocket line), for how far today's [walk] is:
/// cream while the hills are dark, deep blue once your walk has lit them, whichever reads better on
/// both lower hills. Not by the sky: a bright sky above dark hills would make it dark on dark.
Color inkOnLand(double walk) {
  const light = Color(0xFFFFFCF5), dark = Color(0xFF0F1630);
  final w = Curves.easeIn.transform(walk.clamp(0.0, 1.0));
  final hills = [
    for (final (night, lit) in [_middleHill, _frontHill]) Color.lerp(night, lit, w)!,
  ];
  double worst(Color ink) => hills.map((h) => contrast(ink, h)).reduce(min);
  return worst(dark) > worst(light) ? dark : light;
}

/// Softer text on the hills.
Color mutedOnLand(double walk) => inkOnLand(walk).withValues(alpha: 0.72);

/// Where the moon is drawn on a sky of [size]: on the side away from the title, and as high as it
/// really stands ([altitude] in degrees; without one, setting slowly as [progress] grows).
(Offset, double) moonAt(Size size, double progress, double? altitude, {bool rtl = false}) {
  final x = size.width * (rtl ? 0.2 : 0.8);
  final r = size.width * 0.055;
  if (altitude == null) return (Offset(x, size.height * (0.15 + 0.08 * progress.clamp(0.0, 1.0))), r);
  // Low over the hills when it is down (never hidden), high up at 65° and more.
  final k = (sunHeight(altitude) / sunHeight(65)).clamp(0.16, 1.0);
  return (Offset(x, size.height * (0.64 - 0.49 * k)), r);
}

/// The line of the hills.
double horizonY(Size size) => size.height * 0.64;

/// Where the sun is drawn for its [height] (0 set, 1 overhead), and its radius; null while it is down.
(Offset, double)? sunAt(Size size, double height) {
  final s = height.clamp(0.0, 1.0);
  if (s <= 0) return null;
  return (Offset(size.width * 0.5, size.height * 0.64 - s * size.height * 0.36), size.width * 0.085);
}

/// How much of the Milky Way shows: only in full night (sky [light] under 3%), and less in
/// [moonlight] (a full moon high up leaves 15% of it).
double milkyWayShown(double light, double moonlight) {
  final x = (1 - light / 0.03).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x) * (1 - 0.85 * moonlight);
}

/// The Milky Way turns with the stars: the local sidereal time (at [lng], or the time zone's
/// longitude without a place), the other way round south of the equator.
double milkyWayAngle(DateTime now, double? lng, {bool south = false}) {
  final at = lng ?? now.timeZoneOffset.inMinutes / 4;
  return (south ? -1 : 1) * siderealDeg(julianDay(now), at) * pi / 180;
}

/// The Milky Way's faint stars: where along the band (-1 to 1), how far off its middle, and their
/// size (0 to 2). Fixed, they don't twinkle.
final _bandStars = () {
  final r = Random(5);
  return [
    for (var i = 0; i < 480; i++)
      (r.nextDouble() * 2 - 1, (r.nextDouble() + r.nextDouble() + r.nextDouble() - 1.5) * 0.06, (r.nextDouble() * 3).floor().clamp(0, 2)),
  ];
}();

/// The sky. With [realTime]: the light of now (by the sun where you are, [lat] and [lng]; by the
/// time zone's without a place), and [progress] (0 to 1 of today's goal) lights the hills and the path.
/// Without: all of it follows [progress] (the welcome pages). With a place the moon shows its real
/// phase and tilt; with [realTime] also its real height (without a place, about it). Changes glide
/// slowly.
class Sky extends StatefulWidget {
  const Sky({super.key, required this.progress, this.lat, this.lng, this.realTime = false, this.night, this.child, this.builder});

  final double progress;
  final double? lat;
  final double? lng;
  final bool realTime;

  /// A night sky in place of this one (developer builds, premium: night_skies.dart). What is on it
  /// is built for a night sky (light 0).
  final NightSky? night;
  final Widget? child;

  /// Builds what is on the sky with the sky's own gliding light, so text and glass change colour
  /// together with the sky, frame by frame (never dark text on a sky that is still dark).
  final Widget Function(BuildContext context, double light)? builder;

  @override
  State<Sky> createState() => _SkyState();
}

/// Slow time for twinkling stars and drifting clouds, in turns of two minutes: one for every screen, and
/// only ever counting up, so the clouds drift on from screen to screen and never jump back.
double _skyTurns = 0;

class _SkyState extends State<Sky> with SingleTickerProviderStateMixin {
  late final _time = ValueNotifier<double>(_skyTurns);
  var _last = Duration.zero;
  late final _ticker = createTicker((elapsed) {
    _skyTurns += (elapsed - _last).inMicroseconds / 120e6;
    _last = elapsed;
    _time.value = _skyTurns;
  });

  // The sun and the moon move about a degree every four minutes: drawn again each minute.
  late final _minute = Timer.periodic(const Duration(minutes: 1), (_) {
    if (mounted && widget.realTime) setState(() {});
  });

  /// The slow clock runs only while this screen is in front: not under Qibla, Settings or a sheet,
  /// and not when the phone asks for less motion.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _runClock();
  }

  @override
  void didUpdateWidget(Sky old) {
    super.didUpdateWidget(old);
    if ((old.night == null) != (widget.night == null)) _runClock();
  }

  /// Not under a night sky either: it has its own.
  void _runClock() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final inFront = ModalRoute.isCurrentOf(context) ?? true;
    final run = !still && inFront && widget.night == null;
    if (!run && _ticker.isActive) _ticker.stop();
    if (run && !_ticker.isActive) {
      _last = Duration.zero; // on from where the sky was
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _minute.cancel();
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = Clock.now();
    final (lat, lng) = (widget.lat, widget.lng);
    final view = lat != null && lng != null ? moonView(now, lat, lng) : null;
    // Without a place the sun and the moon still rise and set at about their hours (see
    // placelessAltitude), moving on each minute: in between the sky has nothing new to glide to.
    final minute = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final altitude = !widget.realTime ? null : view?.altitude ?? placelessAltitude(moonView(minute, 0, zoneMeridian(minute)).altitude);
    final moon = (phase: moonPhase(now), tilt: view?.tilt, altitude: altitude);
    if (widget.night case final night?) {
      // The same moon as on Nūr's own sky: where it stands, its phase and its tilt.
      // And the walk, for the skies that light up as you walk: gliding there, as on Nūr's own sky.
      return TweenAnimationBuilder<double>(
        tween: Tween(end: widget.progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 2600),
        curve: Curves.easeInOutCubic,
        builder: (context, walk, child) =>
            NightSkyView(sky: night, moon: moon, rtl: Directionality.of(context) == TextDirection.rtl, walk: walk, child: child),
        child: widget.builder?.call(context, 0) ?? widget.child,
      );
    }
    final milkyWay = milkyWayAngle(now, lng, south: lat != null && lat < 0);
    // The sky's light and the sun's height: from the real sun, the time zone's (without a place), or
    // the walk.
    double real(double Function(double altitude) f) {
      if (!widget.realTime) return widget.progress;
      if (lat == null || lng == null) return f(placelessAltitude(sunElevationAt(minute, 0, zoneMeridian(minute))));
      return f(sunElevationAt(now, lat, lng));
    }

    return TweenAnimationBuilder<_Glide>(
      // Without the real sun (the welcome pages) it rises slowly with the pages: at first just over the
      // hills, below the words, also on a small phone with large text.
      tween: _GlideTween(
        end: (
          light: real(daylightFloor),
          sun: widget.realTime ? real(sunHeight) : widget.progress * widget.progress,
          walk: widget.progress,
        ),
      ),
      duration: const Duration(milliseconds: 2600),
      curve: Curves.easeInOutCubic,
      builder: (context, g, child) {
        // Each layer is drawn on its own: only the twinkling lights and the walker follow the clock;
        // the sky and the hills are drawn again only when they change.
        Widget layer(SkyLayer l) => RepaintBoundary(
          child: CustomPaint(
            painter: SkyPainter(
              layers: [l],
              progress: g.walk,
              light: g.light,
              sun: g.sun,
              time: _time,
              rtl: Directionality.of(context) == TextDirection.rtl,
              moon: moon,
              milkyWay: milkyWay,
            ),
          ),
        );
        final sky = Stack(
          fit: StackFit.expand,
          children: [for (final l in SkyLayer.values) layer(l), widget.builder?.call(context, g.light) ?? child ?? const SizedBox.shrink()],
        );
        if (!widget.realTime) return sky;
        // Hold the moon, the sun, the hills or the sky: its sign.
        return SignGestureLayer(
          light: g.light,
          sun: g.sun,
          moonAltitude: moon.altitude,
          maghrib: lat == null || lng == null ? null : prayerTimesFor(now, lat, lng)?.maghrib,
          child: sky,
        );
      },
      child: widget.child,
    );
  }
}

typedef _Glide = ({double light, double sun, double walk});

class _GlideTween extends Tween<_Glide> {
  _GlideTween({super.end});

  @override
  _Glide lerp(double t) {
    final a = begin ?? end!, b = end!;
    return (light: lerpDouble(a.light, b.light, t)!, sun: lerpDouble(a.sun, b.sun, t)!, walk: lerpDouble(a.walk, b.walk, t)!);
  }
}

typedef MoonState = ({double phase, double? tilt, double? altitude});

/// The sky's layers, back to front: the sky (its colour, the Milky Way, the moon), the lights (stars,
/// sun, clouds), the land (the hills), and the walker (the path and you on it).
enum SkyLayer { sky, lights, land, walker }

class SkyPainter extends CustomPainter {
  SkyPainter({
    required this.progress,
    required this.light,
    required this.sun,
    required this.time,
    this.rtl = false,
    required this.moon,
    this.milkyWay = 0,
    this.layers = SkyLayer.values,
  }) : super(repaint: layers.contains(SkyLayer.lights) || layers.contains(SkyLayer.walker) ? time : null);

  /// Which layers this painter draws (all of them by default).
  final List<SkyLayer> layers;

  /// How far today's walk is (the hills and the path), how light the sky is, how high the sun is.
  final double progress;
  final double light;
  final double sun;
  final ValueListenable<double> time;

  /// Right to left (Arabic): the title is on the right, so the moon hangs on the left.
  final bool rtl;

  /// The moon's phase, tilt and altitude (now: the moon of this moment).
  final MoonState moon;

  /// How far the Milky Way has turned (radians).
  final double milkyWay;

  static final _stars = () {
    final r = Random(11);
    return [
      for (var i = 0; i < 90; i++)
        (r.nextDouble(), pow(r.nextDouble(), 1.4).toDouble() * 0.62, 0.5 + r.nextDouble() * 1.3, r.nextDouble() * 2 * pi),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = progress.clamp(0.0, 1.2); // the walk: hills and path
    final l = light.clamp(0.0, 1.0); // the sky: stars, clouds, the moon's paleness
    final t = time.value * 2 * pi; // one slow turn every two minutes
    final horizon = horizonY(size);
    final (top, mid, bottom) = skyColors(l);
    final m = moon;
    final (moonCentre, moonR) = moonAt(size, l, m.altitude, rtl: rtl);

    if (layers.contains(SkyLayer.sky)) {
      // The sky.
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, mid, bottom],
            stops: const [0, 0.5, 1],
          ).createShader(Offset.zero & size),
      );

      // The Milky Way, behind the stars: in full night, fainter in moonlight.
      final shown = milkyWayShown(l, moonlight(m.phase, m.altitude));
      if (shown > 0) _paintMilkyWay(canvas, size, shown, (moonCentre, moonR));

      paintMoon(canvas, moonCentre, moonR, l, m);
    }

    if (layers.contains(SkyLayer.lights)) {
      // Stars, fading as the light comes (none in front of the moon).
      final starAlpha = (1 - l / 0.55).clamp(0.0, 1.0);
      if (starAlpha > 0) {
        final paint = Paint();
        for (final (x, y, r, phase) in _stars) {
          if ((Offset(x * w, y * h) - moonCentre).distance <= moonR) continue;
          final twinkle = 0.55 + 0.45 * sin(t * 6 + phase);
          paint.color = Colors.white.withValues(alpha: starAlpha * twinkle * 0.9);
          canvas.drawCircle(Offset(x * w, y * h), r, paint);
        }
      }

      // The sun, as high as it really is: orange low over the hills, cream once it is up.
      if (sunAt(size, sun) case (final c, final r)) {
        final warm = Color.lerp(const Color(0xFFFF9A5A), const Color(0xFFFFF4DA), (sun * 4).clamp(0.0, 1.0))!;
        final glow = r * (5 + 1.2 * sin(t * 2));
        canvas.drawCircle(
          c,
          glow,
          Paint()
            ..shader = RadialGradient(
              colors: [warm.withValues(alpha: 0.55), warm.withValues(alpha: 0.12), Colors.transparent],
              stops: const [0, 0.35, 1],
            ).createShader(Rect.fromCircle(center: c, radius: glow)),
        );
        canvas.drawCircle(c, r, Paint()..color = Color.lerp(warm, Colors.white, 0.35)!);
      }

      // Clouds, drifting slowly once it is light.
      final cloudAlpha = ((l - 0.45) / 0.4).clamp(0.0, 1.0);
      if (cloudAlpha > 0) {
        final paint = Paint()..color = Colors.white.withValues(alpha: 0.32 * cloudAlpha);
        for (final (y, s, speed) in const [(0.40, 0.8, 1.0), (0.47, 0.6, 0.6), (0.05, 0.5, 1.4)]) {
          // above and below the words, never over them
          final x = ((time.value * speed + y * 3) % 1.3 - 0.15) * w;
          _cloud(canvas, Offset(x, h * y), w * 0.12 * s, paint);
        }
      }
    }

    if (layers.contains(SkyLayer.land)) {
      // Hills: three layers, darker at night, green-gold by day.
      Color hill(Color night, Color day) => Color.lerp(night, day, Curves.easeIn.transform(p.clamp(0.0, 1.0)))!;
      _hill(canvas, size, horizon - h * 0.02, 0.035, 1.3, 0.7, hill(const Color(0xFF1A2147), const Color(0xFF9DB89A)));
      _hill(canvas, size, horizon + h * 0.05, 0.03, 2.1, 2.2, hill(_middleHill.$1, _middleHill.$2));
      final front = hill(_frontHill.$1, _frontHill.$2);
      _hill(canvas, size, horizon + h * 0.13, 0.025, 1.6, 4.0, front);
    }

    if (!layers.contains(SkyLayer.walker)) return;

    // The path: from your feet to the horizon. The walked part glows.
    final path = Path()
      ..moveTo(w * 0.5, h * 1.02)
      ..cubicTo(w * 0.15, h * 0.92, w * 0.85, h * 0.80, w * 0.46, horizon + h * 0.02);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      path,
      Paint()
        ..color = Color.lerp(const Color(0xFF2A3263), const Color(0xFFE9DDBF), p.clamp(0.0, 1.0))!.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..strokeCap = StrokeCap.round,
    );
    final walked = metric.extractPath(0, metric.length * p.clamp(0.0, 1.0));
    canvas.drawPath(
      walked,
      Paint()
        ..color = const Color(0xFFFFD27A).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.05
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      walked,
      Paint()
        ..color = const Color(0xFFFFE3A3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.012
        ..strokeCap = StrokeCap.round,
    );
    // You, where you are on the path.
    final at = metric.getTangentForOffset(metric.length * p.clamp(0.002, 1.0))!.position;
    canvas.drawCircle(at, w * 0.03 * (1 + 0.15 * sin(t * 4)), Paint()..color = const Color(0xFFFFE3A3).withValues(alpha: 0.35));
    canvas.drawCircle(at, w * 0.012, Paint()..color = const Color(0xFFFFF6DE));
  }

  /// A band of tiny stars across the sky, turned by [milkyWay], never over the moon.
  void _paintMilkyWay(Canvas canvas, Size size, double shown, (Offset, double) moon) {
    final (mc, mr) = moon;
    canvas
      ..save()
      ..clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(Offset.zero & size),
          Path()..addOval(Rect.fromCenter(center: mc, width: mr * 2, height: mr * 2)),
        ),
      );
    final c = Offset(size.width / 2, size.height * 0.3);
    final along = Offset(cos(milkyWay), sin(milkyWay)) * (size.longestSide * 0.6);
    final across = Offset(-sin(milkyWay), cos(milkyWay)) * size.height;
    final paint = Paint()
      ..color = const Color(0xFFE1E6FF).withValues(alpha: shown * 0.28)
      ..strokeCap = StrokeCap.round;
    const widths = [0.6, 1.0, 1.4];
    for (var k = 0; k < widths.length; k++) {
      final points = [
        for (final (u, off, s) in _bandStars)
          if (s == k) c + along * u + across * off,
      ];
      canvas.drawPoints(PointMode.points, points, paint..strokeWidth = widths[k]);
    }
    canvas.restore();
  }

  void _hill(Canvas canvas, Size size, double y, double amp, double freq, double phase, Color color) {
    final w = size.width, h = size.height;
    final path = Path()..moveTo(0, h);
    // Every 6 points, and the last one on the right edge itself: the hill reaches it (not cut short).
    for (var x = 0.0; ; x = min(x + 6, w)) {
      path.lineTo(x, y - h * amp * (sin(x / w * pi * freq + phase) + 0.4 * sin(x / w * pi * freq * 2.7 + phase * 1.7)));
      if (x >= w) break;
    }
    path
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _cloud(Canvas canvas, Offset c, double r, Paint paint) {
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: r * 3.2, height: r * 0.9), Radius.circular(r)), paint);
    canvas.drawCircle(c + Offset(-r * 0.5, -r * 0.3), r * 0.6, paint);
    canvas.drawCircle(c + Offset(r * 0.35, -r * 0.45), r * 0.75, paint);
  }

  @override
  bool shouldRepaint(SkyPainter old) =>
      old.progress != progress || old.milkyWay != milkyWay || old.light != light || old.sun != sun || old.rtl != rtl || old.moon != moon;
}

/// The moon: its dark part faint (3%), its lit part as it really is: the disc without a dark disc
/// moved off it just so far that the right part shows, on the side the sun lights. Also on the night
/// skies, in their own [color].
void paintMoon(Canvas canvas, Offset c, double r, double p, MoonState moon, {Color color = const Color(0xFFFFF4D6)}) {
  final alpha = (1 - p) * 0.84 * (1 - p) + 0.16; // pale by day
  final a = alpha * moonSetFade(moon.altitude);
  canvas
    ..drawCircle(c, r, Paint()..color = color.withValues(alpha: a * 0.03))
    ..save()
    ..clipPath(moonLitPath(c, r, moon))
    ..drawCircle(c, r, Paint()..color = color.withValues(alpha: a))
    ..restore();
}

/// The moon's lit part.
Path moonLitPath(Offset c, double r, MoonState moon) {
  final lit = litFraction(moon.phase);
  final d = r * moonShadowOffset(lit);
  final tilt = moon.tilt;
  // Without a place: waxing lit on the right, waning on the left.
  final shadow = tilt != null ? c + Offset(d * sin(tilt), d * cos(tilt)) : c + Offset(d * (moon.phase < 0.5 ? -1 : 1), -r * 0.18 * lit);
  return Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCenter(center: c, width: r * 2, height: r * 2)),
    Path()..addOval(Rect.fromCenter(center: shadow, width: r * 2, height: r * 2)),
  );
}
