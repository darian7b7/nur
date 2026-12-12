// The night skies (developer builds, premium): drawn as in the design, chosen in Settings, unlocked
// in Diagnostics, and Nūr's own sky again when locked.
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/dev_tools.dart';
import 'package:nur/main.dart';
import 'package:nur/ui/night_skies.dart';
import 'package:nur/ui/walk.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeSteps, loadTestContent, settle, store;

void main() {
  setUpAll(loadTestContent);

  test('the random numbers are the design\'s (mulberry32, the same seed gives the same sky)', () {
    // From the design's JavaScript, worked out separately with 32-bit integers.
    const expected = {
      101: [0.1356478596571833, 0.764801949961111, 0.5406083094421774, 0.6430164149496704, 0.3840809662360698],
      108: [0.42501355381682515, 0.3647197599057108, 0.7467767826747149, 0.8309090863913298, 0.5209986190311611],
      262: [0.5706137975212187, 0.4632723892573267, 0.6966658909805119, 0.5614491172600538, 0.366476854076609],
    };
    for (final MapEntry(key: seed, value: numbers) in expected.entries) {
      final r = nightSkyRandom(seed);
      expect([for (var i = 0; i < numbers.length; i++) r()], numbers, reason: 'seed $seed');
    }
  });

  test('twenty-four skies, each with its own id, drawn without a fault at any size and time', () {
    expect(nightSkies, hasLength(24));
    expect(nightSkies.map((s) => s.id).toSet(), hasLength(24));
    for (final sky in nightSkies) {
      for (final size in const [Size(411, 914), Size(72, 116), Size(320, 568), Size(1, 1), Size.zero]) {
        for (final t in const [2.0, 37.3, 3600.0]) {
          final recorder = ui.PictureRecorder();
          sky.paint(Canvas(recorder), size, t);
          recorder.endRecording().dispose();
        }
      }
    }
  });

  test('chosen and unlocked are kept; Today shows a night sky only with both', () async {
    expect(devTools, isTrue, reason: 'tests run as a developer build');
    final st = await store();
    expect(shownNightSky(st), isNull);
    st.setNightSky('aurora');
    expect(shownNightSky(st), isNull, reason: 'locked: Nūr\'s own sky');
    st.setPremiumUnlocked(true);
    expect(shownNightSky(st)?.name, 'Aurora');

    final saved = (await SharedPreferences.getInstance()).getString('nur.v1')!;
    final again = await store(saved: {'nur.v1': saved});
    expect((again.nightSky, again.premiumUnlocked), ('aurora', true));
    expect(nightSkyById('no-such-sky'), isNull);

    st.setPremiumUnlocked(false);
    expect(shownNightSky(st), isNull, reason: 'locked again');
    expect(st.nightSky, 'aurora', reason: 'the choice is kept for when it is unlocked again');
  });

  testWidgets('Settings: locked skies can\'t be chosen; unlocked in Diagnostics, Today shows the one chosen', (tester) async {
    tester.view.physicalSize = const Size(412, 915) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final st = await store(
      steps: FakeSteps(),
      saved: {
        'nur.v1': jsonEncode({'welcomed': true, 'placesHintDay': 'done'}),
      },
    );
    await tester.pumpWidget(NurApp(store: st));
    await settle(tester);
    expect(find.byType(NightSkyView), findsNothing);

    Future<void> openSettings() async {
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Moon path'), 300, scrollable: find.byType(Scrollable).last);
      await settle(tester, 2);
    }

    await openSettings();
    await tester.tap(find.text('Moon path'));
    await settle(tester, 3);
    expect(st.nightSky, isNull, reason: 'locked');
    expect(find.textContaining('Unlock it in Diagnostics'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5)); // close Settings
    await settle(tester);

    // Hold today's distance: Diagnostics. At its bottom: unlock.
    await tester.longPress(find.text('0 m'));
    await settle(tester);
    final unlock = find.text('Unlock premium features');
    await tester.scrollUntilVisible(unlock, 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(unlock);
    await settle(tester, 3);
    expect(st.premiumUnlocked, isTrue);
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);

    await openSettings();
    await tester.tap(find.text('Moon path'));
    await settle(tester, 3);
    expect(st.nightSky, 'moon-path');
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);
    expect(find.byType(NightSkyView), findsOneWidget, reason: 'Today under the moon path');
    expect(find.text('0 m'), findsOneWidget, reason: 'Today itself is on it as before');

    // Go out: the walk under the same sky.
    await tester.tap(find.text('Go out'));
    await settle(tester);
    expect(find.descendant(of: find.byType(WalkScreen), matching: find.byType(NightSkyView)), findsOneWidget);
    await tester.tap(find.text('Finish walk'));
    await settle(tester);
    Navigator.of(tester.element(find.byType(WalkScreen))).maybePop();
    await settle(tester);

    st.setPremiumUnlocked(false);
    await settle(tester);
    expect(find.byType(NightSkyView), findsNothing, reason: 'locked again: Nūr\'s own sky');
  });
}
