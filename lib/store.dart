// What Nūr remembers, on the phone only: your goal, your stride, the light you found, and how far you
// walked each day.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/light.dart';
import 'core/sun_times.dart';
import 'core/walk_timeline.dart';
import 'core/widget_theme.dart';
import 'credit_log.dart';
import 'home_screen_widget.dart';
import 'location.dart';
import 'place_gate.dart';
import 'places.dart';
import 'l10n/app_localizations.dart';
import 'reminder.dart';
import 'steps.dart';

class Store extends ChangeNotifier {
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
  }

  static const _key = 'nur.v1';
  final SharedPreferences? _prefs;
  final Steps steps;
  final Reminder? reminder;

  /// The home screen widgets (a fake in tests).
  final HomeScreenWidget homeWidget;

  /// Where the phone is, when allowed (a fake in tests).
  final LocationSource location;

  /// Your usual places, and the precise fix that tells whether you're at one.
  final Places places;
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
    try {
      return Store(
        await SharedPreferences.getInstance(),
        steps: steps,
        reminder: reminder,
        homeWidget: homeWidget,
        location: location,
        places: pinned,
        gate: gate,
      );
    } catch (e) {
      debugPrint('Storage unavailable: $e');
      return Store(null, steps: steps, reminder: reminder, homeWidget: homeWidget, location: location, places: pinned, gate: gate);
    }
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
  PrayerTimes? get todaySunTimes {
    final (la, ln) = (lat, lng);
    return la == null || ln == null ? null : prayerTimesFor(DateTime.now(), la, ln);
  }

  /// When Nūr first saw this part of the day (fajr, duha, asr, maghrib, night) today, and the steps then.
  ({String day, String hour, int steps})? _hourStart;

  /// The light of the hour: after 400 steps within a part of the day (also the last third of the
  /// night, before Fajr), its verse or hadith is found. Returns it, or nothing.
  List<Light> _hourLight() {
    final t = todaySunTimes;
    final now = DateTime.now();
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

  /// The day the "pin a place" hint came up ("done" once dismissed), or null before it is due.
  String? placesHintDay;

  /// The hint shows on its day while there is no place and the outdoor filter is off.
  bool get showPlacesHint => placesHintDay == _today && !countOnlyOutdoor && places.all.isEmpty;

  /// Due after the goal was reached on three days, without places or the outdoor filter.
  bool get _placesHintDue => !countOnlyOutdoor && places.all.isEmpty && days.values.where((m) => m >= goal).length >= 3;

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
  int strideCm = 75;

  /// Health Connect is connected (today's steps are read from the phone, also while Nūr is closed).
  bool connected = false;

  /// The phone's step counter may be used. Null until checked. Without it Nūr can't count at all.
  bool? counterOk;

  /// Notifications were refused when the reminder was turned on.
  bool reminderRefused = false;

  /// One quiet reminder a day at [remindAt] (minutes of the day), off unless chosen; or, with
  /// [remindAfterDawn] and a place, 10 minutes after Dhuhr.
  bool remind = false;
  int remindAt = 17 * 60;
  bool remindAfterDawn = false;

  /// Under the prayer times: today's Hijri date, and the Ishrāq line.
  bool showHijriDate = false;
  bool showIshraq = false;

  /// Metres walked each day: day key → metres (the most seen that day).
  Map<String, int> days = {};

  /// Steps of walks in Nūr today (used when Health Connect isn't connected).
  Map<String, int> walkSteps = {};

  /// Lights found: id → the day first found.
  Map<String, String> found = {};

  /// Today was marked a hard day: the goal is just to step outside.
  String? hardDayOn;

  /// The prayer times on Today and on their widget (needs a location).
  bool showPrayerTimes = false;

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
  bool? locationAllowed;

  /// Only outdoor walks count toward today's light (steps at your usual places don't).
  bool countOnlyOutdoor = false;

  /// For checking: count every step today anyway (this session only).
  bool countAnyway = false;

  /// Steps credited as outdoor, per day.
  Map<String, int> outdoorStepsPerDay = {};

  /// Steps waiting for a place check, the step timeline or your answer.
  List<PendingBatch> pendingBatches = [];

  /// The last place check: its verdict now, the last HOME or OUT, when, and the fix.
  AtPlace placeState = AtPlace.unknown;
  AtPlace lastVerdict = AtPlace.unknown;
  DateTime? lastPlaceCheckAt;
  LocationFix? lastPlaceCheckFix;
  bool _checking = false;
  DateTime? _noFixSince;

  /// The step timeline's answers still on their way: a check waits for them, so a quick HOME can't
  /// drop a walk the timeline is about to find.
  Future<void> _judging = Future.value();

  /// A place check is looking for a fix now; since when none could be had (null: the last one did).
  bool get checkingPlace => _checking;
  DateTime? get noFixSince => _noFixSince;
  Timer? _retryTimer;

  /// Nūr is in front, and the walk screen is open (every step is watched).
  bool _foreground = false;
  bool _walkOpen = false;

  /// When steps were last seen as they came in; after that, steps arrive in a jump.
  DateTime? seenAt;

  /// The last day history was filled from Health Connect, and the day before the last rollover
  /// with its steps then.
  String? historyDay;
  (String, int)? rolledOver;

  /// The day Nūr was installed, and the steps Health Connect already had that day.
  String? installDay;
  int? beforeInstall;
  bool _fillingHistory = false;

  /// Metres shown while new steps are being settled, and when some were just added.
  int? _heldMetres;
  DateTime? _justAddedAt;
  Timer? _justAddedTimer;

  static Duration justAddedShownFor = const Duration(seconds: 4);
  static Duration noFixRetryDelay = const Duration(seconds: 2);

  static String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _today => dayKey(DateTime.now());

  /// The lights found before today (the day's path prefers new ones).
  Set<String> get seenBefore => {
    for (final e in found.entries)
      if (e.value != _today) e.key,
  };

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
    final n = now ?? DateTime.now();
    return [for (var i = 6; i >= 0; i--) days[dayKey(DateTime(n.year, n.month, n.day - i))] ?? 0];
  }

  /// Today's steps as best known: the most of Health Connect, the live counter and walks.
  int stepsToday = 0;
  String? _stepsDay;

  /// The phone's step counter right now (null until it has been read, or without a sensor).
  int? rawNow;

  /// The counter's last reading saved: (day, counter, today's steps then). Steps taken while Nūr was
  /// closed are the difference, as long as it is the same day and the phone wasn't restarted.
  String? _rawDay;
  int _rawLast = 0;
  int _rawSteps = 0;

  /// When the step counter was last read.
  DateTime? _rawAt;

  @visibleForTesting
  set debugRawAt(DateTime t) => _rawAt = t;

  /// Whether the live counter works on this phone.
  bool liveWorks = true;

  /// Called with light found by live steps (the screen on top shows it).
  void Function(List<Light>)? onFound;

  StreamSubscription<int>? _live;

  /// Checks what Nūr may use (the user can change it in the phone's settings at any time).
  Future<void> checkAccess() async {
    final ok = await steps.counterAllowed();
    final wasOk = counterOk;
    counterOk = ok;
    connected = await steps.connected();
    if (ok && wasOk != true) {
      // Just allowed (here or in the phone's settings): start counting.
      liveWorks = true;
      stopLive();
      startLive();
    }
    locationAllowed = await location.allowed(); // allowed or not, also after a restart
    notifyListeners();
  }

  /// Asks for the step counter. True if Nūr can count now.
  Future<bool> allowCounter() async {
    await steps.allowCounter();
    await checkAccess();
    return counterOk == true;
  }

  /// Reads today's steps from the phone and finds any new light. Returns the lights newly found.
  Future<List<Light>> refresh() async {
    await checkAccess();
    final hc = connected ? await steps.today() : null;
    final since = hc == null ? null : _sinceInstall(hc);
    final fresh = _setSteps(max(since ?? 0, walkSteps[_today] ?? 0), observed: since != null);
    if (connected) await _fillHistory();
    if (placeFilterLive) {
      scheduleMicrotask(_runPlaceCheck);
      unawaited(_settleByTimeline((b) => b.ask, 'Health Connect has them now'));
    }
    unawaited(followLocation());
    return fresh;
  }

  /// On the day Nūr was installed, only the steps since.
  int _sinceInstall(int hc) {
    if (installDay != _today) return hc;
    beforeInstall ??= max(0, hc - stepsToday);
    return max(0, hc - beforeInstall!);
  }

  /// Asks for Health Connect steps (and the step counter first, if needed), then reads today again.
  Future<void> connectSteps() async {
    if (counterOk != true) await allowCounter();
    await steps.connect();
    await refresh();
  }

  /// Follows the step counter while Nūr is open: each step shows at once.
  void startLive() {
    _foreground = true;
    _noFixSince = null;
    if (_live != null || !liveWorks || counterOk == false) return;
    _live = steps.live().listen(
      _onRaw,
      onError: (Object e) {
        debugPrint('No live steps: $e');
        liveWorks = false;
        _live = null;
        notifyListeners();
      },
    );
  }

  /// Stops following the counter (Nūr in the background: the counter keeps counting by itself).
  void stopLive() {
    _foreground = false;
    _retryTimer?.cancel();
    _live?.cancel();
    _live = null;
    rawNow = null;
  }

  /// The walk screen is open: every step is outside. Closed: look where you are.
  void setWalkMode(bool on) {
    _walkOpen = on;
    if (on) {
      placeState = AtPlace.out;
      notifyListeners();
      return;
    }
    scheduleMicrotask(() {
      notifyListeners();
      _runPlaceCheck();
    });
  }

  void _onRaw(int raw) {
    final now = DateTime.now();
    final day = _today;
    _rollDay(day);
    var n = stepsToday;
    final last = rawNow;
    // A first reading after a gap: its steps were taken since the counter was last read, not now (even
    // when Health Connect was read in between).
    final unseenFrom = last == null ? _rawAt : null;
    if (_rawDay == day) {
      // The counter and Health Connect see the same steps: today's total is the larger of the two,
      // never both added (Health Connect may already hold a walk the counter reports late).
      final since = raw >= _rawLast ? raw - _rawLast : raw; // after a restart the counter begins again
      n = max(n, _rawSteps + since);
    } else if (last == null) {
      // The night between yesterday and today: the steps since are today's.
      final since = raw >= _rawLast ? raw - _rawLast : raw;
      if (_rawDay != null && since > 0 && since <= 30000 && _gapDays(_rawDay!, day) == 1) n = max(n, since);
    } else if (raw > last) {
      n += raw - last; // midnight passed while watching
    }
    rawNow = raw;
    _rawDay = day;
    _rawLast = raw;
    _rawAt = now;
    _rawSteps = max(stepsToday, n); // before saving: the counter and the steps belong together
    final fresh = [..._setSteps(n, unseenFrom: unseenFrom), ..._hourLight()];
    if (fresh.isNotEmpty) onFound?.call(fresh);
  }

  void _rollDay(String day) {
    if (_stepsDay == day) return;
    if (_stepsDay != null) rolledOver = (_stepsDay!, stepsToday);
    stepsToday = 0;
    _stepsDay = day;
  }

  /// Whole days from [from] to [to] (day keys), or -1.
  static int _gapDays(String from, String to) {
    final a = DateTime.tryParse(from), b = DateTime.tryParse(to);
    if (a == null || b == null) return -1;
    return DateTime(b.year, b.month, b.day).difference(DateTime(a.year, a.month, a.day)).inDays;
  }

  /// Today's steps are now [n]. With only outdoor walks counting, each new step is counted, held for
  /// a place check, or left to the step timeline, by whether Nūr saw it and where you were.
  List<Light> _setSteps(int n, {bool observed = true, DateTime? unseenFrom}) {
    final now = DateTime.now();
    final day = _today;
    final before = todayMetres;
    _rollDay(day);
    final delta = n - stepsToday;
    stepsToday = max(stepsToday, n);
    if (placeFilterLive && delta > 0) {
      final since = _unseenSince(now, unseenFrom);
      final atOnce = since == null ? null : _countedUnseen(since, now);
      if (since == null) {
        _attributeDelta(delta, now);
      } else if (atOnce != null) {
        _addOutdoor(day, delta);
        CreditLog.add('COUNTED +$delta at once: $atOnce (steps last seen ${_ago(since)}, last place check ${_ago(lastPlaceCheckAt)})');
      } else if (now.difference(since) <= const Duration(minutes: 5)) {
        // Just taken, but the last check is too old to tell where: the check on its way does.
        _holdSteps(PendingBatch(day: day, start: since, end: now, steps: delta));
        CreditLog.live('HELD', delta, 'last place check ${_ago(lastPlaceCheckAt)} — waits for a check');
      } else if (lastVerdict == AtPlace.home) {
        _holdAtHome(day, since, now, delta);
        CreditLog.add('HELD +$delta: not watched live, after a HOME check — the step timeline decides (steps last seen ${_ago(since)})');
        _judging = Future.wait([_judging, _judgeAfterHome(day, since, now, delta)]);
      } else {
        _holdSteps(PendingBatch(day: day, start: since, end: now, steps: delta));
        CreditLog.add(
          'HELD +$delta: not watched live (steps last seen ${_ago(since)}, last place check ${_ago(lastPlaceCheckAt)}) — waits for a check',
        );
      }
      _maybePlaceCheck();
    }
    if (observed) seenAt = now;
    final fresh = setTodaySteps(stepsForGoal);
    if (!_walkOpen) _noteAdded(before);
    return fresh;
  }

  /// Since when new steps went unseen, or null if Nūr was watching (the walk screen is open, or
  /// steps and a place check both within 5 minutes).
  DateTime? _unseenSince(DateTime now, [DateTime? from]) {
    if (_walkOpen) return null;
    final midnight = DateTime(now.year, now.month, now.day);
    final seen = from ?? seenAt;
    final start = seen == null || seen.isBefore(midnight) ? midnight : seen;
    final checkedRecently = lastPlaceCheckAt != null && now.difference(lastPlaceCheckAt!) <= const Duration(minutes: 5);
    if (now.difference(start) <= const Duration(minutes: 5) && checkedRecently) return null;
    return start;
  }

  /// Why unseen steps count without a check, or null. Not after a HOME check; after any other, when
  /// the walk began right after an OUT check, or more than 15 minutes went by unseen.
  String? _countedUnseen(DateTime since, DateTime now) {
    if (lastVerdict == AtPlace.home) return null;
    final at = lastPlaceCheckAt;
    if (placeState == AtPlace.out && at != null && since.difference(at).abs() <= const Duration(minutes: 5)) {
      return 'not watched live, walk began right after an OUT check';
    }
    return now.difference(since) > const Duration(minutes: 16) ? 'not watched live for over 15 min' : null;
  }

  void _attributeDelta(int delta, DateTime now) {
    switch (_walkOpen ? AtPlace.out : placeState) {
      case AtPlace.home:
        _holdAtHome(_today, now, now, delta);
        CreditLog.live('HELD', delta, 'state HOME (check ${_ago(lastPlaceCheckAt)}) — counted if the next check says OUT');
      case AtPlace.out:
        _addOutdoor(_today, delta);
        CreditLog.live('COUNTED', delta, _walkOpen ? 'walk screen open' : 'state OUT (check ${_ago(lastPlaceCheckAt)}, ${_fixInfo()})');
      case AtPlace.unknown:
        _holdSteps(PendingBatch(day: _today, start: now, end: now, steps: delta));
        CreditLog.live('HELD', delta, 'state UNKNOWN (check ${_ago(lastPlaceCheckAt)})');
    }
  }

  /// Holds [b] for the next check, joining the last batch if it continues it.
  void _holdSteps(PendingBatch b) {
    _hold(todayMetres);
    final last = pendingBatches.lastOrNull;
    if (last != null &&
        !last.afterHome &&
        !last.ask &&
        last.day == b.day &&
        !b.start.isBefore(last.end.subtract(const Duration(seconds: 1))) &&
        b.start.difference(last.end) <= const Duration(minutes: 1) &&
        b.end.difference(last.start) <= const Duration(minutes: 5)) {
      pendingBatches = [
        ...pendingBatches.take(pendingBatches.length - 1),
        PendingBatch(day: b.day, start: last.start, end: b.end, steps: last.steps + b.steps),
      ];
    } else {
      pendingBatches = [...pendingBatches, b];
    }
  }

  void _holdAtHome(String day, DateTime start, DateTime end, int steps) {
    final last = pendingBatches.lastOrNull;
    if (last != null && last.afterHome && !last.ask && last.day == day) {
      pendingBatches = [
        ...pendingBatches.take(pendingBatches.length - 1),
        PendingBatch(day: day, start: last.start, end: end, steps: last.steps + steps, afterHome: true),
      ];
    } else {
      pendingBatches = [...pendingBatches, PendingBatch(day: day, start: start, end: end, steps: steps, afterHome: true)];
    }
  }

  /// Steps after a HOME check: the step timeline tells the walk in them; without one, many steps
  /// become a question.
  Future<void> _judgeAfterHome(String day, DateTime start, DateTime end, int steps) async {
    final w = await _walked(start, end, steps);
    if (w == null) {
      if (steps < 500) return;
      _takeFromHome(day, steps);
      pendingBatches = [...pendingBatches, PendingBatch(day: day, start: start, end: end, steps: steps, afterHome: true, ask: true)];
      CreditLog.add("ASK +$steps: the step timeline can't tell yet — counted if the next check says OUT, asked about if HOME");
      _save();
      return;
    }
    CreditLog.add('TIMELINE +$steps: walking $w, around the house ${steps - w}');
    if (w == 0) return;
    _takeFromHome(day, w);
    _creditOutdoor(day, w);
  }

  /// How many of [steps] from [start] to [end] were a walk, by the step timeline; null if it can't tell.
  Future<int?> _walked(DateTime start, DateTime end, int steps) async {
    final records = await this.steps.stepRecords(start, end);
    return records == null ? null : walkedSteps(start, end, steps, records);
  }

  /// Settles the batches [which] picks, where the step timeline can tell now: their walk counts, the
  /// rest was around the house.
  Future<void> _settleByTimeline(bool Function(PendingBatch) which, String why) async {
    for (final b in pendingBatches.where(which).toList()) {
      final w = await _walked(b.start, b.end, b.steps);
      if (w == null || !pendingBatches.contains(b)) continue; // can't tell yet, or settled meanwhile
      pendingBatches = [
        for (final p in pendingBatches)
          if (p != b) p,
      ];
      CreditLog.add('TIMELINE +${b.steps}: walking $w, around the house ${b.steps - w} ($why)');
      _creditOutdoor(b.day, w);
      notifyListeners();
    }
  }

  void _takeFromHome(String day, int n) {
    final kept = <PendingBatch>[];
    var left = n;
    for (final b in pendingBatches) {
      if (!b.afterHome || b.ask || b.day != day || left == 0) {
        kept.add(b);
      } else if (b.steps > left) {
        kept.add(PendingBatch(day: b.day, start: b.start, end: b.end, steps: b.steps - left, afterHome: true));
        left = 0;
      } else {
        left -= b.steps;
      }
    }
    pendingBatches = kept;
  }

  void _addOutdoor(String day, int steps) => outdoorStepsPerDay = {...outdoorStepsPerDay, day: (outdoorStepsPerDay[day] ?? 0) + steps};

  void _creditOutdoor(String day, int steps) {
    final before = todayMetres;
    _addOutdoor(day, steps);
    if (day != _today) {
      final d = {...days};
      _raise(d, day, outdoorStepsPerDay[day]!);
      days = d;
    }
    setTodaySteps(stepsForGoal);
    _noteAdded(before);
  }

  void _raise(Map<String, int> days, String day, int steps) {
    final m = metresFor(steps, strideCm);
    if (m > (days[day] ?? 0)) days[day] = m;
  }

  /// Keeps the shown metres while new steps are settled.
  void _hold(int metres) {
    if (_heldMetres != null && countingLineUp) return;
    _heldMetres = metres;
  }

  /// Many metres at once (50+): show them counting up for a moment.
  void _noteAdded(int before) {
    if (todayMetres - before < 50) return;
    _hold(before);
    _justAddedAt = DateTime.now();
    notifyListeners();
    _justAddedTimer?.cancel();
    _justAddedTimer = Timer(justAddedShownFor + const Duration(milliseconds: 50), notifyListeners);
  }

  String _ago(DateTime? t) => t == null ? 'never' : '${DateTime.now().difference(t).inSeconds}s ago';

  bool get placeFilterLive => countOnlyOutdoor && places.all.isNotEmpty;

  /// The steps that count toward today's light.
  int get stepsForGoal => placeFilterLive && !countAnyway ? outdoorStepsPerDay[_today] ?? 0 : stepsToday;

  int _pendingToday(bool Function(PendingBatch) test) =>
      pendingBatches.where((b) => b.day == _today && test(b)).fold(0, (s, b) => s + b.steps);
  int get pendingStepsToday => _pendingToday((_) => true);
  int get pendingStepsShown => _pendingToday((b) => !b.afterHome && !b.ask);

  /// Steps Today asks about: were you outside?
  int get askSteps => pendingBatches.where((b) => b.ask && !b.afterHome).fold(0, (s, b) => s + b.steps);

  bool get _pendingUp => placeFilterLive && !countAnyway && pendingStepsShown > 0 && !(_checking && _noFixSince == null);
  bool get showingJustAdded => _justAddedAt != null && DateTime.now().difference(_justAddedAt!) < justAddedShownFor;
  bool get countingLineUp => _pendingUp || showingJustAdded;

  /// The metres to show now, and how many are being counted up on top.
  int get shownMetres => _heldMetres != null && countingLineUp ? min(_heldMetres!, todayMetres) : todayMetres;
  int get countingMetres => (_pendingUp ? metresFor(pendingStepsShown, strideCm) : 0) + todayMetres - shownMetres;

  void setCountAnyway(bool on) {
    countAnyway = on;
    setTodaySteps(stepsForGoal);
    notifyListeners();
  }

  void setCountOnlyOutdoor(bool on) {
    countOnlyOutdoor = on;
    setTodaySteps(stepsForGoal);
  }

  /// Pins a place, renames or resizes one, or unpins it; then looks where you are.
  Future<bool> addPlace(Place p) async {
    final ok = await places.add(p);
    if (ok) _placesChanged();
    return ok;
  }

  Future<void> updatePlace(String id, {String? name, int? radiusM}) async {
    await places.update(id, name: name, radiusM: radiusM);
    _placesChanged();
  }

  Future<void> removePlace(String id) async {
    await places.remove(id);
    _placesChanged();
  }

  void _placesChanged() {
    _save();
    scheduleMicrotask(_runPlaceCheck);
  }

  void _maybePlaceCheck() {
    if (!placeFilterLive || _checking) return;
    final at = lastPlaceCheckAt;
    if (at != null && DateTime.now().difference(at) < const Duration(minutes: 1)) return;
    scheduleMicrotask(_runPlaceCheck);
  }

  Future<void> refreshPlaceState() async {
    if (!placeFilterLive) return;
    await _runPlaceCheck();
  }

  /// Where you are now: HOME, OUT or unknown, and what that settles of the held steps.
  Future<void> _runPlaceCheck() async {
    if (_checking) return;
    _checking = true;
    notifyListeners(); // Diagnostics: looking for a fix
    try {
      final fix = await _gate.read();
      final now = DateTime.now();
      if (fix == null) {
        CreditLog.again('CHECK → no usable fix');
        unawaited(
          _settleByTimeline((b) => !b.afterHome && !b.ask && now.difference(b.end) >= const Duration(minutes: 10), 'no fix for 10 min'),
        );
        _retryAfterNoFix();
        return;
      }
      _follow(fix.lat, fix.lng, fix.at, fix.accuracy); // a precise fix also tells when you have travelled
      await _judging;
      final state = decide(fix, places.all);
      final last = lastPlaceCheckAt;
      final news =
          _noFixSince != null ||
          state != placeState ||
          pendingBatches.isNotEmpty ||
          last == null ||
          now.difference(last) >= const Duration(minutes: 5);
      _noFixSince = null;
      lastPlaceCheckAt = now;
      lastPlaceCheckFix = fix;
      placeState = state;
      if (state != AtPlace.unknown) lastVerdict = state;
      if (news) CreditLog.add('CHECK → ${state.name.toUpperCase()} (${_fixInfo()})');
      final before = todayMetres;
      _resolvePending(fix.at, state);
      setTodaySteps(stepsForGoal);
      _noteAdded(before);
    } catch (e) {
      debugPrint('Place check failed: $e');
    } finally {
      _checking = false;
      notifyListeners(); // Diagnostics: the check's outcome
    }
  }

  /// No fix: try again soon while Nūr is in front and steps wait for a check, for up to 10 minutes.
  void _retryAfterNoFix() {
    final now = DateTime.now();
    _noFixSince ??= now;
    if (!_foreground) return;
    if (pendingBatches.every((b) => b.afterHome || b.ask)) return;
    if (now.difference(_noFixSince!) > const Duration(minutes: 10)) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(noFixRetryDelay, _runPlaceCheck);
  }

  String _fixInfo() {
    final f = lastPlaceCheckFix;
    if (f == null) return 'no fix';
    final where = [for (final p in places.all) '${haversineM(f.lat, f.lng, p.lat, p.lng).round()} m from "${p.name}" (r ${p.radiusM})'];
    return 'fix ±${f.accuracy.round()} m, ${DateTime.now().difference(f.at).inSeconds}s old, ${where.join(', ')}';
  }

  /// What a check at [at] saying [state] settles: OUT counts the batches it covers; HOME drops the
  /// steps around the house and counts batches reaching beyond 15 minutes of it.
  void _resolvePending(DateTime at, AtPlace state) {
    if (state == AtPlace.unknown || pendingBatches.isEmpty) return;
    final kept = <PendingBatch>[];
    final credit = <String, int>{};
    final limit = DateTime.now().add(const Duration(minutes: 1));
    for (final b in pendingBatches) {
      if (b.start.isAfter(limit)) {
        CreditLog.add('DROPPED +${b.steps}: batch stamped in the future (${hhmm(b.start)} on ${b.day})');
        continue;
      }
      if (b.ask && !b.afterHome) {
        kept.add(b);
        continue;
      }
      if (b.ask && state == AtPlace.home) {
        kept.add(PendingBatch(day: b.day, start: b.start, end: b.end, steps: b.steps, ask: true));
        CreditLog.add('ASK +${b.steps}: home again — Today asks');
        continue;
      }
      final bool count;
      if (state == AtPlace.out) {
        if (b.end.isAfter(at.add(const Duration(minutes: 5)))) {
          kept.add(b);
          continue;
        }
        count = true;
      } else if (b.afterHome) {
        count = false;
      } else {
        const window = Duration(minutes: 15);
        count = !(at.difference(b.start).abs() <= window && at.difference(b.end).abs() <= window);
      }
      final desc = 'batch ${hhmm(b.start)}–${hhmm(b.end)}, starts ${at.difference(b.start).inMinutes} min before the fix';
      CreditLog.add(
        count
            ? 'COUNTED +${b.steps} by ${state == AtPlace.out ? 'OUT' : 'HOME (batch reaches past the 15-min home window)'} fix — $desc'
            : 'DROPPED +${b.steps} by HOME fix — $desc',
      );
      if (count) credit[b.day] = (credit[b.day] ?? 0) + b.steps;
    }
    if (credit.isNotEmpty) {
      final out = {...outdoorStepsPerDay};
      credit.forEach((day, n) => out[day] = (out[day] ?? 0) + n);
      outdoorStepsPerDay = out;
      final d = {...days};
      for (final day in credit.keys) {
        if (day != _today) _raise(d, day, out[day]!);
      }
      days = d;
    }
    pendingBatches = kept;
  }

  /// Your answer to "were you outside?".
  void answerAsk(bool outside) {
    final asked = [
      for (final b in pendingBatches)
        if (b.ask && !b.afterHome) b,
    ];
    pendingBatches = [
      for (final b in pendingBatches)
        if (!b.ask || b.afterHome) b,
    ];
    CreditLog.add(
      '${outside ? 'COUNTED' : 'DROPPED'} +${asked.fold(0, (s, b) => s + b.steps)}: answered "${outside ? 'outside' : 'at home'}"',
    );
    if (!outside) {
      _save();
      return;
    }
    for (final b in asked) {
      _creditOutdoor(b.day, b.steps);
    }
  }

  /// Past days from Health Connect, up to 30, once a day: the steps Nūr didn't see.
  Future<void> _fillHistory() async {
    final today = _today;
    if (_fillingHistory || historyDay == today) return;
    _fillingHistory = true;
    try {
      final last = DateTime.tryParse(historyDay ?? rolledOver?.$1 ?? '');
      if (last == null) {
        historyDay = today;
        _save();
        return;
      }
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final earliest = DateTime(now.year, now.month, now.day - 30);
      final d = {...days}, out = {...outdoorStepsPerDay};
      for (
        var day = last.isBefore(earliest) ? earliest : last;
        day.isBefore(todayStart);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        final n = await steps.stepsOn(day);
        if (n == null) return;
        if (n <= 0) continue;
        final key = dayKey(day);
        if (placeFilterLive) {
          final seen = rolledOver?.$1 == key ? rolledOver!.$2 : (d.containsKey(key) || out.containsKey(key) ? null : 0);
          if (seen == null || n <= seen) continue;
          out[key] = (out[key] ?? 0) + n - seen;
          _raise(d, key, out[key]!);
        } else {
          _raise(d, key, n);
        }
      }
      days = d;
      outdoorStepsPerDay = out;
      historyDay = today;
      _save();
    } finally {
      _fillingHistory = false;
    }
  }

  @override
  void dispose() {
    stopLive();
    _justAddedTimer?.cancel();
    super.dispose();
  }

  /// Today's steps are [n]: keeps the most, and finds the light on the way. Returns what is new.
  List<Light> setTodaySteps(int n) {
    final m = metresFor(n, strideCm);
    if (m > todayMetres || placeFilterLive) days = {...days, _today: m};
    final fresh = <Light>[
      for (final l in [
        ...foundToday(todayMetres, DateTime.now(), goal, seenBefore),
        ...foundLong(totalKm),
        if (isHardDay && todayMetres >= hardDayMetres) hardDayFor(DateTime.now()),
      ])
        if (!found.containsKey(l.id)) l,
    ];
    if (fresh.isNotEmpty) found = {...found, for (final l in fresh) l.id: _today};
    if (placesHintDay == null && _placesHintDue) placesHintDay = _today;
    _save();
    return fresh;
  }

  /// A walk in Nūr took [n] steps: they count today even without Health Connect.
  void addWalk(int n) {
    if (n <= 0) return;
    walkSteps = {_today: (walkSteps[_today] ?? 0) + n};
    _save();
  }

  /// Out in the rain: today's light for rain is found.
  void wentOutInRain() {
    final rain = rainFor(DateTime.now());
    if (found.containsKey(rain.id)) return;
    found = {...found, rain.id: _today};
    _save();
  }

  void setHardDay(bool on) {
    hardDayOn = on ? _today : null;
    _save();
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

  void setShowHijriDate(bool on) {
    showHijriDate = on;
    _save();
  }

  void setShowIshraq(bool on) {
    showIshraq = on;
    _save();
  }

  /// When the reminder comes today (minutes of the day): 10 minutes after Dhuhr, or [remindAt].
  int remindAtNow([DateTime? now]) {
    final (la, ln) = (lat, lng);
    if (!remindAfterDawn || la == null || ln == null) return remindAt;
    final dhuhr = prayerTimesFor(now ?? DateTime.now(), la, ln)?.dhuhr;
    if (dhuhr == null) return remindAt;
    return (dhuhr.hour * 60 + dhuhr.minute + 10) % (24 * 60);
  }

  /// Why the next reminder comes when it does (the words are in the language files).
  ReminderNext? reminderNext([DateTime? now]) {
    final next = nextReminder(now);
    if (next == null) return null;
    final n = now ?? DateTime.now();
    if (next.day == n.day) return ReminderNext.today;
    return progress >= 1 ? ReminderNext.full : ReminderNext.passed;
  }

  /// When the next reminder comes, or null when it is off.
  DateTime? nextReminder([DateTime? now]) {
    if (!remind) return null;
    final n = now ?? DateTime.now();
    final at = remindAtNow(n);
    final today = DateTime(n.year, n.month, n.day, at ~/ 60, at % 60);
    return today.isAfter(n) && progress < 1 ? today : today.add(const Duration(days: 1));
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
      );
    } catch (e) {
      debugPrint('Could not plan the reminder: $e');
    }
  }

  WidgetAppearance get _widgetAppearance => resolveWidgetAppearance(
    widgetThemeId,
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

  /// Prayer times on: only with a location.
  Future<void> setShowPrayerTimes(bool on) async {
    showPrayerTimes = on && await _ensureLocation();
    _save();
  }

  String get _zone => DateTime.now().timeZoneName;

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
  Future<bool> _ensureLocation() async {
    if (!await ensureLocationPermission()) return false;
    if (lat == null) {
      final fix = await location.current();
      if (fix == null) return false;
      _setLocation(fix.$1, fix.$2, DateTime.now());
    }
    return lat != null;
  }

  Future<void> allowLocation() async {
    await _ensureLocation();
    _save();
  }

  /// "Update location": a new fix now, wherever it is. False if it couldn't be read.
  Future<bool> updateLocation() async {
    if (!await ensureLocationPermission()) return false;
    final fix = await location.current();
    if (fix == null) return false;
    _setLocation(fix.$1, fix.$2, DateTime.now());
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
  /// after a change of time zone. Without tracking: only this one place is kept.
  Future<void> followLocation() async {
    if (lat == null || !await location.allowed()) return;
    final last = await location.lastKnown();
    if (last != null && _follow(last.lat, last.lng, last.at, last.accuracyM)) return;
    final zone = _zone;
    if (zone == locationZone) return;
    final before = locationZone;
    locationZone = zone;
    _save();
    if (before == null) return;
    final fix = await location.current();
    if (fix != null) _follow(fix.$1, fix.$2, DateTime.now(), 0);
  }

  /// Takes [lat], [lng] (seen at [at], to [accuracyM]) as the new place if it is a day fresh, newer
  /// than the kept one, and clearly more than 10 km from it.
  bool _follow(double lat, double lng, DateTime at, double accuracyM) {
    final (keptLat, keptLng) = (this.lat, this.lng);
    if (keptLat == null || keptLng == null) return false;
    if (accuracyM > 5000 || DateTime.now().difference(at) > const Duration(days: 1)) return false;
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
    final push = (label, dist(todayMetres), l.ofGoal(dist(todayGoal)), appearance, dayKey(DateTime.now()), newDaySub, lang);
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
    final now = DateTime.now();
    final (la, ln) = (lat, lng);
    final t = showPrayerTimes && la != null && ln != null ? prayerTimesFor(now, la, ln) : null;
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
      tomorrowFajr = prayerTimesFor(now.add(const Duration(days: 1)), la!, ln!)?.fajr;
    }
    final on = t != null;
    final push = (
      on,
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
      rtl: lang == 'ar',
      tomorrowFajr: tomorrowFajr,
    );
  }

  /// For testing (Diagnostics): every light found, as of yesterday.
  void debugFindAll() {
    final now = DateTime.now();
    final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));
    found = {...found};
    for (final l in allLights) {
      found.putIfAbsent(l.id, () => yesterday);
    }
    _save();
  }

  void forgetAll() {
    days = {};
    stepsToday = 0;
    walkSteps = {};
    found = {};
    hardDayOn = null;
    _save();
  }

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
        'showHijriDate': showHijriDate,
        'showIshraq': showIshraq,
        'placesHintDay': placesHintDay,
        'days': days,
        'walkSteps': walkSteps,
        'found': found,
        'hardDayOn': hardDayOn,
        'showPrayerTimes': showPrayerTimes,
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
        'steps': {
          'day': _stepsDay,
          'n': stepsToday,
          'rawDay': _rawDay,
          'raw': _rawLast,
          'rawSteps': _rawSteps,
          'rawAt': _rawAt?.millisecondsSinceEpoch,
          'seenAt': seenAt?.millisecondsSinceEpoch,
          'historyDay': historyDay,
          'rolledOver': rolledOver == null ? null : {'day': rolledOver!.$1, 'n': rolledOver!.$2},
          'installDay': installDay,
          'beforeInstall': beforeInstall,
        },
        'countOnlyOutdoor': countOnlyOutdoor,
        'outdoorStepsPerDay': outdoorStepsPerDay,
        'pendingBatches': [for (final b in pendingBatches) b.toJson()],
        'placeState': placeState.name,
        'lastVerdict': lastVerdict.name,
        'lastPlaceCheckAt': lastPlaceCheckAt?.millisecondsSinceEpoch,
        'lastPlaceCheckFix': lastPlaceCheckFix?.toJson(),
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
    showHijriDate = j['showHijriDate'] as bool? ?? false;
    showIshraq = j['showIshraq'] as bool? ?? false;
    placesHintDay = j['placesHintDay'] as String?;
    days = {for (final e in (j['days'] as Map? ?? {}).entries) e.key as String: e.value as int};
    walkSteps = {for (final e in (j['walkSteps'] as Map? ?? {}).entries) e.key as String: e.value as int};
    found = {for (final e in (j['found'] as Map? ?? {}).entries) e.key as String: e.value as String};
    hardDayOn = j['hardDayOn'] as String?;
    showPrayerTimes = j['showPrayerTimes'] as bool? ?? false;
    widgetThemeId = widgetThemes.any((t) => t.id == j['widgetThemeId']) ? j['widgetThemeId'] as String : 'night';
    widgetBackgroundOpacity = ((j['widgetBackgroundOpacity'] as num?)?.toDouble() ?? 1).clamp(0.0, 1.0);
    widgetPanelOpacity = ((j['widgetPanelOpacity'] as num?)?.toDouble() ?? 0.6).clamp(0.0, 1.0);
    customWidgetBackground = (j['customWidgetBackground'] as num?)?.toInt();
    customWidgetPanel = (j['customWidgetPanel'] as num?)?.toInt();
    customWidgetFont = (j['customWidgetFont'] as num?)?.toInt();
    lat = j['lat'] as double?;
    final at = j['locationAt'] as int?;
    locationAt = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
    locationZone = j['locationZone'] as String?;
    lng = j['lng'] as double?;
    if (j['steps'] case final Map st) {
      _stepsDay = st['day'] as String?;
      stepsToday = st['n'] as int? ?? 0;
      _rawDay = st['rawDay'] as String?;
      _rawLast = st['raw'] as int? ?? 0;
      _rawSteps = st['rawSteps'] as int? ?? 0;
      final rawAt = st['rawAt'] as int?;
      _rawAt = rawAt == null ? null : DateTime.fromMillisecondsSinceEpoch(rawAt);
      final seen = st['seenAt'] as int?;
      seenAt = seen == null ? null : DateTime.fromMillisecondsSinceEpoch(seen);
      historyDay = st['historyDay'] as String?;
      if (st['rolledOver'] case {'day': final String day, 'n': final int n}) rolledOver = (day, n);
      installDay = st['installDay'] as String?;
      beforeInstall = st['beforeInstall'] as int?;
    }
    countOnlyOutdoor = j['countOnlyOutdoor'] as bool? ?? false;
    outdoorStepsPerDay = {for (final e in (j['outdoorStepsPerDay'] as Map? ?? {}).entries) e.key as String: e.value as int};
    // Steps held for more than 48 hours: no check will settle them now. Those left after a HOME check
    // (the step timeline found no walk in them) were around the house; the rest count.
    final cutoff = DateTime.now().subtract(const Duration(hours: 48));
    pendingBatches = [];
    for (final x in j['pendingBatches'] as List? ?? const []) {
      if (x is! Map<String, dynamic>) continue;
      final b = PendingBatch.fromJson(x);
      if (b == null) continue;
      if (b.end.isAfter(cutoff)) {
        pendingBatches.add(b);
        continue;
      }
      if (b.afterHome && !b.ask) {
        CreditLog.add('DROPPED +${b.steps} on app start: steps after a HOME check from ${b.day}, older than 48 h');
        continue;
      }
      CreditLog.add('COUNTED +${b.steps} on app start: pending batch from ${b.day} older than 48 h');
      outdoorStepsPerDay[b.day] = (outdoorStepsPerDay[b.day] ?? 0) + b.steps;
      _raise(days, b.day, outdoorStepsPerDay[b.day]!);
    }
    AtPlace? atPlace(Object? name) => AtPlace.values.asNameMap()[name];
    lastVerdict = atPlace(j['lastVerdict'] ?? j['placeState']) ?? AtPlace.unknown;
    // The last check still counts if it was within 15 minutes.
    final checked = j['lastPlaceCheckAt'] as int?;
    if (checked != null && DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(checked)).abs() <= const Duration(minutes: 15)) {
      lastPlaceCheckAt = DateTime.fromMillisecondsSinceEpoch(checked);
      placeState = atPlace(j['placeState']) ?? AtPlace.unknown;
      lastPlaceCheckFix = LocationFix.fromJson(j['lastPlaceCheckFix']);
    }
  }
}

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
