// The night skies (developer builds, premium): drawn as in the design, chosen in Settings, unlocked
// in Diagnostics, and Nūr's own sky again when locked.
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/clock.dart';
import 'package:nur/main.dart';
import 'package:nur/premium.dart';
import 'package:nur/ui/night_skies.dart';
import 'package:nur/ui/light_card.dart';
import 'package:nur/ui/premium.dart';
import 'package:nur/ui/share_view.dart';
import 'package:nur/ui/sky.dart' show MoonState, Sky, moonAt;
import 'package:nur/ui/walk.dart';

import 'nur_test.dart' show FakeSteps, loadTestContent, pump, settle, store;
import 'test_clock.dart';

void main() {
  setUpAll(loadTestContent);
  setUpAll(() => Clock.debugNow = testClock());
  tearDownAll(() => Clock.debugNow = DateTime.now);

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

  test('nineteen skies, each with its own id, drawn without a fault at any size and time', () {
    expect(nightSkies, hasLength(19));
    expect(nightSkies.map((s) => s.id).toSet(), hasLength(19));
    for (final id in ['moonlit-terraces', 'the-path', 'evening-conjunction', 'gentle-rain', 'lighthouse']) {
      expect(nightSkyById(id), isNull, reason: '$id: left out');
    }
    for (final sky in nightSkies) {
      for (final size in const [Size(411, 914), Size(72, 116), Size(320, 568), Size(1, 1), Size.zero]) {
        for (final t in const [2.0, 37.3, 3600.0]) {
          final recorder = ui.PictureRecorder();
          sky.paint(Canvas(recorder), size, t);
          recorder.endRecording().dispose();
        }
      }
      // With the real moon: any phase, high, low, down, without a place, and right to left.
      for (final MoonState moon in [
        (phase: 0.5, tilt: 0.3, altitude: 60.0),
        (phase: 0.1, tilt: -1.2, altitude: 2.0),
        (phase: 0.0, tilt: null, altitude: -30.0),
        (phase: 0.8, tilt: null, altitude: null),
      ]) {
        for (final size in const [Size(411, 914), Size(1, 1)]) {
          final recorder = ui.PictureRecorder();
          sky.paint(Canvas(recorder), size, 2, moon: moon, rtl: moon.tilt == null);
          recorder.endRecording().dispose();
        }
      }
    }
  });

  test('with the real moon, a night sky\'s moon stands where Nūr\'s own sky has it, in its real phase', () async {
    const size = Size(360, 800);
    Future<ui.Image> draw(String id, MoonState? moon, {bool rtl = false}) {
      final recorder = ui.PictureRecorder();
      nightSkyById(id)!.paint(Canvas(recorder), size, 2, moon: moon, rtl: rtl);
      return recorder.endRecording().toImage(size.width.round(), size.height.round());
    }

    Future<double> brightness(ui.Image image, Offset at) async {
      final bytes = (await image.toByteData())!;
      final i = (at.dy.round() * image.width + at.dx.round()) * 4;
      return (bytes.getUint8(i) + bytes.getUint8(i + 1) + bytes.getUint8(i + 2)) / 765;
    }

    for (final id in ['moon-path', 'dunes', 'mountain-lake', 'pine-fog', 'cypress-ridge', 'karst-islands']) {
      for (final (altitude, rtl) in [(50.0, false), (25.0, true)]) {
        final full = (phase: 0.5, tilt: 0.0, altitude: altitude);
        final (centre, _) = moonAt(size, 0, altitude, rtl: rtl);
        expect(await brightness(await draw(id, full, rtl: rtl), centre), greaterThan(0.85), reason: '$id: the full moon at $altitude°');
        final dark = (phase: 0.0, tilt: 0.0, altitude: altitude);
        expect(await brightness(await draw(id, dark, rtl: rtl), centre), lessThan(0.6), reason: '$id: a new moon shows no disc');
      }
    }
    // Without the real moon (the pictures in Settings): the design's, where the design has it.
    expect(await brightness(await draw('moon-path', null), const Offset(180, 320)), greaterThan(0.85));
  });

  test('the old city, the oasis and moon path light up as you walk; the picker shows them all lit; the others stay as they are', () async {
    const size = Size(360, 780);
    Future<List<int>> draw(NightSky sky, double? walk) async {
      final recorder = ui.PictureRecorder();
      sky.paint(Canvas(recorder), size, 2, moon: (phase: 0.2, tilt: 2.4, altitude: 30.0), walk: walk);
      final image = await recorder.endRecording().toImage(360, 780);
      return (await image.toByteData())!.buffer.asUint8List();
    }

    // How warm-bright the picture is: the sum of the red channel.
    int light(List<int> px) => [for (var i = 0; i < px.length; i += 4) px[i]].fold(0, (a, b) => a + b);
    for (final sky in nightSkies) {
      final none = await draw(sky, 0), half = await draw(sky, 0.5), all = await draw(sky, 1), picker = await draw(sky, null);
      expect(picker, all, reason: '${sky.id}: in the picker, as at the goal');
      if (const ['old-city', 'oasis', 'moon-path'].contains(sky.id)) {
        expect(light(none), lessThan(light(half)), reason: '${sky.id}: more light halfway');
        expect(light(half), lessThan(light(all)), reason: '${sky.id}: and more at the goal');
      } else {
        expect(none, all, reason: '${sky.id}: the walk changes nothing');
      }
    }
  });

  testWidgets(
    'Settings: a locked sky opens Premium with it behind; bought, it opens full size to set as the wallpaper or share; Today and the walk keep Nūr\'s own sky',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final calls = shareCalls();
      final st = await store(
        steps: FakeSteps(),
        saved: {
          // A sky chosen for Today before (it no longer is): ignored.
          'nur.v1': jsonEncode({'welcomed': true, 'placesHintDay': 'done', 'nightSky': 'dunes'}),
        },
      );
      await tester.pumpWidget(NurApp(store: st));
      await settle(tester);
      expect(find.byType(NightSkyView), findsNothing);
      expect(nightSkyById('no-such-sky'), isNull);

      Future<void> openSettings() async {
        await tester.tap(find.byTooltip('Settings'));
        await settle(tester);
        await tester.scrollUntilVisible(find.text('Moon path'), 300, scrollable: find.byType(Scrollable).last);
        await settle(tester, 2);
      }

      await openSettings();
      await tester.tap(find.text('Dunes'));
      await settle(tester, 4);
      expect(find.byType(PremiumPage), findsOneWidget, reason: 'locked: the premium page, the dunes behind it');
      expect(find.text('Behind this page: Dunes, with tonight\'s moon.'), findsOneWidget);
      expect(find.descendant(of: find.byType(PremiumPage), matching: find.byType(NightSkyView)), findsOneWidget);

      // Buy the night skies (a test purchase): the moment, then the dunes full size.
      await tester.ensureVisible(find.text(Product.skies.priceLabel));
      await settle(tester);
      await tester.tap(find.text(Product.skies.priceLabel));
      await settle(tester, 5);
      expect(st.owns(Product.skies), isTrue);
      expect(find.text('The night skies are yours'), findsOneWidget);
      await tester.tap(find.text('Open Dunes'));
      await settle(tester, 6);
      expect(find.byType(PremiumPage), findsNothing);
      expect(
        find.descendant(of: find.byType(LightView), matching: find.byType(NightSkyView)),
        findsOneWidget,
        reason: 'the dunes, full size',
      );
      expect(find.text('Dunes'), findsWidgets);

      // The sky alone (no light found yet) as the lock screen's wallpaper; then shared.
      await tester.tap(find.text('Set as wallpaper'));
      await settle(tester, 2);
      await tester.tap(find.text('Lock screen'));
      await picture(tester);
      expect(calls.single.method, 'setWallpaper');
      expect(calls.single.arguments['where'], 'lock');
      expect((calls.single.arguments['png'] as Uint8List).length, greaterThan(1000), reason: 'a picture');
      expect(find.text('Wallpaper set'), findsOneWidget);
      calls.clear();
      await tester.tap(find.text('Share'));
      await picture(tester);
      expect((calls.single.method, calls.single.arguments['text']), ('shareImage', ''), reason: 'the sky alone: no words');

      // Another sky from the strip: the wallpaper is of that one.
      await tester.tap(find.bySemanticsLabel('Acacia'));
      await settle(tester, 2);
      expect(find.text('Acacia'), findsWidgets);

      // Closed: Settings, the skies yours; Today and the walk keep Nūr's own sky.
      await tester.tap(find.descendant(of: find.byType(LightView), matching: find.byTooltip('Close')));
      await settle(tester, 4);
      expect(find.byType(LightView), findsNothing);
      expect(find.text('Yours: tap one to set it as your wallpaper, or share it with a light you found.'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5)); // close Settings
      await settle(tester);
      expect(find.byType(NightSkyView), findsNothing, reason: 'Today: Nūr\'s own sky, always');
      await tester.fling(find.byType(Sky), const Offset(-300, 0), 1500);
      await settle(tester, 3);
      expect(find.byType(NightSkyView), findsNothing, reason: 'swiped sideways: nothing changes');
      await tester.tap(find.text('Go out'));
      await settle(tester);
      expect(
        find.descendant(of: find.byType(WalkScreen), matching: find.byType(NightSkyView)),
        findsNothing,
        reason: 'the walk too',
      );
      await tester.tap(find.text('Finish walk'));
      await settle(tester);
      Navigator.of(tester.element(find.byType(WalkScreen))).maybePop();
      await settle(tester);

      // Hold today's distance: Diagnostics. Night skies off again: locked in Settings.
      await tester.longPress(find.text('0 m'));
      await settle(tester);
      final skies = find.text('Night skies (\$3.99)');
      await tester.scrollUntilVisible(skies, 300, scrollable: find.byType(Scrollable).last);
      await tester.tap(skies);
      await settle(tester, 3);
      expect(st.owns(Product.skies), isFalse);
    },
  );

  testWidgets('Premium and the night skies load only when opened, move only while in front, and stop when closed', (tester) async {
    final (st, _) = await pump(tester);
    for (final p in Product.values) {
      st.setOwned(p, true); // a supporter: the most there could be
    }
    await settle(tester);
    // Today: the supporter mark (still), nothing else of them.
    expect(find.byType(SupporterMark), findsOneWidget);
    for (final t in [PremiumPage, LightView, NightSkyView, NightSkyTile]) {
      expect(find.byType(t), findsNothing, reason: '$t on Today');
    }

    // Settings: the sky pictures are still; nothing moves while it is open.
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    expect(find.byType(NightSkyView), findsNothing);
    expect(find.byType(PremiumPage), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'Settings with the sky gallery: no animation');

    // The premium page: its sky moves while it is open; closed, it is gone and all is still again.
    final entry = find.text('Everything is yours. Thank you for supporting Nūr.');
    await tester.scrollUntilVisible(entry, 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(entry);
    await settle(tester, 4);
    expect(find.descendant(of: find.byType(PremiumPage), matching: find.byType(NightSkyView)), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'its sky, while it is in front');
    await tester.tap(find.descendant(of: find.byType(PremiumPage), matching: find.byTooltip('Close')));
    await settle(tester, 4);
    expect(find.byType(PremiumPage), findsNothing);
    expect(find.byType(NightSkyView), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'closed: nothing of it keeps moving');

    // A sky full size: it moves; under its wallpaper sheet it is still; closed, it is gone.
    await tester.scrollUntilVisible(find.text('Moon path'), 300, scrollable: find.byType(Scrollable).last);
    await settle(tester, 2);
    await tester.tap(find.text('Moon path'));
    await settle(tester, 4);
    expect(find.byType(LightView), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'the sky, full size');
    await tester.tap(find.text('Set as wallpaper'));
    await settle(tester, 4);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'under the sheet: still');
    await tester.tapAt(const Offset(5, 5)); // close the sheet
    await settle(tester, 2);
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'in front again: it moves again');
    await tester.tap(find.descendant(of: find.byType(LightView), matching: find.byTooltip('Close')));
    await settle(tester, 4);
    expect(find.byType(LightView), findsNothing);
    expect(find.byType(NightSkyView), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'closed: back in Settings, all still');

    await tester.tapAt(const Offset(5, 5)); // close Settings
    await settle(tester);
    for (final t in [PremiumPage, LightView, NightSkyView, NightSkyTile]) {
      expect(find.byType(t), findsNothing, reason: '$t on Today, after');
    }
  });

  testWidgets('Today\'s light, for everyone: its sheet shares it as a picture on Nūr\'s own sky (no wallpaper without the night skies)', (
    tester,
  ) async {
    final calls = shareCalls();
    final (st, _) = await pump(tester);
    expect(st.owns(Product.skies), isFalse);
    await tester.tap(find.byType(LightCard).first);
    await settle(tester, 2);
    final share = find.text('Share');
    await tester.ensureVisible(share);
    await tester.tap(share);
    await settle(tester, 4);
    expect(find.byType(LightView), findsOneWidget);
    expect(
      find.descendant(of: find.byType(LightView), matching: find.byType(NightSkyView)),
      findsNothing,
      reason: 'Nūr\'s own sky',
    );
    expect(find.text('Set as wallpaper'), findsNothing, reason: 'wallpapers come with the night skies');
    expect(find.text('Nūr'), findsWidgets, reason: 'the light on the sky, signed');

    await tester.tap(find.text('Share'));
    await picture(tester);
    expect(calls.single.method, 'shareImage');
    final text = calls.single.arguments['text'] as String;
    expect(text.split('\n').last, isNotEmpty, reason: 'the light\'s words and its source: $text');
  });
}

/// The share channel (MainActivity): what was asked of it; it always says yes.
List<MethodCall> shareCalls() {
  final calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('nur/share'), (
    call,
  ) async {
    calls.add(call);
    return true;
  });
  addTearDown(
    () =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('nur/share'), null),
  );
  return calls;
}

/// The picture is taken with the real clock (the engine draws it), then the answer comes.
Future<void> picture(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await settle(tester, 3);
}
