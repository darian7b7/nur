// Nūr Premium (developer builds): what you own, the widgets wearing only what is yours, the premium
// page and its moments, the supporter mark beside Nūr's name, and your own colours.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/clock.dart';
import 'package:nur/core/widget_theme.dart';
import 'package:nur/premium.dart';
import 'package:nur/ui/premium.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeHomeScreenWidget, loadTestContent, pump, settle, store;
import 'test_clock.dart';

void main() {
  setUpAll(loadTestContent);
  setUpAll(() => Clock.debugNow = testClock());
  tearDownAll(() => Clock.debugNow = DateTime.now);

  void at(DateTime t) {
    Clock.debugNow = () => t;
    addTearDown(() => Clock.debugNow = testClock());
  }

  test('one by one; Everything gives all; all three make you a supporter; kept; the old switch carried over', () async {
    at(DateTime(2026, 12, 12, 15));
    final st = await store();
    expect(Product.values.where(st.owns), isEmpty);
    st.setOwned(Product.colours, true);
    expect(Product.values.where(st.owns), [Product.colours]);
    st.setOwned(Product.custom, true);
    expect(st.supporter, isFalse);

    at(DateTime(2027, 3, 1, 15));
    st.setOwned(Product.skies, true);
    expect(st.supporter, isTrue, reason: 'the set completed');
    expect(st.supporterSince, DateTime(2027, 3, 1));
    st.setOwned(Product.skies, true);
    expect(st.supporterSince, DateTime(2027, 3, 1), reason: 'bought again: still the first day');

    final saved = (await SharedPreferences.getInstance()).getString('nur.v1')!;
    final again = await store(saved: {'nur.v1': saved});
    expect(Product.values.every(again.owns), isTrue);
    expect(again.supporterSince, DateTime(2027, 3, 1));

    st.setOwned(Product.skies, false);
    expect(st.supporter, isFalse);
    at(DateTime(2027, 4, 2, 15));
    st.setOwned(Product.all, true);
    expect(Product.values.every(st.owns), isTrue, reason: 'Everything');
    expect(st.supporterSince, DateTime(2027, 4, 2));

    final before = await store(
      saved: {
        'nur.v1': jsonEncode({'welcomed': true, 'premiumUnlocked': true}),
      },
    );
    expect(Product.values.where(before.owns), [Product.skies], reason: 'the one switch before: the night skies');
  });

  test('the widgets wear a premium theme or your own colours only while they are yours; the choice is kept', () async {
    final widgets = FakeHomeScreenWidget();
    final st = await store(widgets: widgets);
    final nightBg = widgetThemeById('night').bg;
    st.setWidgetAppearance(theme: 'dawn');
    expect((st.widgetThemeShown, widgets.appearance?.bg), ('night', nightBg));
    st.setOwned(Product.colours, true);
    expect((st.widgetThemeShown, widgets.appearance?.bg), ('dawn', widgetThemeById('dawn').bg));

    st.setWidgetAppearance(theme: 'custom');
    st.setCustomWidgetColours(background: 0xFF123456);
    expect(st.widgetThemeShown, 'night', reason: 'your own colours are not in Widget colours');
    st.setOwned(Product.custom, true);
    expect((st.widgetThemeShown, widgets.appearance?.bg), ('custom', 0xFF123456));

    st.setOwned(Product.custom, false);
    expect(widgets.appearance?.bg, nightBg);
    expect((st.widgetThemeId, st.customWidgetBackground), ('custom', 0xFF123456), reason: 'kept for when it is yours again');
  });

  testWidgets('Premium from Settings: three bought one by one make you a supporter; the mark beside Nūr\'s name thanks you', (
    tester,
  ) async {
    at(DateTime(2026, 12, 12, 15));
    final (st, _) = await pump(tester);
    expect(find.byType(SupporterMark), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    final entry = find.text('Night skies, widget colours, your own colours. One-time purchases.');
    await tester.scrollUntilVisible(entry, 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(entry);
    await settle(tester, 4);
    expect(find.byType(PremiumPage), findsOneWidget);
    expect(find.textContaining('stay free, always'), findsOneWidget);

    final page = find.descendant(of: find.byType(PremiumPage), matching: find.byType(Scrollable)).first;
    Future<void> buy(Product p) async {
      await tester.scrollUntilVisible(find.text(p.priceLabel), 200, scrollable: page);
      await tester.ensureVisible(find.text(p.priceLabel));
      await settle(tester, 2);
      await tester.tap(find.text(p.priceLabel));
      await settle(tester, 4);
    }

    Future<void> done() async {
      await tester.tap(find.text('Done'));
      await settle(tester, 6);
    }

    await buy(Product.colours);
    expect(find.text('6 new widget themes'), findsOneWidget);
    await done();
    await buy(Product.custom);
    expect(find.text('Your own colours'), findsWidgets);
    await done();
    expect(st.supporter, isFalse);

    await buy(Product.skies);
    expect(st.supporter, isTrue);
    expect(find.text('Thank you for supporting Nūr'), findsOneWidget, reason: 'the set completed: the supporter moment');
    await done();
    final close = find.descendant(of: find.byType(PremiumPage), matching: find.byTooltip('Close'));
    await tester.scrollUntilVisible(close, -300, scrollable: page);
    expect(find.text(Product.all.priceLabel), findsNothing, reason: 'Everything is yours: nothing left to buy');
    expect(find.text('Yours'), findsWidgets);

    await tester.tap(close);
    await settle(tester, 4);
    expect(find.text('Everything is yours. Thank you for supporting Nūr.'), findsOneWidget, reason: 'Settings thanks you too');
    await tester.tapAt(const Offset(5, 5)); // close Settings
    await settle(tester);

    expect(find.byType(SupporterMark), findsOneWidget, reason: 'beside Nūr\'s name on Today');
    await tester.tap(find.byType(SupporterMark));
    await settle(tester, 6);
    expect(find.text('Thank you'), findsOneWidget);
    expect(find.textContaining('Supporter since December 2026.'), findsOneWidget);
    await done();

    st.setOwned(Product.skies, false);
    await settle(tester);
    expect(find.byType(SupporterMark), findsNothing, reason: 'the set broken in Diagnostics: no mark');
  });

  testWidgets('Widget look: a locked theme opens Premium; yours, Dawn is chosen, and your own colours are set with the bars', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final (st, _) = await pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Widget appearance'), 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Widget appearance'));
    await settle(tester, 4);
    await tester.scrollUntilVisible(find.text('Dawn'), 300, scrollable: find.byType(Scrollable).last);
    await settle(tester, 2);

    await tester.tap(find.text('Dawn'));
    await settle(tester, 4);
    expect(find.byType(PremiumPage), findsOneWidget, reason: 'locked: the premium page');
    expect(st.widgetThemeId, 'night');
    await tester.tap(find.descendant(of: find.byType(PremiumPage), matching: find.byTooltip('Close')));
    await settle(tester, 4);

    st
      ..setOwned(Product.colours, true)
      ..setOwned(Product.custom, true);
    await settle(tester);
    await tester.tap(find.text('Dawn'));
    await settle(tester);
    expect(st.widgetThemeShown, 'dawn');

    await tester.tap(find.text('Your own'));
    await settle(tester);
    expect(st.widgetThemeShown, 'custom');
    // The three bars in the middle of the screen.
    unawaited(Scrollable.ensureVisible(tester.element(find.bySemanticsLabel('Strength')), alignment: 0.5));
    await settle(tester, 3);

    // Tapped halfway along the hue bar: cyan, saved.
    await tester.tapAt(tester.getCenter(find.bySemanticsLabel('Hue')));
    await settle(tester, 2);
    expect(HSVColor.fromColor(Color(st.customWidgetBackground!)).hue, closeTo(180, 2));

    // Dragged: seen while it moves, saved when let go.
    final before = st.customWidgetBackground;
    final gesture = await tester.startGesture(tester.getCenter(find.bySemanticsLabel('Hue')));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(st.customWidgetBackground, before, reason: 'not saved while dragged');
    await gesture.up();
    await settle(tester, 2);
    expect(HSVColor.fromColor(Color(st.customWidgetBackground!)).hue, greaterThan(190));

    // The text, its own colour.
    await tester.tap(find.text('Text'));
    await settle(tester);
    await tester.tapAt(tester.getTopLeft(find.bySemanticsLabel('Brightness')) + const Offset(14, 20));
    await settle(tester, 2);
    expect(Color(st.customWidgetFont!).computeLuminance(), lessThan(0.05), reason: 'darkest');
    semantics.dispose();
  });
}
