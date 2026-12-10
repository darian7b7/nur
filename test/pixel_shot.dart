// Pictures at the Pixel's size (1080 px wide), to compare with screenshots from the phone:
//   flutter test test/<name>_shot_test.dart --dart-define=SHOTS=/path/to/folder
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_test.dart' show loadFonts;

const shotsDir = String.fromEnvironment('SHOTS');

/// A Pixel-sized screen with the app's fonts. False without a SHOTS folder: then the test has nothing to do.
Future<bool> pixelScreen(WidgetTester tester) async {
  if (shotsDir.isEmpty) return false;
  await loadFonts();
  tester.view.physicalSize = const Size(411, 914) * 2.625;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  return true;
}

/// Saves what is inside the RepaintBoundary keyed 'shot' as SHOTS/[name].png.
Future<void> pixelShot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1080 / 411));
  final png = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
  File('$shotsDir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}
