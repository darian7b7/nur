// The Qibla screen as a picture, to compare with the phone:
//   flutter test test/qibla_shot_test.dart --dart-define=SHOTS=/path/to/folder
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nur/l10n/app_localizations.dart';
import 'package:nur/qibla_sensor.dart';
import 'package:nur/store.dart';
import 'package:nur/ui/qibla.dart';
import 'package:nur/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nur_test.dart' show FakeHomeScreenWidget, FakeLocation, FakeSteps;
import 'pixel_shot.dart';

class FakeCompass implements QiblaSensor {
  FakeCompass(this.degrees);
  final double degrees;
  @override
  Stream<double?> get heading => Stream.periodic(const Duration(milliseconds: 100), (_) => degrees);
  @override
  Future<double> declinationAt(double lat, double lng) async => 0;
  @override
  Stream<({int accuracy, double microtesla, double? dip})> get field => const Stream.empty();
  @override
  Future<({double microtesla, double dip})?> fieldAt(double lat, double lng) async => null;
}

void main() {
  testWidgets('qibla', (tester) async {
    if (!await pixelScreen(tester)) return;
    SharedPreferences.setMockInitialValues({});
    final store = await Store.load(steps: FakeSteps(), homeWidget: FakeHomeScreenWidget(), location: FakeLocation());
    await store.allowLocation();
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: StoreScope(
          notifier: store,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            localizationsDelegates: const [L.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: L.supportedLocales,
            home: QiblaScreen(sensor: FakeCompass(126 - 82)), // the arrow as in the phone's screenshot
          ),
        ),
      ),
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await pixelShot(tester, 'qibla');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
