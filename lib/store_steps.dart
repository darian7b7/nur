part of 'store.dart';

// Your steps, all in one place: where they come from (the phone's step counter, Health Connect,
// Android's walk detection), and, with "Only count outdoor walks", which of them count.
//
// The way of a step. The counter's readings (_onRaw) and Health Connect's total (refresh) set today's
// steps (_setSteps). With the outdoor filter on, each new step is then counted or held:
//  • seen as it came in: by where the last place check put you (_attributeDelta);
//  • not seen (Nūr was closed): at once when clearly out, else held for a check. After a HOME check,
//    the step timeline, walk detection, a fix from meanwhile or your usual steps at home tell the walk
//    in them (_judgeAfterHome); what none of them can is asked about ("Were you outside?").
// A place check (_runPlaceCheck) settles the held steps (_resolvePending). Past days Nūr didn't see
// come from Health Connect (_fillHistory).

/// Steps waiting to be placed: [steps] taken between [start] and [end] on [day]. Four kinds, by
/// [afterHome] and [ask]:
///  • [waitsForCheck]: the next place check settles them (Today shows them being counted);
///  • [atHome]: seen after a HOME check, not shown: an OUT check counts them, a HOME one drops them;
///  • both flags: after a HOME check and too many for the house, not shown: an OUT check counts them,
///    a HOME one decides (a walk, around the house, or a question);
///  • [isQuestion]: Today asks whether you were outside.
class PendingBatch {
  const PendingBatch({
    required this.day,
    required this.start,
    required this.end,
    required this.steps,
    this.afterHome = false,
    this.ask = false,
  });

  final String day;
  final DateTime start;
  final DateTime end;
  final int steps;
  final bool afterHome;
  final bool ask;

  bool get waitsForCheck => !afterHome && !ask;
  bool get atHome => afterHome && !ask;
  bool get isQuestion => ask && !afterHome;

  PendingBatch copyWith({DateTime? end, int? steps, bool? afterHome}) => PendingBatch(
    day: day,
    start: start,
    end: end ?? this.end,
    steps: steps ?? this.steps,
    afterHome: afterHome ?? this.afterHome,
    ask: ask,
  );

  Map<String, dynamic> toJson() => {
    'day': day,
    'start': start.millisecondsSinceEpoch,
    'end': end.millisecondsSinceEpoch,
    'steps': steps,
    if (afterHome) 'afterHome': true,
    if (ask) 'ask': true,
  };

  static PendingBatch? fromJson(Map<String, dynamic> j) {
    final day = j['day'] as String?;
    final start = j['start'] as int?;
    final end = j['end'] as int?;
    final steps = j['steps'] as int?;
    if (day == null || start == null || end == null || steps == null || steps <= 0) return null;
    return PendingBatch(
      day: day,
      start: DateTime.fromMillisecondsSinceEpoch(start),
      end: DateTime.fromMillisecondsSinceEpoch(end),
      steps: steps,
      afterHome: j['afterHome'] as bool? ?? false,
      ask: j['ask'] as bool? ?? false,
    );
  }
}

extension on Iterable<PendingBatch> {
  int get totalSteps => fold(0, (s, b) => s + b.steps);
}

/// How long the times you were away and steps waiting for a check are kept.
const _twoDays = Duration(hours: 48);

mixin _Steps on ChangeNotifier {
  // What the steps need from the rest of Nūr (Store has them).
  Steps get steps;
  Places get places;
  LocationGate get _gate;
  LocationSource get location;
  abstract bool? locationAllowed;
  abstract Map<String, int> days;
  int get strideCm;
  int get todayMetres;
  String get _today;
  void _save();
  List<Light> setTodaySteps(int n);
  List<Light> _hourLight();
  bool _follow(double lat, double lng, DateTime at, double accuracyM);
  Future<void> followLocation();
  abstract String? placesHintDay;

  // ─── What Nūr may use ──────────────────────────────────────────────────────────────────────────

  /// Health Connect is connected (today's steps are read from the phone, also while Nūr is closed).
  bool connected = false;

  /// The phone's step counter may be used. Null until checked. Without it Nūr can't count at all.
  bool? counterOk;

  /// Activity recognition is wanted (on), not (off), or not yet told (null).
  bool? _walkDetection;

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
    _syncWalkDetection();
    notifyListeners();
  }

  /// Asks for the step counter. True if Nūr can count now.
  Future<bool> allowCounter() async {
    await steps.allowCounter();
    await checkAccess();
    return counterOk == true;
  }

  /// The step counter allowed: already, or asked now.
  Future<bool> counterReady() async => counterOk == true || await allowCounter();

  /// Asks for Health Connect steps (and the step counter first, if needed), then reads today again.
  Future<void> connectSteps() async {
    if (counterOk != true) await allowCounter();
    await steps.connect();
    await refresh();
  }

  /// Activity recognition only while the outdoor filter needs it: it tells walks from steps around the
  /// house while Nūr is closed. Asked again at each start (Android forgets it after an update).
  void _syncWalkDetection() {
    final want = counterOk == true && placeFilterLive;
    if (want == _walkDetection) return;
    _walkDetection = want;
    unawaited(steps.walkDetection(want));
  }

  /// Walk detection's state for Diagnostics: since when it is on, and the walks it saw (two days).
  Future<({DateTime? since, int walks})?> walkDetectionState() async {
    final e = await steps.walkEvents();
    if (e == null) return null;
    return (since: e.since, walks: e.events.where((x) => x.$2 == OnFoot.walkStart || x.$2 == OnFoot.runStart).length);
  }

  // ─── Today's steps ─────────────────────────────────────────────────────────────────────────────

  /// Today's steps as best known: the most of Health Connect, the live counter and walks.
  int stepsToday = 0;
  String? _stepsDay;

  /// Steps of walks in Nūr today (used when Health Connect isn't connected).
  Map<String, int> walkSteps = {};

  /// When steps were last seen as they came in; after that, steps arrive in a jump.
  DateTime? seenAt;

  /// The day before the last rollover with its steps then, and when Nūr last saw steps that day: the
  /// steps after are the ones it didn't see.
  (String, int)? rolledOver;
  DateTime? rolledOverSeenAt;

  /// The day Nūr was installed, and the steps Health Connect already had that day.
  String? installDay;
  int? beforeInstall;

  /// Reads today's steps from the phone and finds any new light. Returns the lights newly found.
  Future<List<Light>> refresh() async {
    await checkAccess();
    final hc = connected ? await steps.today() : null;
    final since = hc == null ? null : _sinceInstall(hc);
    final fresh = _setSteps(max(since ?? 0, walkSteps[_today] ?? 0), observed: since != null);
    if (connected) await _fillHistory();
    if (placeFilterLive) {
      // Questions Health Connect can answer now are settled first: the check would ask them.
      _track(_settleByTimeline((b) => b.ask, 'Health Connect has them now'));
      scheduleMicrotask(_runPlaceCheck);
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

  /// A walk in Nūr took [n] steps: they count today even without Health Connect.
  void addWalk(int n) {
    if (n <= 0) return;
    walkSteps = {_today: (walkSteps[_today] ?? 0) + n};
    _save();
  }

  void _rollDay(String day) {
    if (_stepsDay == day) return;
    if (_stepsDay != null) {
      rolledOver = (_stepsDay!, stepsToday);
      rolledOverSeenAt = seenAt;
    }
    stepsToday = 0;
    _stepsDay = day;
  }

  // ─── The phone's step counter ──────────────────────────────────────────────────────────────────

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

  /// Steps the live counter has added since Nūr started, glitches left out: the walk screen counts
  /// from this, never from the raw counter.
  int liveCount = 0;

  /// The counter's last trusted reading, while a faulty one is being waited out.
  int? _beforeGlitch;

  /// Nūr is in front, and the walk screen is open (every step is watched).
  bool _foreground = false;
  bool _walkOpen = false;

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

  /// The most steps a person can take in [elapsed] (running flat out is about 4 a second), with room
  /// for a sensor that hands over minutes of steps at once. Null when it can't be known.
  static int? _plausibleSteps(Duration? elapsed) => elapsed == null ? null : 2000 + max(0, elapsed.inSeconds) * 4;

  /// The steps the counter went up by since [from] (read [elapsed] ago): a counter that starts again
  /// from a small number after a restart counts from zero; one that jumps back or ahead by more than
  /// anyone can walk is a faulty sensor, and adds nothing. A glitch that passes picks up from the last
  /// trusted reading; a sensor that stays on its new number counts on from there.
  int _counterSince(int raw, int from, Duration? elapsed) {
    final plausible = _plausibleSteps(elapsed);
    final good = _beforeGlitch;
    if (good != null && raw >= good && (plausible == null || raw - good <= plausible)) {
      _beforeGlitch = null;
      return raw - good; // back to normal after one faulty reading
    }
    final since = raw >= from ? raw - from : raw; // after a restart the counter begins again
    if (plausible != null && since > plausible) {
      _beforeGlitch ??= from;
      CreditLog.add('IGNORED counter jump: $from → $raw in ${elapsed!.inSeconds}s (at most $plausible steps possible)');
      return 0;
    }
    _beforeGlitch = null;
    return since;
  }

  /// Of [since] steps on the counter since its last reading yesterday, today's: all of them up to 30 000
  /// (a night's few belong to the morning); more hold much of yesterday too, so today's share by the
  /// waking hours since. None of so many without the last reading's time.
  int _todaysShare(int since, DateTime now) {
    final from = _rawAt;
    if (since <= 30000) return since;
    final awake = from == null ? 0.0 : awakeMinutes(from, now);
    return awake <= 0 ? 0 : (since * awakeMinutes(DateTime(now.year, now.month, now.day), now) / awake).round();
  }

  void _onRaw(int raw) {
    if (raw < 0) return; // a broken reading
    final now = Clock.now();
    final day = _today;
    _rollDay(day);
    var n = stepsToday;
    final last = rawNow;
    if (last != null && raw == last) {
      // The same reading again; past midnight, the counter's count is today's from here.
      if (_rawDay != day) {
        _rawDay = day;
        _rawSteps = stepsToday;
        _rawAt = now;
        _save();
      }
      return;
    }
    // A first reading after a gap: its steps were taken since the counter was last read, not now (even
    // when Health Connect was read in between).
    final unseenFrom = last == null ? _rawAt : null;
    // The steps since the last reading (none on the very first: nothing to compare with).
    final since = _rawDay == null ? 0 : _counterSince(raw, _rawLast, _rawAt == null ? null : now.difference(_rawAt!));
    liveCount += since;
    if (_rawDay == day) {
      // The counter and Health Connect see the same steps: today's total is the larger of the two,
      // never both added (Health Connect may already hold a walk the counter reports late).
      n = max(n, _rawSteps + since);
    } else if (last == null) {
      // The night between yesterday and today: the counter can't tell yesterday evening's steps from
      // this morning's. With Health Connect, today's steps are its (read on refresh); without it, the
      // steps since are today's (_todaysShare).
      if (!connected && since > 0 && Store.gapDays(_rawDay!, day) == 1) n = max(n, _todaysShare(since, now));
    } else {
      n += since; // midnight passed while watching
    }
    rawNow = raw;
    _rawDay = day;
    _rawLast = raw;
    _rawAt = now;
    _rawSteps = max(stepsToday, n); // before saving: the counter and the steps belong together
    final fresh = [..._setSteps(n, unseenFrom: unseenFrom), ..._hourLight()];
    if (fresh.isNotEmpty) onFound?.call(fresh);
  }

  // ─── Which steps count ─────────────────────────────────────────────────────────────────────────

  /// Only outdoor walks count toward today's light (steps at your usual places don't).
  bool countOnlyOutdoor = false;

  /// For checking: count every step today anyway (this session only).
  bool countAnyway = false;

  /// Steps credited as outdoor, per day.
  Map<String, int> outdoorStepsPerDay = {};

  bool get placeFilterLive => countOnlyOutdoor && places.all.isNotEmpty;

  /// The steps that count toward today's light.
  int get stepsForGoal => placeFilterLive && !countAnyway ? outdoorStepsPerDay[_today] ?? 0 : stepsToday;

  void setCountAnyway(bool on) {
    countAnyway = on;
    setTodaySteps(stepsForGoal);
    notifyListeners();
  }

  void setCountOnlyOutdoor(bool on) {
    final wasLive = placeFilterLive;
    countOnlyOutdoor = on;
    _keepTodaySoFar(wasLive);
    setTodaySteps(stepsForGoal);
    _syncWalkDetection();
  }

  /// The filter just started (switched on, or the first place pinned with it on): what you walked
  /// today so far still counts, so today's light doesn't vanish; from now on only outdoor walks add.
  /// Steps still waiting for a place check are left to it.
  void _keepTodaySoFar(bool wasLive) {
    if (wasLive || !placeFilterLive || _stepsDay != _today) return;
    final soFar = stepsToday - pendingStepsToday;
    if (soFar > (outdoorStepsPerDay[_today] ?? 0)) outdoorStepsPerDay = {...outdoorStepsPerDay, _today: soFar};
  }

  /// Today's steps are now [n]. With only outdoor walks counting, each new step is counted, held for
  /// a place check, or left to the step timeline, by whether Nūr saw it and where you were.
  List<Light> _setSteps(int n, {bool observed = true, DateTime? unseenFrom}) {
    final now = Clock.now();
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
        // Without Health Connect, the counter's first reading of a day holds last evening's steps too:
        // they are judged from when it was last read.
        final from = !connected && unseenFrom != null && unseenFrom.isBefore(since) ? unseenFrom : since;
        _holdAtHome(day, from, now, delta);
        CreditLog.add('HELD +$delta: not watched live, after a HOME check — the step timeline decides (steps last seen ${_ago(from)})');
        _track(_judgeAfterHome(day, from, now, delta));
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

  /// Steps seen as they came in: by where the last check put you.
  void _attributeDelta(int delta, DateTime now) {
    switch (_walkOpen ? AtPlace.out : placeState) {
      case AtPlace.home:
        _holdAtHome(_today, now, now, delta);
        CreditLog.live('HELD', delta, 'state HOME (check ${_ago(lastPlaceCheckAt)}) — counted if the next check says OUT');
      case AtPlace.out:
        _addOutdoor(_today, delta);
        CreditLog.live('COUNTED', delta, _walkOpen ? 'walk screen open' : 'state OUT (check ${_ago(lastPlaceCheckAt)}, ${_fixInfo()})');
      case AtPlace.unknown when lastVerdict == AtPlace.home:
        // No word now (no fix: flight mode, indoors), home at the last: as at home until a check says OUT.
        _holdAtHome(_today, now, now, delta);
        CreditLog.live('HELD', delta, 'state UNKNOWN, HOME at the last verdict — counted if the next check says OUT');
      case AtPlace.unknown:
        _holdSteps(PendingBatch(day: _today, start: now, end: now, steps: delta));
        CreditLog.live('HELD', delta, 'state UNKNOWN (check ${_ago(lastPlaceCheckAt)})');
    }
  }

  String _ago(DateTime? t) => t == null ? 'never' : '${Clock.now().difference(t).inSeconds}s ago';

  // ─── Steps held, and steps counted ─────────────────────────────────────────────────────────────

  /// Steps waiting for a place check, the step timeline or your answer.
  List<PendingBatch> pendingBatches = [];

  /// Adds [b] to the steps waiting; [joins]: it continues the last batch, which grows instead.
  void _wait(PendingBatch b, bool Function(PendingBatch last) joins) {
    final last = pendingBatches.lastOrNull;
    pendingBatches = last != null && joins(last)
        ? [...pendingBatches.take(pendingBatches.length - 1), last.copyWith(end: b.end, steps: last.steps + b.steps)]
        : [...pendingBatches, b];
  }

  /// Holds [b] for the next check, joining the last batch if it continues it.
  void _holdSteps(PendingBatch b) {
    _hold(todayMetres);
    _wait(
      b,
      (last) =>
          last.waitsForCheck &&
          last.day == b.day &&
          !b.start.isBefore(last.end.subtract(const Duration(seconds: 1))) &&
          b.start.difference(last.end) <= const Duration(minutes: 1) &&
          b.end.difference(last.start) <= const Duration(minutes: 5),
    );
  }

  /// Holds steps taken after a HOME check: an OUT check counts them, a HOME one drops them.
  void _holdAtHome(String day, DateTime start, DateTime end, int steps) =>
      _wait(PendingBatch(day: day, start: start, end: end, steps: steps, afterHome: true), (last) => last.atHome && last.day == day);

  /// [n] of the steps held after a HOME check on [day] were a walk: no longer held.
  void _takeFromHome(String day, int n) {
    final kept = <PendingBatch>[];
    var left = n;
    for (final b in pendingBatches) {
      if (!b.atHome || b.day != day || left == 0) {
        kept.add(b);
      } else if (b.steps > left) {
        kept.add(b.copyWith(steps: b.steps - left));
        left = 0;
      } else {
        left -= b.steps;
      }
    }
    pendingBatches = kept;
  }

  /// [n] of the steps held after a HOME check on [day] were a walk: they count.
  void _countFromHome(String day, int n) {
    _takeFromHome(day, n);
    _creditOutdoor(day, n);
  }

  /// [steps] more outdoor steps on [day]; a past day's metres follow (today's come from setTodaySteps).
  void _addOutdoor(String day, int steps) {
    outdoorStepsPerDay = {...outdoorStepsPerDay, day: (outdoorStepsPerDay[day] ?? 0) + steps};
    if (day != _today) _raise(days = {...days}, day, outdoorStepsPerDay[day]!);
  }

  /// [steps] more outdoor steps on [day], shown at once.
  void _creditOutdoor(String day, int steps) {
    final before = todayMetres;
    _addOutdoor(day, steps);
    setTodaySteps(stepsForGoal);
    _noteAdded(before);
  }

  void _raise(Map<String, int> days, String day, int steps) {
    final m = metresFor(steps, strideCm);
    if (m > (days[day] ?? 0)) days[day] = m;
  }

  // ─── Steps Nūr didn't see, after you were home ─────────────────────────────────────────────────

  /// Your usual steps at home, learned on this phone: what steps Nūr didn't see are measured against.
  HomeHabits habits = HomeHabits();

  /// When a fix (Nūr's own, or the phone's last known: another app's) put you away from your places,
  /// over the last two days: only the times, no coordinates. One from while Nūr was closed tells that
  /// the steps then were not at home.
  List<DateTime> awayAt = [];

  /// The step timeline's answers still on their way: a check waits for them, so a quick HOME can't
  /// drop a walk the timeline is about to find.
  Future<void> _judging = Future.value();

  /// Adds [f] to what checks wait for; one that fails doesn't keep every later check waiting on it.
  void _track(Future<void> f) {
    final before = _judging;
    _judging = Future.wait([before, f.catchError((Object e) => debugPrint('Judging steps failed: $e'))]);
  }

  /// Steps after a HOME check: the step timeline tells the walk in them. Where it can't: the walks
  /// activity recognition saw, a fix from meanwhile that puts you out, or a walking pace all along,
  /// count them; with Health Connect the rest wait for it; without, your usual steps at home are left
  /// to the next check (dropped at home), and more become a question.
  Future<void> _judgeAfterHome(String day, DateTime start, DateTime end, int steps) async {
    final w = await _walked(start, end, steps);
    if (w != null) {
      CreditLog.add('TIMELINE +$steps: walking $w, around the house ${steps - w}');
      if (w > 0) _countFromHome(day, w);
      return;
    }
    // Without the step timeline: the walks activity recognition saw meanwhile; the rest was at home.
    if (await _onFoot(start, end, steps) case final f?) {
      final when = f.stretches.map((s) => '${hhmm(s.$1)}–${hhmm(s.$2)}').join(', ');
      CreditLog.add('WALKS +$steps: on foot $when, walking ${f.steps}, around the house ${steps - f.steps}');
      _countFromHome(day, f.steps);
      return;
    }
    if (steps < askMinSteps) return; // a few: the next check drops them at home, counts them out
    _remember(await _gate.peek());
    final b = PendingBatch(day: day, start: start, end: end, steps: steps, afterHome: true, ask: true);
    final d = _decideUnseen(b, wait: connected);
    if (d?.verdict == UnseenVerdict.walk) {
      CreditLog.add('COUNTED +$steps: not watched live, after a HOME check — ${d!.why}');
      _countFromHome(day, steps);
      return;
    }
    if (d?.verdict == UnseenVerdict.house) {
      CreditLog.add('HELD +$steps: ${d!.why} — dropped by a HOME check, counted by an OUT one');
      return;
    }
    _takeFromHome(day, steps);
    pendingBatches = [...pendingBatches, b];
    CreditLog.add(
      d == null
          ? "WAIT +$steps: the step timeline can't tell yet — counted if the next check says OUT; at home, Health Connect has until ${hhmm(end.add(Store.healthConnectGrace))}"
          : 'ASK +$steps: ${d.why} — counted if the next check says OUT, asked about if HOME',
    );
    _save();
    // The check that settles it: the one on its way waits for this; if the last one has just ended
    // (the counter's first reading can come after it), another, or the question waits for a later one.
    if (!_checking) scheduleMicrotask(_runPlaceCheck);
  }

  /// What becomes of [b], steps after you were home that the step timeline can't place: a walk (a fix
  /// from meanwhile puts you out, or a walking pace all along), around the house, or a question. With
  /// [wait] (Health Connect may still place them), only a walk is decided: null otherwise.
  ({UnseenVerdict verdict, String why})? _decideUnseen(PendingBatch b, {required bool wait}) {
    if (awayAt.where((t) => t.isAfter(b.start) && !t.isAfter(b.end)).firstOrNull case final t?) {
      return (verdict: UnseenVerdict.walk, why: 'a fix from ${hhmm(t)} has you away from your places then');
    }
    final j = judgeUnseen(b.steps, b.start, b.end, habits);
    return wait && j.verdict != UnseenVerdict.walk ? null : j;
  }

  /// Notes when [f] put you away from your places (two days, the last 30 times).
  void _remember(LocationFix? f) {
    if (f == null || decide(f, places.all) != AtPlace.out) return;
    final t = f.at.toLocal();
    final cutoff = Clock.now().subtract(_twoDays);
    if (!t.isAfter(cutoff) || awayAt.contains(t)) return;
    awayAt = [...awayAt.where((x) => x.isAfter(cutoff)), t]..sort();
    if (awayAt.length > 30) awayAt = awayAt.sublist(awayAt.length - 30);
  }

  /// The walks activity recognition saw from [start] to [end], and how many of [steps] they were.
  Future<({int steps, List<(DateTime, DateTime)> stretches})?> _onFoot(DateTime start, DateTime end, int steps) =>
      _quietly('Walk detection unreadable', () async {
        final e = await this.steps.walkEvents();
        return e == null ? null : onFootSteps(start, end, steps, e.events);
      });

  /// How many of [steps] from [start] to [end] were a walk, by the step timeline; null if it can't tell.
  Future<int?> _walked(DateTime start, DateTime end, int steps) => _quietly('Step timeline unavailable', () async {
    final records = await this.steps.stepRecords(start, end);
    return records == null ? null : walkedSteps(start, end, steps, records);
  });

  /// What [read] finds, or null when it fails ([what] says what failed).
  Future<T?> _quietly<T>(String what, Future<T?> Function() read) async {
    try {
      return await read();
    } catch (e) {
      debugPrint('$what: $e');
      return null;
    }
  }

  /// Settles the batches [which] picks, where the step timeline can tell now: their walk counts, the
  /// rest was around the house.
  Future<void> _settleByTimeline(bool Function(PendingBatch) which, String why) async {
    for (final b in pendingBatches.where(which).toList()) {
      final w = await _walked(b.start, b.end, b.steps);
      if (w == null || !pendingBatches.contains(b)) continue; // can't tell yet, or settled meanwhile
      pendingBatches = [...pendingBatches.where((p) => p != b)];
      CreditLog.add('TIMELINE +${b.steps}: walking $w, around the house ${b.steps - w} ($why)');
      if (b.ask && b.steps > w) habits.add(b.start, b.end, b.steps - w, now: Clock.now()); // after a HOME check
      _creditOutdoor(b.day, w);
      notifyListeners();
    }
  }

  // ─── Place checks ──────────────────────────────────────────────────────────────────────────────

  /// The last place check: its verdict now, the last HOME or OUT, when, and the fix.
  AtPlace placeState = AtPlace.unknown;
  AtPlace lastVerdict = AtPlace.unknown;
  DateTime? lastPlaceCheckAt;

  /// The last check's position, for Diagnostics: kept in memory only, never saved (no history of where
  /// you were on the phone either).
  LocationFix? lastPlaceCheckFix;
  bool _checking = false;
  DateTime? _noFixSince;
  Timer? _retryTimer;

  /// A place check is looking for a fix now; since when none could be had (null: the last one did).
  bool get checkingPlace => _checking;
  DateTime? get noFixSince => _noFixSince;

  /// Pins a place, renames or resizes one, or unpins it; then looks where you are.
  Future<bool> addPlace(Place p) async {
    final wasLive = placeFilterLive;
    final saved = places.add(p); // in the list at once, saved a moment later
    _keepTodaySoFar(wasLive); // before any step that comes meanwhile
    final ok = await saved;
    if (ok) placesHintDay = 'done'; // pinned: Today never asks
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
    setTodaySteps(stepsForGoal); // with a place or without one, other steps may count (saved too)
    _syncWalkDetection();
    scheduleMicrotask(_runPlaceCheck);
  }

  void _maybePlaceCheck() {
    if (!placeFilterLive || _checking) return;
    final at = lastPlaceCheckAt;
    if (at != null && Clock.now().difference(at) < const Duration(minutes: 1)) return;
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
      // Steps taken since the last check's fix: only a newer one can tell where they were.
      final lastFixAt = lastPlaceCheckFix?.at;
      final stepsSince = lastFixAt != null && pendingBatches.any((b) => !b.isQuestion && b.end.isAfter(lastFixAt));
      final fix = await _gate
          .read(settles: (f) => decide(f, places.all) != AtPlace.unknown, newerThan: stepsSince ? lastFixAt : null)
          .timeout(Store.placeCheckLimit, onTimeout: () => null);
      _remember(_gate.before); // perhaps another app's, from while Nūr was closed
      final now = Clock.now();
      if (fix == null) {
        CreditLog.again('CHECK → no usable fix');
        unawaited(_settleByTimeline((b) => b.waitsForCheck && now.difference(b.end) >= const Duration(minutes: 10), 'no fix for 10 min'));
        _retryAfterNoFix();
        return;
      }
      _follow(fix.lat, fix.lng, fix.at, fix.accuracy); // a precise fix also tells when you have travelled
      _remember(fix);
      // Including any the steps started while this one waited.
      for (Future<void>? j; !identical(j, _judging);) {
        await (j = _judging);
      }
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

  /// No fix: try again soon while Nūr is in front and steps wait for a check, until 10 minutes after
  /// the newest of them (new steps, new tries).
  void _retryAfterNoFix() {
    final now = Clock.now();
    _noFixSince ??= now;
    if (!_foreground) return;
    final waiting = [
      for (final b in pendingBatches)
        if (b.waitsForCheck) b.end,
    ];
    if (waiting.isEmpty) return;
    if (now.difference(waiting.reduce((a, b) => a.isAfter(b) ? a : b)) > const Duration(minutes: 10)) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(Store.noFixRetryDelay, _runPlaceCheck);
  }

  String _fixInfo() {
    final f = lastPlaceCheckFix;
    if (f == null) return 'no fix';
    final where = [for (final p in places.all) '${haversineM(f.lat, f.lng, p.lat, p.lng).round()} m from "${p.name}" (r ${p.radiusM})'];
    return 'fix ±${f.accuracy.round()} m, ${Clock.now().difference(f.at).inSeconds}s old, ${where.join(', ')}';
  }

  /// What a check at [at] saying [state] settles: OUT counts the batches it covers; HOME drops the
  /// steps around the house and counts batches reaching beyond 15 minutes of it. Many steps just
  /// before a HOME fix may be the walk home: judged like steps after a HOME check. Steps Health Connect
  /// couldn't place are counted, dropped or asked about at HOME (after its grace).
  void _resolvePending(DateTime at, AtPlace state) {
    if (state == AtPlace.unknown || pendingBatches.isEmpty) return;
    final kept = <PendingBatch>[];
    final now = Clock.now();
    final limit = now.add(const Duration(minutes: 1));
    for (final b in pendingBatches) {
      if (b.start.isAfter(limit)) {
        CreditLog.add('DROPPED +${b.steps}: batch stamped in the future (${hhmm(b.start)} on ${b.day})');
        continue;
      }
      if (b.isQuestion) {
        kept.add(b);
        continue;
      }
      if (b.ask && state == AtPlace.home) {
        if (_decideAtHome(b, now) case final k?) kept.add(k);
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
        final near = at.difference(b.start).abs() <= window && at.difference(b.end).abs() <= window;
        if (near && b.steps >= askMinSteps) {
          // Too many for the house in the last minutes: perhaps the walk home.
          kept.add(b.copyWith(afterHome: true));
          CreditLog.add(
            'HELD +${b.steps}: just before a HOME fix (batch ${hhmm(b.start)}–${hhmm(b.end)}) — judged as steps after a HOME check',
          );
          _track(_judgeAfterHome(b.day, b.start, b.end, b.steps));
          continue;
        }
        count = !near;
      }
      final desc = 'batch ${hhmm(b.start)}–${hhmm(b.end)}, starts ${at.difference(b.start).inMinutes} min before the fix';
      CreditLog.add(
        count
            ? 'COUNTED +${b.steps} by ${state == AtPlace.out ? 'OUT' : 'HOME (batch reaches past the 15-min home window)'} fix — $desc'
            : 'DROPPED +${b.steps} by HOME fix — $desc',
      );
      if (count) {
        _addOutdoor(b.day, b.steps);
      } else {
        habits.add(b.start, b.end, b.steps, now: now); // steps at home: what Nūr learns your usual from
      }
    }
    pendingBatches = kept;
  }

  /// Home again after steps no one could place ([b]: after a HOME check, too many for the house): a
  /// walk counts, around the house is dropped, else Today asks; while Health Connect may still place
  /// them, they wait. Returns what is still kept of them.
  PendingBatch? _decideAtHome(PendingBatch b, DateTime now) {
    final d = _decideUnseen(b, wait: connected && now.difference(b.end) < Store.healthConnectGrace);
    switch (d?.verdict) {
      case null:
        CreditLog.again(
          'WAIT +${b.steps}: home again — Health Connect has until ${hhmm(b.end.add(Store.healthConnectGrace))} to place them',
        );
        return b;
      case UnseenVerdict.walk:
        CreditLog.add('COUNTED +${b.steps}: ${d!.why}');
        _addOutdoor(b.day, b.steps);
      case UnseenVerdict.house:
        CreditLog.add('DROPPED +${b.steps}: home again, ${d!.why}');
        habits.add(b.start, b.end, b.steps, now: now);
      case UnseenVerdict.ask:
        CreditLog.add('ASK +${b.steps}: home again — Today asks (${d!.why})');
        return b.copyWith(afterHome: false);
    }
    return null;
  }

  // ─── "Were you outside?" ───────────────────────────────────────────────────────────────────────

  List<PendingBatch> get _questions => [...pendingBatches.where((b) => b.isQuestion)];

  /// Steps Today asks about: were you outside?
  int get askSteps => _questions.totalSteps;

  /// When the steps Today asks about were taken: the first's day, from its start to the last's end.
  ({String day, DateTime from, DateTime to})? get askSpan {
    final asked = _questions;
    if (asked.isEmpty) return null;
    DateTime earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
    DateTime latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;
    return (
      day: asked.map((b) => b.day).reduce((a, b) => a.compareTo(b) <= 0 ? a : b),
      from: asked.map((b) => b.start).reduce(earliest),
      to: asked.map((b) => b.end).reduce(latest),
    );
  }

  /// Your answer to "were you outside?".
  void answerAsk(bool outside) {
    final asked = _questions;
    pendingBatches = [...pendingBatches.where((b) => !b.isQuestion)];
    CreditLog.add('${outside ? 'COUNTED' : 'DROPPED'} +${asked.totalSteps}: answered "${outside ? 'outside' : 'at home'}"');
    if (!outside) {
      for (final b in asked) {
        habits.add(b.start, b.end, b.steps, answered: true, now: Clock.now()); // so much is usual for you at home
      }
      _save();
      return;
    }
    for (final b in asked) {
      _creditOutdoor(b.day, b.steps);
    }
  }

  // ─── What Today shows while steps are settled ──────────────────────────────────────────────────

  /// Metres shown while new steps are being settled, and when some were just added.
  int? _heldMetres;
  DateTime? _justAddedAt;
  Timer? _justAddedTimer;

  int _pendingToday(bool Function(PendingBatch) test) => pendingBatches.where((b) => b.day == _today && test(b)).totalSteps;
  int get pendingStepsToday => _pendingToday((_) => true);
  int get pendingStepsShown => _pendingToday((b) => b.waitsForCheck && !_quietWithoutFix(b));

  /// Held 10 minutes with no fix to be had (flight mode, indoors with only GPS): no longer shown as
  /// being counted; the next fix settles them.
  bool _quietWithoutFix(PendingBatch b) => _noFixSince != null && Clock.now().difference(b.end) >= const Duration(minutes: 10);

  bool get _pendingUp => placeFilterLive && !countAnyway && pendingStepsShown > 0 && !(_checking && _noFixSince == null);
  bool get showingJustAdded => _justAddedAt != null && Clock.now().difference(_justAddedAt!) < Store.justAddedShownFor;
  bool get countingLineUp => _pendingUp || showingJustAdded;

  /// The metres to show now, and how many are being counted up on top.
  int get shownMetres => _heldMetres != null && countingLineUp ? min(_heldMetres!, todayMetres) : todayMetres;
  int get countingMetres => (_pendingUp ? metresFor(pendingStepsShown, strideCm) : 0) + todayMetres - shownMetres;

  /// Keeps the shown metres while new steps are settled.
  void _hold(int metres) {
    if (_heldMetres != null && countingLineUp) return;
    _heldMetres = metres;
  }

  /// Many metres at once (50+): show them counting up for a moment.
  void _noteAdded(int before) {
    if (todayMetres - before < 50) return;
    _hold(before);
    _justAddedAt = Clock.now();
    notifyListeners();
    _justAddedTimer?.cancel();
    _justAddedTimer = Timer(Store.justAddedShownFor + const Duration(milliseconds: 50), notifyListeners);
  }

  // ─── Past days ─────────────────────────────────────────────────────────────────────────────────

  /// The last day history was filled from Health Connect.
  String? historyDay;
  bool _fillingHistory = false;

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
      final now = Clock.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final earliest = DateTime(now.year, now.month, now.day - 30);
      final added = <String, int>{}, raised = <String, int>{}; // what the past days gain
      for (
        var day = last.isBefore(earliest) ? earliest : last;
        day.isBefore(todayStart);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        final n = await steps.stepsOn(day);
        if (n == null) return;
        if (n <= 0) continue;
        final key = Store.dayKey(day);
        if (placeFilterLive) {
          final seen = rolledOver?.$1 == key ? rolledOver!.$2 : (days.containsKey(key) || outdoorStepsPerDay.containsKey(key) ? null : 0);
          if (seen == null || n <= seen) continue;
          // Steps Nūr didn't see that day (after it last did, or all day): no check can tell where you
          // were now. The step timeline tells the walks in them; without one, they count.
          final dayEnd = DateTime(day.year, day.month, day.day + 1);
          final seenThen = rolledOver?.$1 == key ? rolledOverSeenAt : null;
          final from = seenThen != null && seenThen.isAfter(day) && seenThen.isBefore(dayEnd) ? seenThen : day;
          final unseen = n - seen;
          final w = await _walked(from, dayEnd, unseen);
          CreditLog.add(
            w == null
                ? "COUNTED +$unseen on $key: not seen by Nūr that day after ${hhmm(from)}, no step timeline to tell"
                : 'TIMELINE +$unseen on $key: walking $w, around the house ${unseen - w} (not seen by Nūr that day after ${hhmm(from)})',
          );
          added[key] = w ?? unseen;
        } else {
          raised[key] = n;
        }
      }
      // Into the days as they are now: steps may have been counted while Health Connect answered.
      final d = {...days}, out = {...outdoorStepsPerDay};
      for (final MapEntry(:key, :value) in added.entries) {
        out[key] = (out[key] ?? 0) + value;
        _raise(d, key, out[key]!);
      }
      for (final MapEntry(:key, :value) in raised.entries) {
        _raise(d, key, value);
      }
      days = d;
      outdoorStepsPerDay = out;
      historyDay = today;
      _save();
    } finally {
      _fillingHistory = false;
    }
  }

  // ─── Saving, and forgetting ────────────────────────────────────────────────────────────────────

  Map<String, Object?> _stepsJson() => {
    'walkSteps': walkSteps,
    'steps': {
      'day': _stepsDay,
      'n': stepsToday,
      'rawDay': _rawDay,
      'raw': _rawLast,
      'rawSteps': _rawSteps,
      'rawAt': _rawAt?.millisecondsSinceEpoch,
      'seenAt': seenAt?.millisecondsSinceEpoch,
      'historyDay': historyDay,
      'rolledOver': rolledOver == null
          ? null
          : {'day': rolledOver!.$1, 'n': rolledOver!.$2, 'seenAt': rolledOverSeenAt?.millisecondsSinceEpoch},
      'installDay': installDay,
      'beforeInstall': beforeInstall,
    },
    'countOnlyOutdoor': countOnlyOutdoor,
    'outdoorStepsPerDay': outdoorStepsPerDay,
    'pendingBatches': [for (final b in pendingBatches) b.toJson()],
    'placeState': placeState.name,
    'lastVerdict': lastVerdict.name,
    'lastPlaceCheckAt': lastPlaceCheckAt?.millisecondsSinceEpoch,
    'homeHabits': habits.toJson(),
    'awayAt': [for (final t in awayAt) t.millisecondsSinceEpoch],
  };

  /// Reads what [_stepsJson] saved (after the days and the stride: old steps may count on past days).
  void _readSteps(Map<String, dynamic> j) {
    walkSteps = _map(j['walkSteps']);
    if (j['steps'] case final Map st) {
      _stepsDay = st['day'] as String?;
      stepsToday = st['n'] as int? ?? 0;
      _rawDay = st['rawDay'] as String?;
      _rawLast = st['raw'] as int? ?? 0;
      _rawSteps = st['rawSteps'] as int? ?? 0;
      _rawAt = _time(st['rawAt']);
      seenAt = _time(st['seenAt']);
      historyDay = st['historyDay'] as String?;
      if (st['rolledOver'] case {'day': final String day, 'n': final int n} && final Map r) {
        rolledOver = (day, n);
        rolledOverSeenAt = _time(r['seenAt']);
      }
      installDay = st['installDay'] as String?;
      beforeInstall = st['beforeInstall'] as int?;
    }
    countOnlyOutdoor = j['countOnlyOutdoor'] as bool? ?? false;
    outdoorStepsPerDay = _map(j['outdoorStepsPerDay']);
    // Steps held for more than 48 hours: no check will settle them now. Those left after a HOME check
    // (the step timeline found no walk in them) were around the house; the rest count.
    final cutoff = Clock.now().subtract(_twoDays);
    pendingBatches = [];
    for (final x in j['pendingBatches'] as List? ?? const []) {
      if (x is! Map<String, dynamic>) continue;
      final b = PendingBatch.fromJson(x);
      if (b == null) continue;
      if (b.end.isAfter(cutoff)) {
        pendingBatches.add(b);
        continue;
      }
      if (b.atHome) {
        CreditLog.add('DROPPED +${b.steps} on app start: steps after a HOME check from ${b.day}, older than 48 h');
        continue;
      }
      CreditLog.add('COUNTED +${b.steps} on app start: pending batch from ${b.day} older than 48 h');
      _addOutdoor(b.day, b.steps); // a past day: its metres follow
    }
    habits = HomeHabits.fromJson(j['homeHabits']);
    awayAt = [
      for (final x in j['awayAt'] as List? ?? const [])
        if (x is int && DateTime.fromMillisecondsSinceEpoch(x).isAfter(cutoff)) DateTime.fromMillisecondsSinceEpoch(x),
    ];
    AtPlace? atPlace(Object? name) => AtPlace.values.asNameMap()[name];
    lastVerdict = atPlace(j['lastVerdict'] ?? j['placeState']) ?? AtPlace.unknown;
    // The last check still counts if it was within 15 minutes.
    final checked = _time(j['lastPlaceCheckAt']);
    if (checked != null && Clock.now().difference(checked).abs() <= const Duration(minutes: 15)) {
      lastPlaceCheckAt = checked;
      placeState = atPlace(j['placeState']) ?? AtPlace.unknown;
    }
  }

  /// "Forget all walks": the steps' part.
  void _forgetSteps() {
    stepsToday = 0;
    walkSteps = {};
    // The outdoor filter's too: else today's outdoor steps come back at the next count.
    outdoorStepsPerDay = {};
    pendingBatches = [];
    habits = HomeHabits();
    awayAt = [];
    // Walk detection's times too: off (Android's side forgets them), then on again if still wanted.
    _walkDetection = null;
    unawaited(steps.walkDetection(false).then((_) => _syncWalkDetection()));
  }
}
