// The welcome pages as pictures, to compare with the phone:
//   flutter test test/welcome_shot_test.dart --dart-define=SHOTS=/path/to/folder

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/main.dart';
import 'package:nur/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeHomeScreenWidget, FakeLocation, FakeSteps, loadTestContent, settle;
import 'pixel_shot.dart';

void main() {
  setUpAll(loadTestContent);
  testWidgets('welcome', (tester) async {
    if (!await pixelScreen(tester)) return;
    SharedPreferences.setMockInitialValues({});
    final steps = FakeSteps()..isConnected = true;
    final store = await Store.load(steps: steps, homeWidget: FakeHomeScreenWidget()..onHome = true, location: FakeLocation());
    store.setGoal(8000);
    store.setStride(75); // 181 cm
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: NurApp(store: store),
      ),
    );
    Future<void> shot(String name) async {
      await settle(tester, 15);
      await pixelShot(tester, name);
    }

    await shot('welcome-1');
    await tester.tap(find.text('Begin'));
    await shot('welcome-2');
    await tester.tap(find.text('Next'));
    await shot('welcome-3');
    await tester.tap(find.text('Next'));
    await tester.runAsync(() => store.setShowPrayerTimes(true));
    await shot('welcome-4');
  });
}
