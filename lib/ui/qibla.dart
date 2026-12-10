// The Qibla: an arrow that points to the Kaaba as you turn, from the compass and the place kept. The
// button at the top reads the place again (after travelling).

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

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
  Timer? _noSensorTimer;

  /// Degrees from magnetic north, smoothed; and the declination where you are.
  double? _heading;
  double _declination = 0;
  bool _declinationReady = false;
  bool _noSensor = false;
  double? _lat, _lng;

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
    }
    _listen();
    // No reading within 3 seconds: this phone has no compass.
    _noSensorTimer ??= Timer(const Duration(seconds: 3), () {
      if (mounted && _heading == null) setState(() => _noSensor = true);
    });
  }

  void _listen() {
    _sub ??= widget.sensor.heading.listen((h) {
      _noSensorTimer?.cancel();
      if (h == null) return;
      setState(() => _heading = _heading == null ? h : _lowPass(_heading!, h));
    });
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
      _sub = null;
    } else if (state == AppLifecycleState.resumed) {
      _listen();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _noSensorTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final muted = cream.withValues(alpha: 0.65);
    final store = StoreScope.of(context);
    final (lat, lng) = (store.lat, store.lng);

    final Widget body;
    if (lat == null || lng == null) {
      body = Glass(
        progress: 0,
        child: LocationAccess(ink: cream, muted: muted, accent: gold, explanation: l.locationWhyQibla),
      );
    } else if (_noSensor) {
      body = Glass(
        progress: 0,
        child: Text(l.qiblaNoCompass, style: TextStyle(color: muted, height: 1.4)),
      );
    } else if (_heading == null || !_declinationReady) {
      body = const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: gold)));
    } else {
      final heading = (_heading! + _declination + 360) % 360; // from true north
      final qibla = qiblaBearing(lat, lng);
      final km = qiblaDistanceKm(lat, lng);
      body = Column(
        children: [
          SizedBox(
            width: 260,
            height: 260,
            child: CustomPaint(painter: _CompassPainter((qibla - heading) * pi / 180, cream, cream)),
          ),
          const SizedBox(height: 20),
          Text(l.qiblaTurn, textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.4)),
          const SizedBox(height: 14),
          Text(
            l.qiblaInfo(qibla.round(), context.dist(km * 1000)),
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(
        backgroundColor: night,
        foregroundColor: cream,
        surfaceTintColor: Colors.transparent,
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

/// The dial, its ticks every 30°, and the arrow turned by [angle] (radians; straight up is the Qibla).
class _CompassPainter extends CustomPainter {
  _CompassPainter(this.angle, this.ink, this.dot);

  final double angle;
  final Color ink;
  final Color dot;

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
        ..color = ink.withValues(alpha: 0.5),
    );
    final tick = Paint()
      ..strokeWidth = 2
      ..color = ink.withValues(alpha: 0.5);
    for (var deg = 0; deg < 360; deg += 30) {
      final a = deg * pi / 180;
      canvas.drawLine(
        Offset(c.dx + r * sin(a), c.dy - r * cos(a)),
        Offset(c.dx + (r - 10) * sin(a), c.dy - (r - 10) * cos(a)),
        tick,
      );
    }
    canvas.drawCircle(c, 3, Paint()..color = dot.withValues(alpha: 0.5));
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
