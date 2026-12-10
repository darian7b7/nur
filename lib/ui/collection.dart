// The light you found: every verse and hadith, found or still waiting on the path, and how far you
// walked this week and in all.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/light.dart';
import '../store.dart';
import 'light_card.dart';
import 'theme.dart';
import 'words.dart';

void openCollection(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Collection()));

class Collection extends StatelessWidget {
  const Collection({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    const ink = cream;
    final muted = ink.withValues(alpha: 0.65);
    final all = allLights;
    final count = all.where((l) => store.found.containsKey(l.id)).length;
    final week = store.lastWeek();
    final weekKm = week.fold(0, (s, m) => s + m);
    final today = DateTime.now();
    final l = context.l;
    final dayLetter = DateFormat.EEEEE(context.lang); // M T W … in the reader's language
    Widget header(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(color: muted, fontSize: 12, letterSpacing: context.lang == 'ar' ? 0 : 1.6, fontWeight: FontWeight.w700),
      ),
    );
    // A kind of light: its title, the ones found (newest first), and how many still wait.
    List<Widget> section(String title, List<Light> lights, String Function(String count) waiting) {
      final left = lights.where((x) => !store.found.containsKey(x.id)).length;
      return [header(title), ..._found(lights, store), _Waiting(waiting('$left'), show: left > 0)];
    }

    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(backgroundColor: night, foregroundColor: ink, title: Text(l.yourLight), surfaceTintColor: Colors.transparent),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              FadeIn(
                child: Glass(
                  progress: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.foundOf('$count', '${all.length}'),
                        style: const TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(l.totals(context.dist(store.totalKm * 1000), context.dist(weekKm)), style: TextStyle(color: muted)),
                      const SizedBox(height: 16),
                      // The last 7 days: each a small sun, brighter the closer to the goal.
                      Row(
                        children: [
                          for (final (i, m) in week.indexed)
                            Expanded(
                              child: Column(
                                children: [
                                  _DaySun(fraction: min(1.0, m / max(1, store.goal))),
                                  const SizedBox(height: 6),
                                  Text(
                                    dayLetter.format(DateTime(today.year, today.month, today.day - (6 - i))),
                                    style: TextStyle(color: muted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (store.bestDay > 0) ...[
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Figure('${store.daysOutThisMonth}', l.daysWalkedThisMonth),
                            _Figure(context.dist(store.bestDay), l.bestDay),
                            _Figure(context.dist(store.bestWeek), l.bestWeek),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              ...section(l.alongEachDay, pool, l.waitingWalks),
              const SizedBox(height: 14),
              ...section(l.alongTheHours, times, l.waitingHours),
              const SizedBox(height: 14),
              header(l.alongLongPath),
              for (final (_, l) in longPath) _Entry(light: l, foundOn: store.found[l.id]),
              const SizedBox(height: 14),
              ...section(l.harderDays, [...hardDays, ...rains], l.waitingHarder),
              const SizedBox(height: 14),
              header(l.whyWeWalk),
              for (final l in why)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LightCard(light: l, progress: 0),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The found ones of [lights], newest first.
List<Widget> _found(List<Light> lights, Store store) {
  final found = [
    for (final l in lights)
      if (store.found.containsKey(l.id)) l,
  ]..sort((a, b) => store.found[b.id]!.compareTo(store.found[a.id]!));
  return [
    for (final l in found)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: LightCard(light: l, progress: 0),
      ),
  ];
}

/// How many are still waiting, without a long list of locks.
class _Waiting extends StatelessWidget {
  const _Waiting(this.text, {required this.show});

  final String text;
  final bool show;

  @override
  Widget build(BuildContext context) {
    const ink = cream;
    if (!show) return const SizedBox();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ink.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_outlined, size: 18, color: ink.withValues(alpha: 0.45)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: ink.withValues(alpha: 0.6), height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.light, required this.foundOn});

  final Light light;
  final String? foundOn;

  @override
  Widget build(BuildContext context) {
    const ink = cream;
    if (foundOn != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: LightCard(light: light, progress: 0),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: ink.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_outline_rounded, size: 18, color: ink.withValues(alpha: 0.4)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(context.l.walkKmInAll('${longPathKm(light) ?? ''}'), style: TextStyle(color: ink.withValues(alpha: 0.55))),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the month's figures: the number, and what it counts.
class _Figure extends StatelessWidget {
  const _Figure(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    const ink = cream;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: ink.withValues(alpha: 0.65), fontSize: 12, height: 1.25)),
        ],
      ),
    );
  }
}

class _DaySun extends StatelessWidget {
  const _DaySun({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: fraction),
    duration: const Duration(milliseconds: 1200),
    curve: Curves.easeOutCubic,
    builder: (context, f, _) => Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(Colors.white.withValues(alpha: 0.08), gold, f),
        boxShadow: f >= 1 ? [BoxShadow(color: gold.withValues(alpha: 0.5), blurRadius: 12)] : null,
      ),
    ),
  );
}
