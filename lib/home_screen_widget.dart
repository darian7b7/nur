// The home screen widgets: today's distance, and the prayer times. Nūr writes what they show (the
// home_widget plugin keeps it for the native side) and Android draws them; MainActivity.kt and
// NurPrayerWidgetProvider.kt keep them current while Nūr is closed. A fake in tests.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'core/widget_theme.dart';

abstract class HomeScreenWidget {
  /// The distance widget: [label] over [distance] and [sub] for [day] ("2026-12-09"), and what it
  /// shows once [day] is over and Nūr hasn't been opened yet ([newDay]).
  Future<void> update({
    required WidgetAppearance appearance,
    required String day,
    required String distance,
    required String label,
    required (String label, String distance, String sub) newDay,
    required bool rtl,
    required String sub,
  });

  /// The prayer times widget. [rows] are the five prayers as (name, "05:59"), [at] when they are;
  /// the widget counts down to the next one itself, using [countdownFormat]. [params] is how they
  /// are worked out (method, Asr, the user's minutes; PrayerParams.parse in PrayerTimes.kt), for the
  /// widget and the alarms while Nūr is closed.
  Future<void> updatePrayerTimes({
    required WidgetAppearance appearance,
    required List<DateTime> at,
    required String countdownFormat,
    required String dhuhrLabel,
    required String heroCaption,
    required String jumuahLabel,
    required double? lat,
    required double? lng,
    required String nowCaption,
    required String offText,
    required bool on,
    required String params,
    required List<(String, String)> rows,
    required bool rtl,
    required DateTime? tomorrowFajr,
  });

  /// Whether the prayer times widget is on the home screen.
  Future<bool> prayerWidgetOnHome();

  /// Asks the launcher to add the prayer times widget; false if it can't.
  Future<bool> pinPrayerWidget();

  /// The prayer times widget tapped: Nūr opened from it, or brought to the front by it.
  Stream<void> get prayerWidgetTapped;
}

class RealHomeScreenWidget implements HomeScreenWidget {
  static const _channel = MethodChannel('nur/widgets');

  Future<void> _saveAppearance(WidgetAppearance a) async {
    await HomeWidget.saveWidgetData<int>('bg', a.bg.toSigned(32));
    await HomeWidget.saveWidgetData<int>('bgAlpha', a.bgAlpha);
    await HomeWidget.saveWidgetData<int>('panel', a.panel.toSigned(32));
    await HomeWidget.saveWidgetData<int>('panelAlpha', a.panelAlpha);
    await HomeWidget.saveWidgetData<int>('font', a.font.toSigned(32));
    await HomeWidget.saveWidgetData<int>('fontMuted', a.fontMuted.toSigned(32));
  }

  @override
  Future<void> update({
    required WidgetAppearance appearance,
    required String day,
    required String distance,
    required String label,
    required (String label, String distance, String sub) newDay,
    required bool rtl,
    required String sub,
  }) async {
    try {
      await HomeWidget.saveWidgetData<String>('label', label);
      await HomeWidget.saveWidgetData<String>('distance', distance);
      await HomeWidget.saveWidgetData<String>('sub', sub);
      await HomeWidget.saveWidgetData<String>('walkDay', day);
      await HomeWidget.saveWidgetData<String>('walkNewDayLabel', newDay.$1);
      await HomeWidget.saveWidgetData<String>('walkNewDayDistance', newDay.$2);
      await HomeWidget.saveWidgetData<String>('walkNewDaySub', newDay.$3);
      await HomeWidget.saveWidgetData<bool>('rtl', rtl);
      await _saveAppearance(appearance);
      await HomeWidget.updateWidget(name: 'NurWidget', qualifiedAndroidName: 'com.darian.nur.NurWidgetProvider');
    } catch (e) {
      debugPrint('Could not update the home screen widget: $e');
    }
  }

  @override
  Future<void> updatePrayerTimes({
    required WidgetAppearance appearance,
    required List<DateTime> at,
    required String countdownFormat,
    required String dhuhrLabel,
    required String heroCaption,
    required String jumuahLabel,
    required double? lat,
    required double? lng,
    required String nowCaption,
    required String offText,
    required bool on,
    required String params,
    required List<(String, String)> rows,
    required bool rtl,
    required DateTime? tomorrowFajr,
  }) async {
    try {
      await HomeWidget.saveWidgetData<bool>('prayerOn', on);
      await HomeWidget.saveWidgetData<String>('prayerOffText', offText);
      await HomeWidget.saveWidgetData<String>('prayerHeroCaption', heroCaption);
      await HomeWidget.saveWidgetData<String>('prayerNowCaption', nowCaption);
      await HomeWidget.saveWidgetData<String>('prayerCountdownFormat', countdownFormat);
      await HomeWidget.saveWidgetData<bool>('rtl', rtl);
      await _saveAppearance(appearance);
      for (var i = 0; i < rows.length; i++) {
        await HomeWidget.saveWidgetData<String>('prayerLabel$i', rows[i].$1);
        await HomeWidget.saveWidgetData<String>('prayerTime$i', rows[i].$2);
      }
      for (var i = 0; i < at.length; i++) {
        await HomeWidget.saveWidgetData<int>('prayerAt$i', at[i].millisecondsSinceEpoch);
      }
      await HomeWidget.saveWidgetData<int>('prayerTomorrowFajrAt', tomorrowFajr?.millisecondsSinceEpoch ?? -1);
      await HomeWidget.saveWidgetData<String>('prayerLat', lat?.toString() ?? '');
      await HomeWidget.saveWidgetData<String>('prayerLng', lng?.toString() ?? '');
      await HomeWidget.saveWidgetData<String>('prayerParams', params);
      await HomeWidget.saveWidgetData<String>('prayerLabelDhuhr', dhuhrLabel);
      await HomeWidget.saveWidgetData<String>('prayerLabelJumuah', jumuahLabel);
      await HomeWidget.updateWidget(name: 'NurPrayerWidget', qualifiedAndroidName: 'com.darian.nur.NurPrayerWidgetProvider');
    } catch (e) {
      debugPrint('Could not update the prayer times widget: $e');
    }
  }

  @override
  Future<bool> prayerWidgetOnHome() => _ask('isPrayerWidgetAdded', 'query the prayer widget state');

  @override
  Future<bool> pinPrayerWidget() => _ask('pinPrayerWidget', 'request a widget pin');

  @override
  Stream<void> get prayerWidgetTapped async* {
    bool prayer(Uri? uri) => uri?.scheme == 'nur' && uri?.host == 'prayer';
    try {
      if (prayer(await HomeWidget.initiallyLaunchedFromHomeWidget())) yield null;
      yield* HomeWidget.widgetClicked.where(prayer).map((_) {});
    } catch (e) {
      debugPrint('Could not tell whether the prayer widget was tapped: $e');
    }
  }

  Future<bool> _ask(String method, String what) async {
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } catch (e) {
      debugPrint('Could not $what: $e');
      return false;
    }
  }
}
