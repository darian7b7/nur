// A walk: the hills and the path light up with every step, and the light along the way appears as you
// reach it.
// The phone can go in your pocket: steps keep counting, and the light waits for you when you look.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../clock.dart';
import '../core/light.dart';
import '../store.dart';
import 'light_card.dart';
import 'sky.dart';
import 'theme.dart';
import 'words.dart';

class WalkScreen extends StatefulWidget {
  const WalkScreen({super.key, this.newWay, this.rainy = false});

  final String? newWay;
  final bool rainy;

  @override
  State<WalkScreen> createState() => _WalkScreenState();
}

class _WalkScreenState extends State<WalkScreen> with SingleTickerProviderStateMixin {
  late final Store _store = StoreScope.of(context);
  late final Ticker _ticker;
  Duration _elapsed = Duration.zero;
  int? _startLive; // the store's live count when the counter was first heard on this walk
  int? _startToday; // today's steps when the walk began: Health Connect's view, if the counter is silent
  var _steps = 0;
  Light? _justFound;
  Timer? _hideFound;
  var _ending = false;
  void Function(List<Light>)? _before;

  int get _walkMetres => metresFor(_steps, _store.strideCm);

  @override
  void initState() {
    super.initState();
    // No wake lock: the screen may sleep in your pocket, and the step counter keeps counting.
    // The clock changes once a second: only then is the screen built again (the sky moves on its own,
    // its sun and moon once a minute, as on Today).
    _ticker = createTicker((e) {
      final next = e.inSeconds != _elapsed.inSeconds;
      _elapsed = e;
      if (next) setState(() {});
    })..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _before = _store.onFound;
      _store.onFound = (fresh) => _found(fresh.last); // light found on the walk shows here
      _store.addListener(_onSteps);
      _store.setWalkMode(true); // every step on a walk is outside
      _store.startLive();
      _onSteps();
    });
  }

  /// The walk's steps: from the live counter (glitches already left out by the store); on a phone whose
  /// counter stays silent or has failed, from today's steps as Health Connect reports them.
  void _onSteps() {
    if (_ending || !mounted) return;
    _startToday ??= _store.stepsToday;
    var n = 0;
    if (_store.rawNow != null) {
      _startLive ??= _store.liveCount;
      n = _store.liveCount - _startLive!;
    } else if (_startLive == null) {
      n = _store.stepsToday - _startToday!;
    }
    if (n > _steps) setState(() => _steps = n);
  }

  void _found(Light l) {
    if (!mounted) return;
    HapticFeedback.mediumImpact(); // felt in the hand: look, a light
    setState(() => _justFound = l);
    _hideFound?.cancel();
    _hideFound = Timer(const Duration(seconds: 12), () {
      if (mounted) setState(() => _justFound = null);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _store.removeListener(_onSteps);
    _store.setWalkMode(false);
    if (_store.onFound != null && _before != _store.onFound) _store.onFound = _before;
    _hideFound?.cancel();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_ending) return;
    _ending = true;
    _ticker.stop();
    _store.onFound = _before;
    _store.addWalk(_steps);
    if (widget.rainy && _walkMetres >= hardDayMetres) _store.wentOutInRain();
    final fresh = await _store.refresh();
    if (!mounted) return;
    HapticFeedback.lightImpact();
    await showNightSheet<void>(context, (_) => _WalkDone(metres: _walkMetres, elapsed: _elapsed, fresh: fresh, rainy: widget.rainy));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    StoreScope.of(context); // follow the steps
    final noSensor = !_store.liveWorks && _steps == 0; // Health Connect may still bring the steps
    final clock = '${_elapsed.inMinutes}:${(_elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    final next = nextToday(_store.todayMetres, Clock.now(), _store.goal, _store.seenBefore);
    final target = _store.progress;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        body: Sky(
          progress: target,
          lat: _store.lat,
          lng: _store.lng,
          realTime: true,
          builder: (context, p) {
            final ink = inkOn(p), muted = mutedOn(p), low = mutedOnLand(target); // low: on the hills
            return SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, box) => SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: box.maxHeight),
                                child: IntrinsicHeight(
                                  child: Column(
                                    children: [
                                      Text(
                                        widget.rainy ? context.l.walkingInRain : context.l.walkingIntoLight,
                                        style: TextStyle(color: muted, fontSize: 12, letterSpacing: 2, fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 18),
                                      FittedBox(
                                        child: Text(
                                          context.distExact(_walkMetres), // every metre while you walk
                                          style: TextStyle(
                                            color: ink,
                                            fontSize: 64,
                                            fontWeight: FontWeight.w200,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                      ),
                                      Text(
                                        noSensor ? context.l.walkNoSensor(clock) : context.l.walkSteps('$_steps', clock),
                                        style: TextStyle(color: muted, fontSize: 16, fontFeatures: const [FontFeature.tabularFigures()]),
                                      ),
                                      if (widget.newWay != null) ...[
                                        const SizedBox(height: 18),
                                        Glass(
                                          progress: p,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                          child: Row(
                                            children: [
                                              Icon(Icons.alt_route_rounded, color: ink, size: 20),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(widget.newWay!, style: TextStyle(color: ink, height: 1.35)),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const Spacer(),
                                      AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 900),
                                        switchInCurve: Curves.easeOutCubic,
                                        transitionBuilder: (c, a) => FadeTransition(
                                          opacity: a,
                                          child: SlideTransition(
                                            position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(a),
                                            child: c,
                                          ),
                                        ),
                                        child: _justFound == null
                                            ? SizedBox(
                                                key: const ValueKey('next'),
                                                height: 24,
                                                child: Text(context.nextLight(next), style: TextStyle(color: low)),
                                              )
                                            : LightCard(key: ValueKey(_justFound!.id), light: _justFound!, progress: p, label: _store.foundBefore(_justFound!) ? context.l.lightFoundAgain : context.l.lightFound),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(context.l.pocket, style: TextStyle(color: low, fontSize: 13)),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _finish,
                            style: skyButtonStyle(p),
                            child: Text(context.l.finishWalk),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WalkDone extends StatelessWidget {
  const _WalkDone({required this.metres, required this.elapsed, required this.fresh, required this.rainy});

  final int metres;
  final Duration elapsed;
  final List<Light> fresh;
  final bool rainy;

  @override
  Widget build(BuildContext context) {
    const ink = cream;
    final mins = elapsed.inMinutes;
    final l = context.l;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          children: [
            const Icon(Icons.wb_sunny_outlined, color: gold, size: 40),
            const SizedBox(height: 10),
            Text(
              metres >= 50 ? l.wentOut : l.steppedOut,
              style: const TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              [context.dist(metres), mins < 1 ? l.underMinute : l.minutes('$mins'), if (rainy) l.inTheRain].join(' · '),
              style: TextStyle(color: ink.withValues(alpha: 0.7), fontSize: 16),
            ),
            const SizedBox(height: 18),
            if (fresh.isNotEmpty) ...[
              LightCard(light: fresh.last, progress: 0, label: fresh.length > 1 ? l.lightsFound : StoreScope.of(context).foundBefore(fresh.last) ? l.lightFoundAgain : l.lightFound, maxLines: 6),
              const SizedBox(height: 18),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(l.everyStepCounts, style: TextStyle(color: ink.withValues(alpha: 0.7))),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: skyButtonStyle(0),
                child: Text(l.done),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
