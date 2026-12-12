// Settings: language, your daily light, your stride, the one optional reminder, usual places, prayer
// times, the widget's look, where steps and the place come from, help, and your data.
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/hijri.dart';
import '../core/light.dart';
import '../core/sun_times.dart';
import '../dev_tools.dart';
import '../store.dart';
import 'location_access.dart';
import 'night_skies.dart';
import 'number_field.dart';
import 'pin_widget_row.dart';
import 'places_ui.dart';
import 'step_access.dart';
import 'support_ui.dart';
import 'theme.dart';
import 'theme_picker.dart';
import 'words.dart';

/// Where Settings opens scrolled to.
enum SettingsAnchor { places }

void showSettings(BuildContext context, {SettingsAnchor? anchor}) => showNightSheet<void>(context, (_) => _Settings(anchor));

const goals = [1000, 2000, 3000, 5000, 8000];

/// Also in android/…/PrivacyActivity.kt (Health Connect opens it).
const privacyUrl = 'https://darian7b7.github.io/nur/privacy.html';

class _Settings extends StatefulWidget {
  const _Settings(this.anchor);

  final SettingsAnchor? anchor;

  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  final _placesKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      StoreScope.of(context).checkAccess();
      final places = _placesKey.currentContext;
      if (widget.anchor == SettingsAnchor.places && places != null) {
        Scrollable.ensureVisible(places, alignment: 0.1, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _onToggleCountOnlyOutdoor(bool on) async {
    final outcome = await activateOutdoorFilter(context, on);
    if (outcome == ActivateOutcome.permissionRefused && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l.placesNeedLocation)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    const muted = creamMuted;
    Widget heading(String s) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        s.toUpperCase(),
        style: TextStyle(color: muted, fontSize: 12, letterSpacing: context.lang == 'ar' ? 0 : 1.6, fontWeight: FontWeight.w700),
      ),
    );
    Widget card(Widget child) => RepaintBoundary(child: SheetCard(child: child));
    Widget toggle(bool value, ValueChanged<bool> onChanged, String title, String subtitle) => SwitchListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      value: value,
      activeThumbColor: gold,
      onChanged: onChanged,
      title: Text(
        title,
        style: const TextStyle(color: cream, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle, style: TextStyle(color: muted, height: 1.35)),
    );
    final customGoal = store.goal > goals.last;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hold "Settings": the welcome pages again at the next start (developer builds only).
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: devTools
                  ? () {
                      store.replayOnboarding();
                      ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('Onboarding will replay next launch. Close and reopen Nūr.')));
                    }
                  : null,
              child: Text(
                l.settings,
                style: const TextStyle(color: cream, fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ),
            heading(l.language),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (id, name) in [
                  ('system', l.languagePhone),
                  ('en', 'English'),
                  ('ar', 'العربية'),
                  ('de', 'Deutsch'),
                  ('ru', 'Русский'),
                ])
                  sheetChip(name, store.language == id, () => store.setLanguage(id)),
              ],
            ),
            heading(l.yourDailyLight),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in goals) sheetChip(context.dist(g), store.goal == g, () => store.setGoal(g)),
                sheetChip(l.moreGoal, customGoal, () {
                  if (!customGoal) store.setGoal(10000);
                }),
              ],
            ),
            // More: 10 to 30 km, a kilometre at a time.
            if (customGoal)
              Slider(
                value: (store.goal / 1000).clamp(10, 30).toDouble(),
                min: 10,
                max: 30,
                divisions: 20,
                activeColor: gold,
                label: context.dist(store.goal),
                onChanged: (v) => store.setGoal(v.round() * 1000),
              ),
            const SizedBox(height: 6),
            Text(l.dailyLightNote, style: TextStyle(color: muted, fontSize: 13)),
            heading(l.yourHeight),
            HeightPicker(ink: cream, muted: muted),
            Text(l.strideNote('${store.strideCm}'), style: TextStyle(color: muted, fontSize: 13)),
            heading(l.dailyReminder),
            card(
              Column(
                children: [
                  toggle(store.remind, (v) => store.setReminder(on: v), l.remindMe, l.remindNote),
                  if (store.reminderRefused)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(l.notificationsOff, style: TextStyle(color: muted)),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: gold),
                            onPressed: openAppSettings,
                            child: Text(l.openSettings),
                          ),
                        ],
                      ),
                    ),
                  if (store.remind) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          sheetChip(l.fixedTime, !store.remindAfterDawn, () => store.setRemindAfterDawn(false)),
                          sheetChip(l.afterDhuhr, store.remindAfterDawn, () => store.setRemindAfterDawn(true)),
                        ],
                      ),
                    ),
                    if (!store.remindAfterDawn)
                      ListTile(
                        title: Text(l.time, style: const TextStyle(color: cream)),
                        trailing: Text(
                          _hhmm(store.remindAt),
                          style: const TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(hour: store.remindAt ~/ 60, minute: store.remindAt % 60),
                          );
                          if (t != null) await store.setReminder(at: t.hour * 60 + t.minute);
                        },
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(_reminderText(context, store), style: TextStyle(color: muted, height: 1.35)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Column(
              key: _placesKey,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading(l.onlyOutdoor),
                card(
                  Column(
                    children: [
                      toggle(store.countOnlyOutdoor, _onToggleCountOnlyOutdoor, l.onlyOutdoor, l.onlyOutdoorNote),
                      if (store.countOnlyOutdoor) ...[
                        const PrecisionBanner(),
                        const Padding(padding: EdgeInsets.fromLTRB(8, 0, 8, 12), child: PlacesSection()),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            heading(l.prayerTimes),
            card(
              Column(
                children: [
                  toggle(store.showPrayerTimes, store.setShowPrayerTimes, l.showPrayerTimes, l.prayerTimesNote),
                  if (store.showPrayerTimes && store.lat != null && store.lng != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: _PrayerTimes(muted: muted),
                    ),
                  toggle(store.showHijriDate, store.setShowHijriDate, l.showHijriDate, l.hijriNote),
                  if (store.showHijriDate)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Align(alignment: Alignment.centerLeft, child: _HijriDate()),
                    ),
                  toggle(store.showIshraq, store.setShowIshraq, l.showIshraq, l.ishraqNote),
                ],
              ),
            ),
            heading(l.widgetAppearance),
            card(
              Column(
                children: [
                  PinPrayerWidgetRow(ink: cream, muted: muted),
                  const Padding(padding: EdgeInsets.fromLTRB(16, 4, 16, 16), child: ThemePicker()),
                ],
              ),
            ),
            // Premium, someday: developer builds only for now (unlocked in Diagnostics). Not translated yet.
            if (devTools) ...[heading('Night skies · dev'), card(const NightSkyPicker())],
            heading(l.yourSteps),
            card(
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: StepAccess(ink: cream, muted: muted),
              ),
            ),
            heading(l.locationTitle),
            card(Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: const LocationAccess())),
            heading(l.helpAndContact),
            const RepaintBoundary(child: SupportSection()),
            heading(l.aboutNur),
            Text(l.aboutNote, style: TextStyle(color: muted, height: 1.4)),
            heading(l.yourData),
            Text(l.dataNote, style: TextStyle(color: muted, height: 1.4)),
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: gold, padding: EdgeInsets.zero),
              onPressed: () => launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication),
              child: Text(l.privacyPolicy),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: cream.withValues(alpha: 0.8), padding: EdgeInsets.zero),
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: Text(l.forgetTitle),
                    content: Text(l.forgetBody),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(l.keep)),
                      FilledButton(onPressed: () => Navigator.of(d).pop(true), child: Text(l.forget)),
                    ],
                  ),
                );
                if (yes == true) store.forgetAll();
              },
              child: Text(l.forgetAllWalks),
            ),
          ],
        ),
      ),
    );
  }
}

String _hhmm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

/// "Next: today around 17:00." and, when not today, why not.
String _reminderText(BuildContext context, Store store) {
  final time = _hhmm(store.remindAtNow());
  return switch (store.reminderNext()) {
    null => '',
    ReminderNext.today => context.l.reminderToday(time),
    ReminderNext.passed => context.l.reminderPassed(time),
    ReminderNext.full => context.l.reminderFull(time),
  };
}

/// Today's prayer times, the angels' note, and the Ishrāq line when chosen.
class _PrayerTimes extends StatelessWidget {
  const _PrayerTimes({required this.muted});

  final Color muted;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    final t = store.todaySunTimes;
    if (t == null) return const SizedBox.shrink();
    Widget row(String name, DateTime at) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(name, style: const TextStyle(color: cream)),
          ),
          Text(
            hhmm(at),
            style: const TextStyle(color: gold, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    final note = TextStyle(color: muted, fontSize: 12, height: 1.35);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(l.prayerFajr, t.fajr),
        row(l.prayerSunrise, t.sunrise),
        row(l.prayerDhuhr, t.dhuhr),
        row(l.prayerAsr, t.asr),
        row(l.prayerMaghrib, t.maghrib),
        row(l.prayerIsha, t.isha),
        const SizedBox(height: 8),
        Text(l.angelsNote, style: note),
        if (store.showIshraq) ...[
          const SizedBox(height: 6),
          // Ishrāq: from Fajr until a quarter of an hour after sunrise.
          Text(l.ishraqLine(hhmm(t.fajr), hhmm(t.sunrise.add(const Duration(minutes: 15)))), style: note),
        ],
      ],
    );
  }
}

/// "28 Jumada al-thani 1448".
class _HijriDate extends StatelessWidget {
  const _HijriDate();

  @override
  Widget build(BuildContext context) {
    final h = hijriDate(DateTime.now());
    return Text(
      '${h.day} ${hijriMonthName(h.month, context.lang)} ${h.year}',
      style: const TextStyle(color: cream, fontWeight: FontWeight.w700),
    );
  }
}

/// Your height, for the length of a step: a slider, and a box to type it in (130 to 210 cm).
class HeightPicker extends StatelessWidget {
  const HeightPicker({super.key, required this.ink, required this.muted});

  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final height = (store.strideCm / 0.415).round();
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: height.clamp(130, 210).toDouble(),
            min: 130,
            max: 210,
            divisions: 80,
            activeColor: gold,
            label: context.l.cm('$height'),
            onChanged: (v) {
              FocusScope.of(context).unfocus();
              store.setStride(strideFor(v.round()));
            },
          ),
        ),
        SizedBox(
          width: 76,
          child: NumberField(
            value: height,
            unit: context.l.cm('').trim(),
            min: 130,
            max: 210,
            onChanged: (h) => store.setStride(strideFor(h)),
            ink: ink,
            muted: muted,
          ),
        ),
      ],
    );
  }
}
