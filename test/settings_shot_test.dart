// Settings as pictures, scrolled down a screen at a time, to compare with the phone:
//   flutter test test/settings_shot_test.dart --dart-define=SHOTS=/path/to/folder

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/main.dart';
import 'package:nur/places.dart';
import 'package:nur/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeGate, FakeHomeScreenWidget, FakeLocation, FakeSteps, loadTestContent, settle;
import 'pixel_shot.dart';

void main() {
  setUpAll(loadTestContent);
  testWidgets('settings', (tester) async {
    if (!await pixelScreen(tester)) return;
    SharedPreferences.setMockInitialValues({'flutter.nur.v1': '{"welcomed":true}'});
    final steps = FakeSteps()..isConnected = true;
    final home = Place(id: 'p-home', lat: 50.86456, lng: 6.15472, radiusM: 100, name: 'Home');
    final store = await Store.load(
      steps: steps,
      homeWidget: FakeHomeScreenWidget()..onHome = true,
      location: FakeLocation(),
      places: Places(null, [home]),
      gate: FakeGate(),
    );
    store.setGoal(8000);
    store.setStride(75); // 181 cm
    await tester.runAsync(() => store.setShowPrayerTimes(true));
    store.setCountOnlyOutdoor(true);
    store.setWidgetAppearance(backgroundOpacity: 0, panelOpacity: 0.57);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: NurApp(store: store),
      ),
    );
    await settle(tester, 15);
    await tester.tap(find.byTooltip('Settings'));
    Future<void> shot(String name) async {
      await settle(tester, 15);
      await pixelShot(tester, name);
    }

    for (var i = 1; i <= 6; i++) {
      await shot('settings-$i');
      await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -620));
    }
  });
}
