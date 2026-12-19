// What Nūr remembers, on the phone only: your goal, your stride, the light you found, how far you
// walked each day, and for the outdoor filter whether you were at your places (never where you were).
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clock.dart';
import 'core/home_habits.dart';
import 'core/light.dart';
import 'core/names.dart';
import 'core/qibla.dart';
import 'core/sun_times.dart';
import 'core/walk_timeline.dart';
import 'core/widget_theme.dart';
import 'credit_log.dart';
import 'dev_tools.dart';
import 'home_screen_widget.dart';
import 'location.dart';
import 'place_gate.dart';
import 'places.dart';
import 'premium.dart';
import 'l10n/app_localizations.dart';
import 'reminder.dart';
import 'steps.dart';

part 'store_steps.dart';

/// Everything Nūr remembers and does, on the phone. Your steps, and which of them count, are in
/// store_steps.dart; here are the rest: settings, the light you found, prayer times, the place for
/// them, reminders and widgets.
class Store extends ChangeNotifier with _Steps {
  Store(
    this._prefs, {
    required this.steps,
    this.reminder,
    HomeScreenWidget? homeWidget,
    LocationSource? location,
    Places? places,
    LocationGate? gate,
  }) : homeWidget = homeWidget ?? RealHomeScreenWidget(),
       location = location ?? PhoneLocation(),
       places = places ?? Places(null, []),
       _gate = gate ?? LocationGate() {
    try {
      _read();
    } catch (e) {
      debugPrint('Could not read saved data: $e'); // damaged: start fresh rather than crash
    }
    unawaited(_readTimeZone());
  }

  static const _key = 'nur.v1';
  final SharedPreferences? _prefs;
  @override
  final Steps steps;
  final Reminder? reminder;

  /// The home screen widgets (a fake in tests).
  final HomeScreenWidget homeWidget;

  /// Where the phone is, when allowed (a fake in tests).
  @override
  final LocationSource location;

  /// Your usual places, and the precise fix that tells whether you're at one.
  @override
  final Places places;
  @override
  final LocationGate _gate;

  static Future<Store> load({
    required Steps steps,
    Reminder? reminder,
    HomeScreenWidget? homeWidget,
    LocationSource? location,
    Places? places,
    LocationGate? gate,
  }) async {
    final pinned = places ?? await Places.load();
    if (!CreditLog.keep) unawaited(CreditLog.clear()); // one an older Nūr kept
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('Storage unavailable: $e'); // Nūr still opens, it just won't remember
    }
    return Store(prefs, steps: steps, reminder: reminder, homeWidget: homeWidget, location: location, places: pinned, gate: gate);
  }

  bool welcomed = false;

  static const languages = ['en', 'ar', 'de', 'ru'];

  /// The app's language: 'system' (the phone's) or one of [languages].
  String language = 'system';

  /// The language in use: the one chosen, else the phone's if Nūr has it, else English.
  String get lang {
    if (language != 'system') return language;
    final phone = SchedulerBinding.instance.platformDispatcher.locale.languageCode;
    return languages.contains(phone) ? phone : 'en';
  }

  /// Today's prayer times where you are, or null without a place.
  PrayerTimes? get todaySunTimes => prayerTimesWith(Clock.now());

  /// [day]'s prayer times where you are as chosen, or by [method] and [asr] instead (to show what
  /// another choice would give); null without a place.
  PrayerTimes? prayerTimesWith(DateTime day, {PrayerMethod? method, int? asr}) {
    final (la, ln) = (lat, lng);
    if (la == null || ln == null) return null;
    return prayerTimesFor(day, la, ln, method: method ?? prayerMethod, asr: asr ?? asrShadow, adjust: prayerAdjust);
  }

  /// The calculation method chosen, or null: the one for the area ([prayerMethod]).
  String? prayerMethodId;

  /// The phone's time zone ("Europe/Istanbul"), for the method of the area; null if unknown.
  String? timeZoneId;

  /// Asr when a shadow is once (the Shafi'i, Maliki and Hanbali schools) or twice (Hanafi) its length.
  int asrShadow = 1;

  /// Minutes added to Fajr, Dhuhr, Asr, Maghrib and Isha, to match the mosque.
  List<int> prayerAdjust = const [0, 0, 0, 0, 0];

  /// The method the times use: the one chosen, else the area's.
  PrayerMethod get prayerMethod => prayerMethods.where((m) => m.id == prayerMethodId).firstOrNull ?? methodForArea(timeZoneId, lat, lng);

  /// The method chosen ([id]), or null for the area's.
  void setPrayerMethod(String? id) {
    prayerMethodId = prayerMethods.any((m) => m.id == id) ? id : null;
    _save();
  }

  void setAsrShadow(int shadow) {
    asrShadow = shadow == 2 ? 2 : 1;
    _save();
  }

  /// [prayer] (0 Fajr … 4 Isha) moved to [minutes] (within an hour either way).
  void setPrayerAdjust(int prayer, int minutes) {
    prayerAdjust = [for (final (i, m) in prayerAdjust.indexed) i == prayer ? minutes.clamp(-60, 60) : m];
    _save();
  }

  void resetPrayerAdjust() {
    prayerAdjust = const [0, 0, 0, 0, 0];
    _save();
  }

  /// The phone's time zone, again (Nūr opened, or back in front: it may have travelled).
  Future<void> _readTimeZone() async {
    final zone = await location.timeZone();
    if (zone == timeZoneId) return;
    timeZoneId = zone;
    if (prayerMethodId == null) {
      _lastPrayerWidgetPush = null;
      _pushPrayerWidgetUpdate();
      notifyListeners();
    }
  }

  /// When Nūr first saw this part of the day (fajr, duha, asr, maghrib, night) today, and the steps then.
  ({String day, String hour, int steps})? _hourStart;

  /// The light of the hour: after 400 steps within a part of the day (also the last third of the
  /// night, before Fajr), its verse or hadith is found. Returns it, or nothing.
  @override
  List<Light> _hourLight() {
    final t = todaySunTimes;
    final now = Clock.now();
    final hour = t == null ? null : hourOf(now, t);
    if (hour == null) return const [];
    final day = dayKey(now);
    final start = _hourStart;
    if (start == null || start.day != day || start.hour != hour) {
      _hourStart = (day: day, hour: hour, steps: stepsToday);
      return const [];
    }
    if (stepsToday - start.steps < 400) return const [];
    final light = hourLightFor(hour, now, seenBefore);
    if (light == null || found.containsKey(light.id)) return const [];
    found = {...found, light.id: day};
    _save();
    return [light];
  }

  /// The day the "pin a place" question came up, "done" once answered (or a place was pinned), or null
  /// before it is due.
  @override
  String? placesHintDay;

  /// Asked once, until answered, while there is no place and the outdoor filter is off.
  bool get showPlacesHint => placesHintDay != null && placesHintDay != 'done' && !countOnlyOutdoor && places.all.isEmpty;

  /// Due from the third day with Nūr (not while it is new), without places or the outdoor filter.
  bool get _placesHintDue => !countOnlyOutdoor && places.all.isEmpty && (installDay == null || Store.gapDays(installDay!, _today) >= 2);

  void placesHintDone() {
    placesHintDay = 'done';
    _save();
  }

  /// The welcome pages again at the next start (long press on "Settings").
  void replayOnboarding() {
    welcomed = false;
    _save();
  }

  void setLanguage(String l) {
    language = l;
    _save();
    planReminder(); // the reminder speaks the new language too
  }

  /// Today's light, in metres.
  int goal = 2000;
  @override
  int strideCm = 75;

  /// Notifications were refused when the reminder was turned on.
  bool reminderRefused = false;

  /// One quiet reminder a day at [remindAt] (minutes of the day), off unless chosen; or, with
  /// [remindAfterDawn] and a place, 10 minutes after Dhuhr.
  bool remind = false;
  int remindAt = 17 * 60;
  bool remindAfterDawn = false;

  /// Metres walked each day: day key → metres (the most seen that day).
  @override
  Map<String, int> days = {};

  /// Lights found: id → the day first found.
  Map<String, String> found = {};

  /// Lights found again today (found first on an earlier day, on today's path again): id → today, so
  /// each comes once a day.
  Map<String, String> foundAgain = {};

  /// Lights found today for the first time and not opened yet (ids), and the day they are of: Today's
  /// card has a gold edge while it shows one. Nothing opens by itself.
  List<String> newLights = const [];
  String? newLightsDay;

  /// [l] was found today for the first time and not opened yet.
  bool isNew(Light l) => newLightsDay == _today && newLights.contains(l.id);

  /// [lights] were just found for the first time: new until opened.
  void _markNew(Iterable<Light> lights) {
    final today = _today;
    final kept = newLightsDay == today ? newLights : const <String>[];
    newLights = [
      ...kept,
      for (final l in lights)
        if (!kept.contains(l.id)) l.id,
    ];
    newLightsDay = today;
  }

  /// The names of Allah met, one on each day you reach your full light (not on a hard day), in their
  /// order: the days they came. After the 99th they come again from the first.
  List<String> nameDays = const [];
  String? nameReadOn;

  /// How many of the 99 names you have met.
  int get namesMet => min(nameDays.length, names99.length);

  /// Today's name, its index in names99: once today's full light is reached.
  int? get nameToday => nameDays.isNotEmpty && nameDays.last == _today ? (nameDays.length - 1) % names99.length : null;

  /// Today's name is new: not opened yet (Today's card has a gold edge).
  bool get isNewName => nameToday != null && nameReadOn != _today;

  /// Today's name was opened.
  void readName() {
    if (!isNewName) return;
    nameReadOn = _today;
    _save();
  }

  /// [l] was opened: no longer new.
  void opened(Light l) {
    if (!newLights.contains(l.id)) return;
    newLights = [...newLights.where((id) => id != l.id)];
    _save();
  }

  /// [l] was found first on an earlier day: found today, it is found again.
  bool foundBefore(Light l) => found[l.id] != null && found[l.id] != _today;

  /// Today was marked a hard day: the goal is just to step outside.
  String? hardDayOn;

  /// The prayer times on Today and on their widget (needs a location).
  bool showPrayerTimes = false;

  /// Developer builds only (dev_tools.dart): what was bought (premium.dart: product id → the day), to
  /// try what will be sold later. Given up again: the widgets show the Night theme; the choices are kept.
  Map<String, String> owned = {};

  /// The widgets' look: a theme from widgetThemes, how see-through the background and the panel are,
  /// and the custom theme's own colours.
  String widgetThemeId = 'night';
  double widgetBackgroundOpacity = 1;
  double widgetPanelOpacity = 0.6;
  int? customWidgetBackground;
  int? customWidgetPanel;
  int? customWidgetFont;

  /// The one place kept for the prayer times and the Qibla: where, since when, and the phone's time
  /// zone then (a new zone means travel: look again).
  double? lat;
  double? lng;
  DateTime? locationAt;
  String? locationZone;

  /// The location may be read (null until asked).
  @override
  bool? locationAllowed;

  /// Health Connect can be minutes behind the step counter: steps it may still place wait this long
  /// before Today asks about them.
  static Duration healthConnectGrace = const Duration(minutes: 20);

  /// How long Today shows many metres counting up; how soon a place check that found no fix tries again.
  static Duration justAddedShownFor = const Duration(seconds: 4);
  static Duration noFixRetryDelay = const Duration(seconds: 2);

  /// The longest a place check may look for a fix (it follows the phone's position for 90 seconds at
  /// most): past it, no fix. One the phone never answers can't hold up every later check.
  static Duration placeCheckLimit = const Duration(minutes: 2);

  static String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  String get _today => dayKey(Clock.now());

  /// The lights found before today (the day's path prefers new ones).
  Set<String> get seenBefore => {
    for (final e in found.entries)
      if (e.value != _today) e.key,
  };

  @override
  int get todayMetres => days[_today] ?? 0;
  bool get isHardDay => hardDayOn == _today;

  /// The goal for today: just outside the door on a hard day.
  int get todayGoal => isHardDay ? hardDayMetres : goal;

  /// 0 at dawn, 1 when today's goal is reached (can go beyond).
  double get progress => todayMetres / max(1, todayGoal);

  /// Days this month with a walk.
  int get daysOutThisMonth {
    final month = _today.substring(0, 8); // "2026-12-"
    return days.entries.where((e) => e.key.startsWith(month) && e.value > 0).length;
  }

  /// The most metres in one day.
  int get bestDay => days.values.fold(0, max);

  /// The most metres in one week (Monday to Sunday).
  int get bestWeek {
    final weeks = <String, int>{};
    for (final e in days.entries) {
      final d = DateTime.tryParse(e.key);
      if (d == null) continue;
      final monday = dayKey(DateTime(d.year, d.month, d.day - (d.weekday - 1)));
      weeks[monday] = (weeks[monday] ?? 0) + e.value;
    }
    return weeks.values.fold(0, max);
  }

  double get totalKm => days.values.fold(0, (s, m) => s + m) / 1000;

  /// Metres for each of the last 7 days, oldest first.
  List<int> lastWeek([DateTime? now]) {
    final n = now ?? Clock.now();
    return [for (var i = 6; i >= 0; i--) days[dayKey(DateTime(n.year, n.month, n.day - i))] ?? 0];
  }

  /// Whole days from [from] to [to] (day keys), or -1.
  @visibleForTesting
  static int gapDays(String from, String to) {
    final a = DateTime.tryParse(from), b = DateTime.tryParse(to);
    if (a == null || b == null) return -1;
    // In UTC: the night a clock goes forward is 23 hours, which would make 0 days.
    return DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }

  @override
  void dispose() {
    stopLive();
    _justAddedTimer?.cancel();
    super.dispose();
  }

  /// Today's steps are [n]: keeps the most, and finds the light on the way. Returns what is new.
  @override
  List<Light> setTodaySteps(int n) {
    final m = metresFor(n, strideCm);
    if (m > todayMetres || placeFilterLive) days = {...days, _today: m};
    final today = _today;
    final onPath = [
      ...foundToday(todayMetres, Clock.now(), goal, seenBefore),
      if (isHardDay && todayMetres >= hardDayMetres) hardDayFor(Clock.now()),
    ];
    final fresh = <Light>[
      for (final l in [...onPath, ...foundLong(totalKm)])
        if (!found.containsKey(l.id)) l,
    ];
    // Found on an earlier day, on today's path again: found again, once today (the long path's, once).
    final again = [
      for (final l in onPath)
        if (foundBefore(l) && foundAgain[l.id] != today) l,
    ];
    if (fresh.isNotEmpty) found = {...found, for (final l in fresh) l.id: today};
    if (again.isNotEmpty) {
      foundAgain = {
        for (final e in foundAgain.entries)
          if (e.value == today) e.key: e.value,
        for (final l in again) l.id: today,
      };
    }
    if (fresh.isNotEmpty) _markNew(fresh); // found again: not new
    fresh.addAll(again);
    if (!isHardDay && todayMetres >= goal && (nameDays.isEmpty || nameDays.last != today)) nameDays = [...nameDays, today];
    if (placesHintDay == null && _placesHintDue) placesHintDay = _today;
    _save();
    return fresh;
  }

  /// Out in the rain: today's light for rain is found.
  void wentOutInRain() {
    final rain = rainFor(Clock.now());
    if (found.containsKey(rain.id)) return;
    found = {...found, rain.id: _today};
    _save();
  }

  /// On: today's goal is just outside the door. Walked that far already, its light is found now (returned).
  List<Light> setHardDay(bool on) {
    hardDayOn = on ? _today : null;
    final fresh = setTodaySteps(stepsForGoal);
    notifyListeners();
    return fresh;
  }

  void setGoal(int metres) {
    goal = metres;
    _save();
  }

  void setStride(int cm) {
    strideCm = cm.clamp(40, 120);
    _save();
  }

  void welcome() {
    welcomed = true;
    _save();
  }

  Future<void> setReminder({bool? on, int? at}) async {
    remind = on ?? remind;
    remindAt = at ?? remindAt;
    reminderRefused = false;
    if (remind && reminder != null && !await reminder!.requestPermission()) {
      remind = false;
      reminderRefused = true;
    }
    _save();
    await planReminder();
  }

  Future<void> setRemindAfterDawn(bool on) async {
    remindAfterDawn = on;
    _save();
    await planReminder();
  }

  /// [p] is yours: bought, or in Everything; Everything also with all three of the others. Never in a
  /// Google Play build (devTools is off there).
  bool owns(Product p) =>
      devTools &&
      (owned.containsKey(p.id) ||
          owned.containsKey(Product.all.id) ||
          p == Product.all && singleProducts.every((q) => owned.containsKey(q.id)));

  /// Everything is yours: the supporter mark beside Nūr's name.
  bool get supporter => owns(Product.all);

  /// The day you became a supporter: Everything bought, or the set completed.
  DateTime? get supporterSince {
    if (!supporter) return null;
    final set = singleProducts.every((q) => owned.containsKey(q.id)) ? ([for (final q in singleProducts) owned[q.id]!]..sort()).last : null;
    final day = [?owned[Product.all.id], ?set].reduce((a, b) => a.compareTo(b) < 0 ? a : b);
    return DateTime.tryParse(day);
  }

  void setOwned(Product p, bool on) {
    on ? owned.putIfAbsent(p.id, () => _today) : owned.remove(p.id);
    _save();
  }

  /// When the reminder comes today (minutes of the day): 10 minutes after Dhuhr, or [remindAt].
  int remindAtNow([DateTime? now]) {
    final dhuhr = remindAfterDawn ? prayerTimesWith(now ?? Clock.now())?.dhuhr : null;
    if (dhuhr == null) return remindAt;
    return (dhuhr.hour * 60 + dhuhr.minute + 10) % (24 * 60);
  }

  /// Why the next reminder comes when it does (the words are in the language files).
  ReminderNext? reminderNext([DateTime? now]) {
    final next = nextReminder(now);
    if (next == null) return null;
    final n = now ?? Clock.now();
    if (next.day == n.day) return ReminderNext.today;
    return progress >= 1 ? ReminderNext.full : ReminderNext.passed;
  }

  /// When the next reminder comes, or null when it is off.
  DateTime? nextReminder([DateTime? now]) {
    if (!remind) return null;
    final n = now ?? Clock.now();
    final at = remindAtNow(n);
    final today = DateTime(n.year, n.month, n.day, at ~/ 60, at % 60);
    return today.isAfter(n) && progress < 1 ? today : DateTime(n.year, n.month, n.day + 1, at ~/ 60, at % 60);
  }

  /// Plans the daily reminder again (call on start): none on days the goal is already reached.
  Future<void> planReminder() async {
    try {
      final l = lookupL(Locale(lang));
      await reminder?.plan(
        remind ? remindAtNow() : null,
        skipToday: progress >= 1,
        title: l.appTitle,
        lines: [l.reminder0, l.reminder1, l.reminder2, l.reminder3, l.reminder4, l.reminder5, l.reminder6],
        channel: l.dailyReminder,
      );
    } catch (e) {
      debugPrint('Could not plan the reminder: $e');
    }
  }

  /// The widgets' theme as shown: a premium one, or your own colours, only while it is yours.
  String get widgetThemeShown {
    final t = widgetThemeById(widgetThemeId);
    final yours = t.custom ? owns(Product.custom) : !t.premium || owns(Product.colours);
    return yours ? widgetThemeId : 'night';
  }

  WidgetAppearance get _widgetAppearance => resolveWidgetAppearance(
    widgetThemeShown,
    customBg: customWidgetBackground,
    customFont: customWidgetFont,
    customPanel: customWidgetPanel,
    bgOpacity: widgetBackgroundOpacity,
    panelOpacity: widgetPanelOpacity,
  );

  void setWidgetAppearance({String? theme, double? backgroundOpacity, double? panelOpacity}) {
    if (theme != null) widgetThemeId = theme;
    widgetBackgroundOpacity = backgroundOpacity ?? widgetBackgroundOpacity;
    widgetPanelOpacity = panelOpacity ?? widgetPanelOpacity;
    _save();
  }

  /// Your own colours for the widgets (ARGB); null keeps one as it is.
  void setCustomWidgetColours({int? background, int? panel, int? font}) {
    customWidgetBackground = background ?? customWidgetBackground;
    customWidgetPanel = panel ?? customWidgetPanel;
    customWidgetFont = font ?? customWidgetFont;
    _save();
  }

  /// Prayer times on: only with a location.
  Future<void> setShowPrayerTimes(bool on) async {
    showPrayerTimes = on && await _ensureLocation();
    _save();
  }

  String get _zone => Clock.now().timeZoneName;

  /// Precise location is on (approximate can't tell usual places apart).
  Future<bool> locationIsPreciseEnough() => _gate.precisionAvailable();

  /// A precise fix for pinning the place you are at.
  Future<LocationFix?> readLocationForPin() => _gate.read();

  Future<bool> ensureLocationPermission() async {
    final ok = await location.allow();
    locationAllowed = ok;
    return ok;
  }

  /// A location to work with: the kept one, or a first one now. False if not allowed or not found.
  Future<bool> _ensureLocation() => lat == null ? updateLocation() : ensureLocationPermission();

  Future<void> allowLocation() async {
    await _ensureLocation();
    _save();
  }

  /// "Update location": a new fix now, wherever it is. False if it couldn't be read.
  Future<bool> updateLocation() async {
    if (!await ensureLocationPermission()) return false;
    final fix = await location.current();
    if (fix == null) return false;
    _setLocation(fix.$1, fix.$2, Clock.now());
    return true;
  }

  void forgetLocation() {
    lat = null;
    locationAt = null;
    lng = null;
    _save();
  }

  void _setLocation(double lat, double lng, DateTime at) {
    this.lat = lat;
    this.lng = lng;
    locationAt = at;
    locationZone = _zone;
    _save();
    planReminder();
  }

  /// When travelling, the kept place follows: from the place the phone already knows, or a new fix
  /// after a change of time zone. Without tracking: only this one place is kept. No place yet, but
  /// location allowed (for your places, say): the place the phone already knows, if it is from the
  /// last day and good to 5 km, so the sky shows the real sun and moon without turning on the prayer
  /// times. No new fix for that: it could bring up Android's "turn on location" each time Nūr opens.
  @override
  Future<void> followLocation() async {
    if (!await location.allowed()) return;
    final last = await location.lastKnown();
    if (lat == null) {
      if (last != null && last.accuracyM <= 5000 && Clock.now().difference(last.at) <= const Duration(days: 1)) {
        _setLocation(last.lat, last.lng, last.at);
      }
      return;
    }
    if (last != null && _follow(last.lat, last.lng, last.at, last.accuracyM)) return;
    final zone = _zone;
    if (zone == locationZone) return;
    final before = locationZone;
    locationZone = zone;
    _save();
    if (before == null) return;
    final fix = await location.current();
    if (fix != null) _follow(fix.$1, fix.$2, Clock.now(), 0);
  }

  /// Takes [lat], [lng] (seen at [at], to [accuracyM]) as the new place if it is a day fresh, newer
  /// than the kept one, and clearly more than 10 km from it.
  @override
  bool _follow(double lat, double lng, DateTime at, double accuracyM) {
    final (keptLat, keptLng) = (this.lat, this.lng);
    if (keptLat == null || keptLng == null) return false;
    if (accuracyM > 5000 || Clock.now().difference(at) > const Duration(days: 1)) return false;
    if (locationAt != null && !at.isAfter(locationAt!)) return false;
    if (haversineM(keptLat, keptLng, lat, lng) <= accuracyM + 10000) return false;
    _setLocation(lat, lng, at);
    return true;
  }

  /// What the widgets show last, so they are only written when something changed.
  Object? _lastWidgetPush;
  Object? _lastPrayerWidgetPush;

  /// The widgets as they are now, at once (Nūr back in front: the day may have turned).
  Future<void> refreshWidgets() async {
    unawaited(_readTimeZone());
    _lastWidgetPush = null;
    _lastPrayerWidgetPush = null;
    _pushWidgetUpdate();
    _pushPrayerWidgetUpdate();
  }

  void _pushWidgetUpdate() {
    final l = lookupL(Locale(lang));
    final appearance = _widgetAppearance;
    String dist(num metres) => distanceText(metres, m: l.unitM, km: l.unitKm);
    final newDaySub = l.ofGoal(dist(goal));
    final label = isHardDay ? l.hardDayHeading : (progress >= 1 ? l.fullLightToday : l.todaysLight);
    final push = (label, dist(todayMetres), l.ofGoal(dist(todayGoal)), appearance, dayKey(Clock.now()), newDaySub, lang);
    if (push == _lastWidgetPush) return;
    _lastWidgetPush = push;
    homeWidget.update(
      appearance: appearance,
      day: push.$5,
      distance: push.$2,
      label: push.$1,
      newDay: (l.todaysLight, dist(0), newDaySub),
      rtl: lang == 'ar',
      sub: push.$3,
    );
  }

  void _pushPrayerWidgetUpdate() {
    final l = lookupL(Locale(lang));
    final appearance = _widgetAppearance;
    final now = Clock.now();
    final t = showPrayerTimes ? prayerTimesWith(now) : null;
    var at = const <DateTime>[];
    var rows = const <(String, String)>[];
    DateTime? tomorrowFajr;
    if (t != null) {
      at = [t.fajr, t.dhuhr, t.asr, t.maghrib, t.isha];
      final names = [
        l.prayerFajr,
        now.weekday == DateTime.friday ? l.prayerJumuah : l.prayerDhuhr,
        l.prayerAsr,
        l.prayerMaghrib,
        l.prayerIsha,
      ];
      rows = [for (final (i, time) in at.indexed) (names[i], hhmm(time))];
      tomorrowFajr = prayerTimesWith(DateTime(now.year, now.month, now.day + 1))?.fajr;
    }
    final on = t != null;
    final m = prayerMethod;
    final params = [m.fajr, m.isha, m.ishaAfter, m.ramadanIshaAfter, ...m.shift, asrShadow, ...prayerAdjust].join(',');
    final push = (
      on,
      params,
      rows.map((r) => '${r.$1} ${r.$2}').join(','),
      at.map((a) => a.millisecondsSinceEpoch).join(','),
      tomorrowFajr?.millisecondsSinceEpoch,
      appearance,
      on ? lat : null,
      on ? lng : null,
      lang,
    );
    if (push == _lastPrayerWidgetPush) return;
    _lastPrayerWidgetPush = push;
    homeWidget.updatePrayerTimes(
      appearance: appearance,
      at: at,
      countdownFormat: l.prayerCountdown,
      dhuhrLabel: l.prayerDhuhr,
      heroCaption: l.prayerNext,
      jumuahLabel: l.prayerJumuah,
      lat: on ? lat : null,
      lng: on ? lng : null,
      nowCaption: l.prayerNow,
      offText: l.prayerWidgetOff,
      on: on,
      rows: rows,
      params: params,
      rtl: lang == 'ar',
      tomorrowFajr: tomorrowFajr,
    );
  }

  /// For testing (Diagnostics): every light found, as of yesterday.
  /// Developer builds and tests: the first [n] names of Allah met, one a day on the days before today.
  void debugMeetNames(int n) {
    final now = Clock.now();
    nameDays = [for (var i = n; i > 0; i--) dayKey(DateTime(now.year, now.month, now.day - i))];
    _save();
  }

  void debugFindAll() {
    final now = Clock.now();
    final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));
    found = {...found};
    for (final l in allLights) {
      found.putIfAbsent(l.id, () => yesterday);
    }
    _save();
  }

  void forgetAll() {
    days = {};
    found = {};
    foundAgain = {};
    newLights = const [];
    hardDayOn = null;
    _forgetSteps();
    _save();
  }

  @override
  void _save() {
    _prefs?.setString(
      _key,
      jsonEncode({
        'welcomed': welcomed,
        'language': language,
        'goal': goal,
        'stride': strideCm,
        'remind': remind,
        'remindAt': remindAt,
        'remindAfterDawn': remindAfterDawn,
        'placesHintDay': placesHintDay,
        'days': days,
        'found': found,
        'foundAgain': foundAgain,
        'newLights': newLights,
        'newLightsDay': newLightsDay,
        'hardDayOn': hardDayOn,
        'nameDays': nameDays,
        'nameReadOn': nameReadOn,
        'showPrayerTimes': showPrayerTimes,
        'prayerMethod': prayerMethodId,
        'asrShadow': asrShadow,
        'prayerAdjust': prayerAdjust,
        'owned': owned,
        'widgetThemeId': widgetThemeId,
        'widgetBackgroundOpacity': widgetBackgroundOpacity,
        'widgetPanelOpacity': widgetPanelOpacity,
        'customWidgetBackground': customWidgetBackground,
        'customWidgetPanel': customWidgetPanel,
        'customWidgetFont': customWidgetFont,
        'lat': lat,
        'locationAt': locationAt?.millisecondsSinceEpoch,
        'locationZone': locationZone,
        'lng': lng,
        ..._stepsJson(),
      }),
    );
    _pushWidgetUpdate();
    _pushPrayerWidgetUpdate();
    notifyListeners();
  }

  void _read() {
    final raw = _prefs?.getString(_key);
    if (raw == null) {
      installDay = _today; // a new install: steps from before it aren't Nūr's to count
      return;
    }
    final j = jsonDecode(raw) as Map<String, dynamic>;
    welcomed = j['welcomed'] as bool? ?? false;
    language = languages.contains(j['language']) ? j['language'] as String : 'system';
    goal = (j['goal'] as int? ?? 2000).clamp(200, 30000);
    strideCm = (j['stride'] as int? ?? 75).clamp(40, 120);
    remind = j['remind'] as bool? ?? false;
    remindAt = (j['remindAt'] as int? ?? 17 * 60).clamp(0, 24 * 60 - 1);
    remindAfterDawn = j['remindAfterDawn'] as bool? ?? false;
    placesHintDay = j['placesHintDay'] as String?;
    days = _map(j['days']);
    found = _map(j['found']);
    foundAgain = _map(j['foundAgain']);
    newLights = [...?(j['newLights'] as List?)?.cast<String>()];
    newLightsDay = j['newLightsDay'] as String?;
    hardDayOn = j['hardDayOn'] as String?;
    nameDays = [...?(j['nameDays'] as List?)?.cast<String>()];
    nameReadOn = j['nameReadOn'] as String?;
    showPrayerTimes = j['showPrayerTimes'] as bool? ?? false;
    prayerMethodId = prayerMethods.any((m) => m.id == j['prayerMethod']) ? j['prayerMethod'] as String : null;
    asrShadow = j['asrShadow'] == 2 ? 2 : 1;
    final adjust = (j['prayerAdjust'] as List?)?.whereType<num>().map((m) => m.toInt().clamp(-60, 60)).toList();
    prayerAdjust = adjust?.length == 5 ? adjust! : const [0, 0, 0, 0, 0];
    owned = _map(j['owned']);
    if (j['premiumUnlocked'] == true) owned.putIfAbsent(Product.skies.id, () => _today); // the one switch before
    widgetThemeId = widgetThemes.any((t) => t.id == j['widgetThemeId']) ? j['widgetThemeId'] as String : 'night';
    widgetBackgroundOpacity = ((j['widgetBackgroundOpacity'] as num?)?.toDouble() ?? 1).clamp(0.0, 1.0);
    widgetPanelOpacity = ((j['widgetPanelOpacity'] as num?)?.toDouble() ?? 0.6).clamp(0.0, 1.0);
    customWidgetBackground = (j['customWidgetBackground'] as num?)?.toInt();
    customWidgetPanel = (j['customWidgetPanel'] as num?)?.toInt();
    customWidgetFont = (j['customWidgetFont'] as num?)?.toInt();
    lat = j['lat'] as double?;
    locationAt = _time(j['locationAt']);
    locationZone = j['locationZone'] as String?;
    lng = j['lng'] as double?;
    _readSteps(j); // after the days and the stride: old steps may count on past days
  }
}

/// [m] (saved JSON) as a map of [V]s by day or id.
Map<String, V> _map<V>(Object? m) => {for (final e in (m as Map? ?? {}).entries) e.key as String: e.value as V};

/// [ms] (saved JSON: milliseconds since 1970) as a time, or null.
DateTime? _time(Object? ms) => ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms as int);

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store super.notifier, required super.child});

  static Store of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

/// Why the next reminder comes when it does.
enum ReminderNext {
  /// Later today.
  today,

  /// Tomorrow: today's time has passed.
  passed,

  /// Tomorrow: today's light is already full.
  full,
}
