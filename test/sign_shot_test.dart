// Today while holding the hills, as a picture to compare with the phone:
//   flutter test test/sign_shot_test.dart --dart-define=SHOTS=/path/to/folder

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/main.dart';
import 'package:nur/store.dart';
import 'package:nur/ui/light_card.dart';
import 'package:nur/ui/sign_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeGate, FakeHomeScreenWidget, FakeLocation, FakeSteps, loadTestContent, settle;
import 'pixel_shot.dart';

void main() {
  setUpAll(loadTestContent);
  testWidgets('sign', (tester) async {
    if (!await pixelScreen(tester)) return;
    SharedPreferences.setMockInitialValues({'flutter.nur.v1': '{"welcomed":true}'});
    final store = await Store.load(
      steps: FakeSteps()..isConnected = true,
      homeWidget: FakeHomeScreenWidget(),
      location: FakeLocation(),
      gate: FakeGate(),
    );
    store.setGoal(8000);
    store.setStride(75);
    await tester.runAsync(store.allowLocation);
    store.setTodaySteps(8667); // 6.5 km
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: NurApp(store: store),
      ),
    );
    await settle(tester, 15);
    Future<void> shot(String name) async {
      await pixelShot(tester, name);
    }

    final size = tester.getSize(find.byType(SignGestureLayer));
    final gesture = await tester.startGesture(Offset(8, size.height * 0.66)); // bare hills, beside the cards
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 400));
    await shot('sign-hills');
    await gesture.up();
    await settle(tester);
    // The verse card, held: the verse in full.
    final card = await tester.startGesture(tester.getCenter(find.byType(LightCard).first));
    await tester.pump(const Duration(milliseconds: 800));
    await card.up();
    await settle(tester, 15);
    await shot('verse-sheet');
  });
}
