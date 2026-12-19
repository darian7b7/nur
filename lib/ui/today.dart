// The one screen: today's sky, how far you walked into the light, the latest verse you found, and the
// door: Go out. For harder days: a smaller goal, a new way, and words for the weather.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../clock.dart';
import '../core/light.dart';
import '../core/names.dart';
import '../core/sun_times.dart';
import '../dev_tools.dart';
import '../places.dart';
import '../store.dart';
import 'collection.dart';
import 'diagnostics.dart';
import 'light_card.dart';
import 'name_page.dart';
import 'places_ui.dart';
import 'premium.dart';
import 'qibla.dart';
import 'settings.dart';
import 'sky.dart';
import 'theme.dart';
import 'walk.dart';
import 'words.dart';

class Today extends StatefulWidget {
  const Today({super.key});

  @override
  State<Today> createState() => _TodayState();
}

class _TodayState extends State<Today> with WidgetsBindingObserver {
  Timer? _timer;
  int? _newWay; // which New way rule, if one is on

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refresh();
    });
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  // Back in the app: the steps of the walk you just took.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final store = StoreScope.of(context);
    await store.refresh();
    await store.planReminder();
  }

  Future<void> _go({bool rainy = false}) async {
    final store = StoreScope.of(context);
    // A walk needs the step counter: ask first, never start a walk that can't count.
    if (!await store.counterReady()) return;
    if (!mounted) return;
    HapticFeedback.mediumImpact(); // a light tap: on your way
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, a, _) => FadeTransition(
          opacity: a,
          child: WalkScreen(newWay: _newWay == null ? null : context.l.newWayRule(_newWay!), rainy: rainy),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final target = store.progress;
    final m = store.shownMetres; // held while new metres are being counted
    final now = Clock.now();
    final found = foundToday(m, now, store.goal, store.seenBefore);
    final next = nextToday(m, now, store.goal, store.seenBefore);
    final hard = store.isHardDay;
    // The last third of the night, until Fajr: its card instead of the light.
    final third = store.lat == null || store.lng == null ? null : lastThirdOfNightFor(now, store.lat!, store.lng!);
    final inLastThird = third != null && !now.isBefore(third.$1) && now.isBefore(third.$2);
    final l = context.l;

    final Light card;
    final String cardLabel;
    if (hard && m < hardDayMetres) {
      card = hardDayFor(now);
      cardLabel = l.cardHardDay;
    } else if (found.isNotEmpty) {
      card = found.last;
      final at = context.dist(foundAt(found.last, now, store.goal, store.seenBefore) ?? 0);
      cardLabel = store.foundBefore(found.last) ? l.cardFoundAgainAt(at) : l.cardFoundAt(at);
    } else {
      card = beforeFirstStep(now, store.todaySunTimes); // dawn's light in the morning, else why we walk
      cardLabel = l.cardBeforeFirstStep;
    }
    // The full light reached: today's name of Allah, once a new light found has been read, until it is
    // opened (then it is in the Names tab, and the card is the latest light again).
    final name = found.isNotEmpty && store.isNew(found.last) || !store.isNewName ? null : store.nameToday;

    return Scaffold(
      body: Sky(
        progress: target,
        lat: store.lat,
        lng: store.lng,
        realTime: true,
        builder: (context, p) {
          final ink = inkOn(p), muted = mutedOn(p);
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _PullToRefresh(
                  onRefresh: _refresh,
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Text(
                                    l.appTitle,
                                    style: TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w300, letterSpacing: 1.5),
                                  ),
                                  if (store.supporter) const SupporterMark(),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: l.tooltipQibla,
                                    onPressed: () => openQibla(context),
                                    icon: Icon(Icons.explore_outlined, color: ink),
                                  ),
                                  IconButton(
                                    tooltip: l.tooltipCollection,
                                    onPressed: () => openCollection(context),
                                    icon: Icon(Icons.auto_awesome_outlined, color: ink),
                                  ),
                                  IconButton(
                                    tooltip: l.tooltipSettings,
                                    onPressed: () => showSettings(context),
                                    icon: Icon(Icons.tune_rounded, color: ink),
                                  ),
                                ],
                              ),
                              if (store.counterOk == false) ...[const SizedBox(height: 8), _StepsOff(progress: p)],
                              SizedBox(height: max(24, box.maxHeight * 0.06)),
                              FadeIn(
                                child: Column(
                                  children: [
                                    Text(
                                      hard ? l.hardDayHeading : (target >= 1 ? l.fullLightToday : l.todaysLight),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: muted, fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 6),
                                    // Hold the distance: Diagnostics (developer builds only, see dev_tools.dart).
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onLongPress: devTools ? () => showDiagnostics(context) : null,
                                      child: FittedBox(
                                        child: Text(
                                          context.dist(m),
                                          style: TextStyle(
                                            color: ink,
                                            fontSize: 64,
                                            fontWeight: FontWeight.w200,
                                            letterSpacing: -1,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Text(l.ofGoal(context.dist(store.todayGoal)), style: TextStyle(color: muted, fontSize: 16)),
                                    if (store.counterOk == true && !store.connected && m == 0) ...[
                                      const SizedBox(height: 4),
                                      _CountingFromNow(progress: p),
                                    ],
                                    if (store.placeFilterLive || store.showingJustAdded || store.showPlacesHint) ...[
                                      const SizedBox(height: 4),
                                      _PlaceStatus(progress: p),
                                    ],
                                  ],
                                ),
                              ),
                              // The sun and the path show here; shorter screens give way, and so does the sky for a
                              // question under the distance (the buttons below stay in view).
                              SizedBox(height: ((box.maxHeight - 600).clamp(24.0, 260.0) - (_asking(store) ? 80 : 0)).clamp(24.0, 260.0)),
                              FadeIn(
                                delay: const Duration(milliseconds: 300),
                                child: AnimatedSize(
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topCenter,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 800),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    child: inLastThird
                                        ? Glass(
                                            key: const ValueKey('lastThird'),
                                            progress: p,
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Icon(Icons.auto_awesome_rounded, size: 18, color: gold),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    l.lastThird(hhmm(third.$2)),
                                                    style: TextStyle(color: ink, fontSize: 17, height: 1.45),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : name != null
                                        ? _NameCard(key: ValueKey('name $name'), index: name, progress: p, isNew: store.isNewName)
                                        : LightCard(
                                            key: ValueKey(card.id),
                                            light: card,
                                            progress: p,
                                            label: cardLabel,
                                            isNew: store.isNew(card),
                                            today: found,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 20,
                                child: Text(context.nextLight(next), style: TextStyle(color: mutedOnLand(target))), // on the hills
                              ),
                              const SizedBox(height: 14),
                              FadeIn(
                                delay: const Duration(milliseconds: 500),
                                child: Column(
                                  children: [
                                    if (_newWay != null) ...[
                                      Glass(
                                        progress: p,
                                        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
                                        child: Row(
                                          children: [
                                            Icon(Icons.alt_route_rounded, color: ink, size: 20),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(l.newWayRule(_newWay!), style: TextStyle(color: ink, height: 1.35)),
                                            ),
                                            IconButton(
                                              tooltip: l.tooltipAnotherWay,
                                              onPressed: () => setState(() => _newWay = _pickWay(_newWay)),
                                              icon: Icon(Icons.refresh_rounded, color: muted, size: 20),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                        onPressed: _go,
                                        style: skyButtonStyle(p),
                                        icon: const Icon(Icons.wb_twilight_rounded),
                                        label: Text(target >= 1 ? l.walkMore : l.goOut),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _Chip(
                                            progress: p,
                                            icon: hard ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                            label: l.hardDay,
                                            on: hard,
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              store.setHardDay(!hard); // walked that far already: its light is on the card
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _Chip(
                                            progress: p,
                                            icon: Icons.alt_route_rounded,
                                            label: l.newWay,
                                            on: _newWay != null,
                                            onTap: () => setState(() => _newWay = _newWay == null ? _pickWay(null) : null),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _Chip(
                                            progress: p,
                                            icon: Icons.umbrella_outlined,
                                            label: l.weather,
                                            onTap: () => _weather(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  int _pickWay(int? not) {
    final options = [
      for (var i = 0; i < newWayCount; i++)
        if (i != not) i,
    ];
    return options[Random().nextInt(options.length)];
  }

  void _weather(BuildContext context) {
    showNightSheet<void>(
      context,
      (sheet) => _WeatherSheet(
        onGo: (w) {
          Navigator.of(sheet).pop();
          _go(rainy: w == Weather.rain);
        },
      ),
    );
  }
}

/// Pull down to refresh. Unlike RefreshIndicator, the circle follows the finger back up as well (the page
/// stays put while it is out): let go above the line and nothing happens. Moves only while pulled or
/// refreshing.
class _PullToRefresh extends StatefulWidget {
  const _PullToRefresh({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child; // a scroll view that can always scroll

  @override
  State<_PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<_PullToRefresh> with SingleTickerProviderStateMixin {
  static const _line = 100.0; // pulled this far: let go to refresh
  late final _pull = AnimationController.unbounded(vsync: this); // how far, following the finger
  bool _dragging = false, _atTop = true, _refreshing = false;

  bool get _pulled => _dragging && _pull.value > 0;

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    _atTop = n.metrics.extentBefore <= 0;
    if (n is ScrollStartNotification && n.dragDetails != null) _dragging = true; // a drag up or down, not sideways
    return false;
  }

  void _move(PointerMoveEvent e) {
    if (!_dragging || _refreshing) return;
    if (_pull.value > 0 || (_atTop && e.delta.dy > 0)) {
      final before = _pull.value;
      _pull.value = max(0.0, before + e.delta.dy);
      if (before < _line && _pull.value >= _line) HapticFeedback.selectionClick(); // far enough: let go to refresh
    }
  }

  Future<void> _letGo() async {
    _dragging = false;
    if (_refreshing || _pull.value <= 0) return;
    if (_pull.value < _line) {
      _pull.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut); // not far enough: undone
      return;
    }
    setState(() => _refreshing = true);
    _pull.animateTo(_line, duration: const Duration(milliseconds: 150));
    try {
      // Spinning a moment at least: a refresh done in a blink would look like nothing happened.
      await Future.wait([widget.onRefresh(), Future<void>.delayed(const Duration(milliseconds: 700))]);
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
        _pull.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return Stack(
      children: [
        Listener(
          onPointerMove: _move,
          onPointerUp: (_) => _letGo(),
          onPointerCancel: (_) => _letGo(),
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: ScrollConfiguration(
              behavior: behavior.copyWith(physics: _StillWhilePulled(() => _pulled, parent: behavior.getScrollPhysics(context))),
              child: widget.child,
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _pull,
          builder: (context, _) {
            final t = (_pull.value / _line).clamp(0.0, 1.0);
            return Positioned(
              top: 60 * t - 20, // from just above the top to 40 below it
              left: 0,
              right: 0,
              child: t == 0
                  ? const SizedBox.shrink()
                  : Center(
                      child: Opacity(
                        opacity: t,
                        child: RefreshProgressIndicator(value: _refreshing ? null : 0.8 * t),
                      ),
                    ),
            );
          },
        ),
      ],
    );
  }
}

/// The page under a pull to refresh: still while the circle is out (the finger moves the circle), and at
/// the top a pull down never moves it.
class _StillWhilePulled extends ScrollPhysics {
  const _StillWhilePulled(this.pulled, {super.parent});

  final bool Function() pulled;

  @override
  _StillWhilePulled applyTo(ScrollPhysics? ancestor) => _StillWhilePulled(pulled, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      pulled() || (offset > 0 && position.pixels <= position.minScrollExtent) ? 0 : super.applyPhysicsToUserOffset(position, offset);
}

/// Today's name of Allah: the Arabic large, and (not for Arabic readers) its Latin letters and meaning.
/// A gold edge until opened; tapped, its page.
class _NameCard extends StatelessWidget {
  const _NameCard({super.key, required this.index, required this.progress, required this.isNew});

  final int index;
  final double progress;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final name = names99[index];
    final ar = context.lang == 'ar';
    return Glass(
      progress: progress,
      edge: isNew ? goldOn(progress) : null,
      onTap: () {
        StoreScope.of(context).readName();
        openName(context, index);
      },
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: goldOn(progress)),
              const SizedBox(width: 6),
              Text(
                context.l.namesToday.toUpperCase(),
                style: TextStyle(color: mutedOn(progress), fontSize: 12, letterSpacing: ar ? 0 : 1.1, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Text(
            name.arabic,
            style: TextStyle(color: inkOn(progress), fontFamily: 'Amiri', fontSize: 40, height: 1.7),
          ),
          if (!ar) ...[
            Text(
              name.latinIn(context.lang),
              style: TextStyle(color: mutedOn(progress), fontSize: 15, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              name.meaningIn(context.lang),
              textAlign: TextAlign.center,
              style: TextStyle(color: inkOn(progress), fontSize: 17, height: 1.35, fontWeight: FontWeight.w500),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.progress, required this.icon, required this.label, required this.onTap, this.on = false});

  final double progress;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final ink = inkOn(progress);
    return Glass(
      progress: progress,
      radius: 18,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      onTap: onTap,
      child: Semantics(
        selected: on,
        child: Column(
          children: [
            Icon(icon, size: 20, color: on ? goldOn(progress) : ink),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                label,
                style: TextStyle(color: ink, fontSize: 13, fontWeight: on ? FontWeight.w700 : FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// No weather is a reason to stay in: what to wear, and for rain, the Prophet's ﷺ way with it.
class _WeatherSheet extends StatefulWidget {
  const _WeatherSheet({required this.onGo});

  final void Function(Weather) onGo;

  @override
  State<_WeatherSheet> createState() => _WeatherSheetState();
}

class _WeatherSheetState extends State<_WeatherSheet> {
  var _w = Weather.rain;

  @override
  Widget build(BuildContext context) {
    const ink = cream;
    final l = context.l;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.weatherQuestion,
              style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final w in Weather.values) sheetChip(l.weatherLabel(w), _w == w, () => setState(() => _w = w))],
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Column(
                key: ValueKey(_w),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.weatherTip(_w), style: TextStyle(color: ink.withValues(alpha: 0.85), fontSize: 16, height: 1.45)),
                  if (_w == Weather.rain) ...[
                    const SizedBox(height: 16),
                    LightCard(light: rainFor(Clock.now()), progress: 0, label: l.rainIsMercy, maxLines: 8, onTap: () {}),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => widget.onGo(_w),
                style: skyButtonStyle(0),
                child: Text(_w == Weather.rain ? l.goOutInRain : l.goOutAnyway),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when the step counter isn't allowed: nothing would move, so say so and offer the switch.
class _StepsOff extends StatelessWidget {
  const _StepsOff({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final ink = inkOn(progress);
    return Glass(
      progress: progress,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 14),
      child: Row(
        children: [
          Icon(Icons.directions_walk_rounded, color: ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.stepsOff,
                  style: TextStyle(color: ink, fontWeight: FontWeight.w700),
                ),
                Text(context.l.stepsOffBody, style: TextStyle(color: mutedOn(progress), height: 1.3)),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: gold),
            onPressed: store.allowCounter,
            child: Text(context.l.turnOn),
          ),
        ],
      ),
    );
  }
}

/// Under the distance, without Health Connect: only steps from now on count; a tap connects it.
class _CountingFromNow extends StatelessWidget {
  const _CountingFromNow({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: StoreScope.of(context).connectSteps,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Text(
        context.l.countingFromNow,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: mutedOn(progress), fontSize: 13, height: 1.3),
      ),
    ),
  );
}

/// A question shows under the distance: "Were you outside?" or "At home now? Pin it".
bool _asking(Store store) => !store.countingLineUp && (store.showPlacesHint || (store.placeFilterLive && store.askSteps > 0));

/// Under the distance: the metres being counted, the question about steps while Nūr was closed, the
/// hint to pin a place, or "Counting anyway". A tap opens what counts here (with the outdoor filter).
class _PlaceStatus extends StatelessWidget {
  const _PlaceStatus({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    final String? text;
    if (store.countingLineUp) {
      text = l.beingCounted(context.distExact(store.countingMetres));
    } else if (store.askSteps > 0) {
      return _askOutside(context, store);
    } else if (store.showPlacesHint) {
      return _placesHint(context, store);
    } else {
      text = store.placeFilterLive && store.countAnyway ? l.countingAnyway : null;
    }
    if (text == null) return const SizedBox.shrink();
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: store.placeFilterLive ? () => _open(context) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: mutedOn(progress), fontSize: 13, height: 1.35),
        ),
      ),
    );
  }

  Widget _askOutside(BuildContext context, Store store) {
    final l = context.l;
    return _question(_askText(context, store), [(l.yesOutside, () => store.answerAsk(true)), (l.noAtHome, () => store.answerAsk(false))]);
  }

  /// A quiet question under the light, and its answers: side by side where they fit, one under the
  /// other where not (long words, large text).
  Widget _question(String text, List<(String, VoidCallback)> answers) {
    final ink = inkOn(progress);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedOn(progress), fontSize: 13, height: 1.35),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final (label, onPressed) in answers)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: ink, visualDensity: const VisualDensity(horizontal: -2, vertical: -2)),
                onPressed: onPressed,
                child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ],
    );
  }

  /// "600 m between 14:20 and 15:00, while Nūr was closed. Were you outside?", "since yesterday
  /// 18:20" when the steps reach back into last evening, yesterday's or older with their day.
  String _askText(BuildContext context, Store store) {
    final l = context.l;
    final amount = context.distExact(metresFor(store.askSteps, store.strideCm));
    final span = store.askSpan!;
    final (from, to) = (hhmm(span.from), hhmm(span.to));
    final now = Clock.now();
    if (span.day == Store.dayKey(now)) {
      // Without Health Connect, the first steps of a day can reach back into last evening.
      final midnight = DateTime(now.year, now.month, now.day);
      return span.from.isBefore(midnight) ? l.askOutsideSinceYesterday(amount, from) : l.askOutside(amount, from, to);
    }
    if (span.day == Store.dayKey(DateTime(now.year, now.month, now.day - 1))) return l.askOutsideYesterday(amount, from, to);
    return l.askOutsideOn(amount, DateFormat.MMMd(context.lang).format(DateTime.tryParse(span.day) ?? span.from), from, to);
  }

  /// "At home now? Pin it…": asked once. Pinned, only outdoor walks count; "No thanks", never again.
  Widget _placesHint(BuildContext context, Store store) {
    final l = context.l;
    return _question(l.placesHint, [
      (
        l.placesHintYes,
        () async {
          await showPinPlaceSheet(context); // a place pinned also ends the question
          if (store.places.all.isNotEmpty) store.setCountOnlyOutdoor(true);
        },
      ),
      (l.placesHintNo, store.placesHintDone),
    ]);
  }

  /// What counts here: "Counting anyway", pinning this place, and your usual places in Settings.
  void _open(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    const ink = cream;
    showNightSheet<void>(
      context,
      scrollControlled: false,
      (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                value: store.countAnyway,
                activeThumbColor: gold,
                title: Text(
                  l.countingAnyway,
                  style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
                ),
                onChanged: (v) {
                  store.setCountAnyway(v);
                  Navigator.of(sheet).pop();
                },
              ),
              if (store.places.all.length < Places.max)
                ListTile(
                  leading: const Icon(Icons.add_location_alt_outlined, color: gold),
                  title: Text(l.addThisPlace, style: const TextStyle(color: ink)),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    showPinPlaceSheet(context);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.tune_rounded, color: gold),
                title: Text(l.yourUsualPlaces, style: const TextStyle(color: ink)),
                onTap: () {
                  Navigator.of(sheet).pop();
                  showSettings(context, anchor: SettingsAnchor.places);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
