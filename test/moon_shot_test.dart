// The sun and the moon at the six moments of the phone's screenshots (0 m walked), to compare:
//   flutter test test/moon_shot_test.dart --dart-define=SHOTS=/path/to/folder
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/core/moon.dart';
import 'package:nur/core/sun_times.dart';
import 'package:nur/ui/sky.dart';

import 'pixel_shot.dart' show shotsDir;

void main() {
  test('moon', () async {
    if (shotsDir.isEmpty) return;
    const size = Size(411, 914);
    final days = [
      DateTime(2027, 1, 1),
      DateTime(2027, 3, 15, 12),
      DateTime(2027, 5, 31),
      DateTime(2027, 9, 10, 12),
      DateTime(2027, 9, 15),
      DateTime(2027, 12, 15, 12),
      DateTime(2026, 12, 9, 22), // new moon: the whole Milky Way
      DateTime(2026, 12, 17, 22), // half moon
      DateTime(2026, 12, 24), // full moon high: hardly any
    ];
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final (i, t) in days.indexed) {
      final v = moonView(t, 50.86456, 6.15472);
      canvas.save();
      canvas.translate(i * size.width, 0);
      canvas.clipRect(Offset.zero & size);
      final sun = sunElevationAt(t, 50.86456, 6.15472);
      SkyPainter(
        progress: 0,
        light: daylightFloor(sun),
        sun: sunHeight(sun),
        time: const AlwaysStoppedAnimation(0),
        moon: (phase: moonPhase(t), tilt: v.tilt, altitude: v.altitude),
        milkyWay: milkyWayAngle(t, 6.15472),
      ).paint(canvas, size);
      canvas.restore();
    }
    final image = await recorder.endRecording().toImage((size.width * days.length).round(), size.height.round());
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$shotsDir/moon.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
