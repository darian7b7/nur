// Diagnostics (hold today's distance) as pictures, to compare with the phone:
//   flutter test test/diagnostics_shot_test.dart --dart-define=SHOTS=/path/to/folder

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/credit_log.dart';
import 'package:nur/main.dart';
import 'package:nur/place_gate.dart';
import 'package:nur/places.dart';
import 'package:nur/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeGate, FakeHomeScreenWidget, FakeLocation, FakeSteps, loadTestContent, settle;
import 'pixel_shot.dart';

void main() {
  setUpAll(loadTestContent);
  testWidgets('diagnostics', (tester) async {
    if (!await pixelScreen(tester)) return;
    SharedPreferences.setMockInitialValues({'flutter.nur.v1': '{"welcomed":true,"countOnlyOutdoor":true}'});
    const home = Place(id: 'p-home', lat: 50.76474, lng: 6.08983, radiusM: 100, name: 'Home');
    final gate = FakeGate()..fix = LocationFix(50.76482, 6.08983, 19, DateTime.now().subtract(const Duration(seconds: 51)));
    final steps = FakeSteps()
      ..isConnected = true
      ..todaySteps = 6619;
    final store = await Store.load(
      steps: steps,
      homeWidget: FakeHomeScreenWidget(),
      location: FakeLocation(),
      places: Places(null, [home]),
      gate: gate,
    );
    store.debugFindAll(); // no "light found" popup over the screen
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: NurApp(store: store),
      ),
    );
    await settle(tester, 15);
    Future<void> shot(String name) async {
      await settle(tester, 15);
      await pixelShot(tester, name);
    }

    CreditLog.add('CHECK → HOME (fix ±19 m, 51s old, 9 m from "Home" (r 100))');
    await tester.longPress(find.byWidgetPredicate((w) => w is GestureDetector && w.onLongPress != null && w.child is FittedBox));
    await shot('diagnostics-1');
    await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -400));
    await shot('diagnostics-2');
  });
}
