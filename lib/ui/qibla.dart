// The Qibla: an arrow that points to the Kaaba as you turn, from the compass and the place kept. The
// button at the top reads the place again (after travelling). When the compass can't be trusted
// (Android rates it low, or something near bends the field), how to put it right, until it is.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/qibla.dart';
import '../qibla_sensor.dart';
import '../store.dart';
import 'location_access.dart';
import 'theme.dart';
import 'words.dart';

void openQibla(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => QiblaScreen(sensor: PhoneQiblaSensor())));

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, required this.sensor});

  final QiblaSensor sensor;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> with WidgetsBindingObserver {
  StreamSubscription<double?>? _sub;
  StreamSubscription<({int accuracy, double microtesla, double? dip})>? _fieldSub;
  Timer? _noSensorTimer, _readyTimer;

  /// Degrees from magnetic north, smoothed; and the declination where you are.
  double? _heading;
  double _declination = 0;
  bool _declinationReady = false;
  bool _noSensor = false;
  double? _lat, _lng;

  /// Android's rating of the magnetometer (0 unreliable … 3 high; null until known), the field it
  /// measures (µT and dip in degrees, smoothed) and Earth's field here.
  int? _accuracy;
  double? _strength, _dip;
  ({double microtesla, double dip})? _earth;

  /// Readings in a row (five a second) with the field far from Earth's here.
  int _disturbedFor = 0;

  /// The hint opened by hand; and the compass just put right (said for a moment).
  bool _asked = false, _ready = false;

  /// Facing the Qibla: within 3°. A light tap on turning into line, and again only after turning away
  /// (past 8°), so a hand that trembles at the edge doesn't tap twice.
  bool _facing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = StoreScope.of(context);
    final (lat, lng) = (store.lat, store.lng);
    if (lat != null && lng != null && (lat != _lat || lng != _lng)) {
      _lat = lat;
      _lng = lng;
      _declinationReady = false;
      widget.sensor.declinationAt(lat, lng).then((d) {
        if (mounted) {
          setState(() {
            _declination = d;
            _declinationReady = true;
          });
        }
      });
      widget.sensor.fieldAt(lat, lng).then((f) {
        if (mounted) setState(() => _earth = f);
      });
    }
    _listen();
    // No reading within 3 seconds: this phone has no compass.
    _noSensorTimer ??= Timer(const Duration(seconds: 3), () {
      if (mounted && _heading == null) setState(() => _noSensor = true);
    });
  }

  /// Android rates the compass low.
  bool get _uncalibrated => _accuracy != null && _accuracy! <= 1;

  /// Something near bends the field (steel in walls and floors, a car, a magnetic case): said after 2
  /// seconds of it, so walking past a steel door doesn't make it flicker.
  bool get _disturbed => _disturbedFor >= 10;

  /// The field measured now is far from Earth's here: in strength, or in its dip (steel can bend its
  /// direction and leave its strength).
  bool get _farFromEarth {
    final (measured, dip, earth) = (_strength, _dip, _earth);
    if (measured == null || earth == null) return false;
    return measured < earth.microtesla * 0.6 || measured > earth.microtesla * 1.5 || (dip != null && (dip - earth.dip).abs() > 12);
  }

  bool get _off => _uncalibrated || _disturbed;

  void _onField(({int accuracy, double microtesla, double? dip}) f) {
    final wasOff = _off;
    double smooth(double? was, double now) => was == null ? now : was + (now - was) * 0.3;
    setState(() {
      _accuracy = f.accuracy;
      _strength = smooth(_strength, f.microtesla);
      if (f.dip != null) _dip = smooth(_dip, f.dip!);
      _disturbedFor = _farFromEarth ? _disturbedFor + 1 : 0;
    });
    if (wasOff && !_off) {
      // Put right: the hint goes, and says so for a moment.
      _readyTimer?.cancel();
      setState(() {
        _ready = true;
        _asked = false;
      });
      _readyTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _ready = false);
      });
    }
  }

  void _listen() {
    _fieldSub ??= widget.sensor.field.listen(_onField);
    _sub ??= widget.sensor.heading.listen((h) {
      _noSensorTimer?.cancel();
      if (h == null) return;
      setState(() => _heading = _heading == null ? h : _lowPass(_heading!, h));
      _tapWhenFacing();
    });
  }

  void _tapWhenFacing() {
    final (lat, lng, heading) = (_lat, _lng, _heading);
    if (lat == null || lng == null || heading == null || !_declinationReady || _off) return;
    var off = (qiblaBearing(lat, lng) - heading - _declination) % 360;
    if (off > 180) off = 360 - off; // degrees away, either way round
    if (!_facing && off <= 3) HapticFeedback.lightImpact();
    _facing = off <= 3 || (_facing && off < 8);
  }

  /// A quarter of the way to [next], the short way round: a steady arrow.
  double _lowPass(double prev, double next) {
    var d = next - prev;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    return (prev + d * 0.25) % 360;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _sub?.cancel();
      _fieldSub?.cancel();
      _sub = null;
      _fieldSub = null;
    } else if (state == AppLifecycleState.resumed) {
      _listen();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _fieldSub?.cancel();
    _noSensorTimer?.cancel();
    _readyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    const muted = creamMuted;
    final store = StoreScope.of(context);
    final (lat, lng) = (store.lat, store.lng);

    final Widget body;
    if (lat == null || lng == null) {
      body = Glass(progress: 0, child: LocationAccess(explanation: l.locationWhyQibla));
    } else if (_noSensor) {
      body = Glass(
        progress: 0,
        child: Text(l.qiblaNoCompass, style: TextStyle(color: muted, height: 1.4)),
      );
    } else if (_heading == null || !_declinationReady) {
      body = const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: gold)),
      );
    } else {
      final heading = (_heading! + _declination + 360) % 360; // from true north
      final qibla = qiblaBearing(lat, lng);
      final km = qiblaDistanceKm(lat, lng);
      body = SingleChildScrollView(
        child: Column(
          children: [
            // Not to be trusted: faint, until put right.
            Opacity(
              opacity: _off ? 0.3 : 1,
              child: SizedBox(width: 260, height: 260, child: CustomPaint(painter: _CompassPainter((qibla - heading) * pi / 180))),
            ),
            const SizedBox(height: 20),
            if (_off || _asked)
              _Calibrate(
                disturbed: _disturbed && !_uncalibrated,
                accuracy: _accuracy,
                onDone: _off ? null : () => setState(() => _asked = false),
              )
            else ...[
              Text(
                _ready ? '${l.qiblaReady} ${l.qiblaTurn}' : l.qiblaTurn,
                textAlign: TextAlign.center,
                style: TextStyle(color: _ready ? gold : muted, height: 1.4, fontWeight: _ready ? FontWeight.w600 : null),
              ),
              const SizedBox(height: 14),
              Text(
                l.qiblaInfo(qibla.round(), context.dist(km * 1000)),
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => setState(() => _asked = true),
                child: Text(
                  l.qiblaCheck,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted, fontSize: 13),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.qibla),
        actions: [
          IconButton(
            tooltip: l.updateLocation,
            icon: const Icon(Icons.my_location_rounded),
            onPressed: () async {
              final ok = await store.updateLocation();
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.locationFailed)));
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(padding: const EdgeInsets.all(20), child: body),
          ),
        ),
      ),
    );
  }
}

/// How to calibrate the compass: a phone tilting forward and back, left and right, then turning lying
/// flat, the words, and Android's rating of the compass as it rises. Or, with [disturbed], what bends
/// the field and where to go. [onDone] closes it when opened by hand.
class _Calibrate extends StatefulWidget {
  const _Calibrate({required this.disturbed, required this.accuracy, this.onDone});

  final bool disturbed;
  final int? accuracy;
  final VoidCallback? onDone;

  @override
  State<_Calibrate> createState() => _CalibrateState();
}

class _CalibrateState extends State<_Calibrate> with SingleTickerProviderStateMixin {
  late final _moves = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();

  @override
  void dispose() {
    _moves.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final a = widget.accuracy;
    return Glass(
      progress: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.explore_rounded, color: gold, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.disturbed ? l.qiblaMagnetTitle : l.qiblaCalibrate,
                  style: const TextStyle(color: gold, fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!widget.disturbed) ...[
            Center(
              child: SizedBox(
                width: 220,
                height: 110,
                child: AnimatedBuilder(
                  animation: _moves,
                  builder: (_, _) => CustomPaint(painter: _Tilting(_moves.value)),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(widget.disturbed ? l.qiblaMagnet : l.qiblaCalibrateHow, style: const TextStyle(color: cream, fontSize: 15, height: 1.45)),
          if (!widget.disturbed) ...[
            const SizedBox(height: 8),
            Text(l.qiblaCalibrateAway, style: const TextStyle(color: creamMuted, fontSize: 13, height: 1.4)),
            if (a != null) ...[
              const SizedBox(height: 16),
              // Android's rating, live: it fills as the tilting works.
              Row(
                children: [
                  for (var i = 1; i <= 3; i++) ...[
                    if (i > 1) const SizedBox(width: 6),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 5,
                        decoration: BoxDecoration(
                          color: a >= i ? gold : cream.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                a <= 1
                    ? l.qiblaAccuracyLow
                    : a == 2
                    ? l.qiblaAccuracyMedium
                    : l.qiblaAccuracyHigh,
                style: const TextStyle(color: creamMuted, fontSize: 13),
              ),
            ],
          ],
          if (widget.onDone != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: widget.onDone,
                child: Text(
                  l.done,
                  style: const TextStyle(color: gold, fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The three moves that show the compass every side of the field, at [t] (0–1): seen from the side, the
/// phone tilting forward and back; from the front, tilting left and right; from above, lying flat and
/// turning round. Below, a dot for each move, the one shown gold.
class _Tilting extends CustomPainter {
  _Tilting(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final move = min(2, (t * 3).floor());
    final f = t * 3 - move; // how far through this move
    final c = Offset(size.width / 2, (size.height - 16) / 2);
    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = cream.withValues(alpha: 0.18);
    const reach = 0.9; // radians each way when tilting
    final double angle;
    if (move < 2) {
      angle = reach * sin(4 * pi * f); // twice each way
      canvas.drawArc(Rect.fromCircle(center: c, radius: 29), -pi / 2 - reach, 2 * reach, false, guide);
    } else {
      angle = 2 * pi * f; // once round
      canvas.drawCircle(c, 34, guide);
    }
    final phone = move == 0
        ? RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 7, height: 46), const Radius.circular(2.5)) // edge on
        : RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 26, height: 46), const Radius.circular(4));
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(angle)
      ..drawRRect(phone, Paint()..color = gold);
    if (move > 0) canvas.drawRRect(phone.deflate(2.4), Paint()..color = night);
    canvas.restore();
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(size.width / 2 + (i - 1) * 14, size.height - 5),
        3,
        Paint()..color = i == move ? gold : cream.withValues(alpha: 0.25),
      );
    }
  }

  @override
  bool shouldRepaint(_Tilting old) => old.t != t;
}

/// The dial, its ticks every 30°, and the arrow turned by [angle] (radians; straight up is the Qibla).
class _CompassPainter extends CustomPainter {
  _CompassPainter(this.angle);

  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    canvas.drawCircle(c, r, Paint()..color = Colors.white.withValues(alpha: 0.06));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = cream.withValues(alpha: 0.5),
    );
    final tick = Paint()
      ..strokeWidth = 2
      ..color = cream.withValues(alpha: 0.5);
    for (var deg = 0; deg < 360; deg += 30) {
      final a = deg * pi / 180;
      canvas.drawLine(Offset(c.dx + r * sin(a), c.dy - r * cos(a)), Offset(c.dx + (r - 10) * sin(a), c.dy - (r - 10) * cos(a)), tick);
    }
    canvas.drawCircle(c, 3, Paint()..color = cream.withValues(alpha: 0.5));
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(angle);
    final arrow = Path()
      ..moveTo(0, -r + 16)
      ..lineTo(-10, 10)
      ..lineTo(0, 0)
      ..lineTo(10, 10)
      ..close();
    canvas
      ..drawPath(arrow, Paint()..color = gold)
      ..restore();
  }

  @override
  bool shouldRepaint(_CompassPainter old) => old.angle != angle;
}
