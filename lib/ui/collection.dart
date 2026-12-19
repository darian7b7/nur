// The light you found: every verse and hadith, found or still waiting on the path, and how far you
// walked this week and in all. Beside it, in its own tab, the 99 names of Allah.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../clock.dart';
import '../core/light.dart';
import '../core/names.dart';
import '../store.dart';
import 'light_card.dart';
import 'name_page.dart';
import 'theme.dart';
import 'words.dart';

void openCollection(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Collection()));

class Collection extends StatelessWidget {
  const Collection({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    const ink = cream;
    const muted = creamMuted;
    final all = allLights;
    final count = all.where((l) => store.found.containsKey(l.id)).length;
    final week = store.lastWeek();
    final weekKm = week.fold(0, (s, m) => s + m);
    final today = Clock.now();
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

    final light = Center(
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
            for (final l in why) _card(l),
          ],
        ),
      ),
    );

    // Two tabs in the bar, beside the back arrow: your light, and the names of Allah.
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: TabBar(
            indicatorColor: gold,
            labelColor: ink,
            unselectedLabelColor: muted,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            tabs: [
              Tab(text: l.yourLight),
              Tab(text: l.namesOfAllah),
            ],
          ),
        ),
        body: TabBarView(children: [light, const _Names()]),
      ),
    );
  }
}

/// The 99 names of Allah in their order, two to a row: the number, the Arabic, and (not for Arabic
/// readers) how it is written in Latin letters; the ones not met yet, only their number. At the top,
/// how many are met and how a name comes, and where the list comes from.
class _Names extends StatelessWidget {
  const _Names();

  @override
  Widget build(BuildContext context) {
    final latin = context.lang != 'ar';
    final met = StoreScope.of(context).namesMet;
    final scale = MediaQuery.textScalerOf(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Text(context.l.namesProgress(met), style: const TextStyle(color: cream, fontSize: 14, height: 1.4)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              sliver: SliverToBoxAdapter(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => showNamesAbout(context), // what the scholars say of the list, and the sources
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(context.l.namesOrder, style: const TextStyle(color: creamMuted, fontSize: 13)),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.info_outline_rounded, size: 15, color: creamMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 40 + scale.scale(latin ? 74 : 54), // grows with the phone's text size
                ),
                itemCount: names99.length,
                itemBuilder: (context, i) => i < met
                    ? _Name(
                        number: i + 1,
                        arabic: names99[i].arabic,
                        latin: latin ? names99[i].latinIn(context.lang) : null,
                        onTap: () => openName(context, i),
                      )
                    : _Ahead(number: i + 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the names: its number in a corner, the Arabic large, the Latin letters under it. Tapped,
/// its page.
class _Name extends StatelessWidget {
  const _Name({required this.number, required this.arabic, this.latin, required this.onTap});

  final int number;
  final String arabic;
  final String? latin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TapCard(
    onTap: onTap,
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
    child: Column(
      children: [
        Align(
          alignment: AlignmentDirectional.topStart,
          child: Text(
            '$number',
            style: const TextStyle(color: creamMuted, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                arabic,
                textDirection: TextDirection.rtl,
                style: const TextStyle(color: cream, fontFamily: 'Amiri', fontSize: 28, height: 1.5),
              ),
            ),
          ),
        ),
        if (latin != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              latin!,
              style: const TextStyle(color: creamMuted, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
      ],
    ),
  );
}

/// A name not met yet: only its number, in a quiet circle.
class _Ahead extends StatelessWidget {
  const _Ahead({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
    ),
    child: Center(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Text(
          '$number',
          style: const TextStyle(color: creamMuted, fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    ),
  );
}

/// The found ones of [lights], newest first.
List<Widget> _found(List<Light> lights, Store store) {
  final found = [
    for (final l in lights)
      if (store.found.containsKey(l.id)) l,
  ]..sort((a, b) => store.found[b.id]!.compareTo(store.found[a.id]!));
  return [for (final l in found) _card(l)];
}

/// A light in the collection, as its card.
Widget _card(Light l) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: LightCard(light: l, progress: 0),
);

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
    if (foundOn != null) return _card(light);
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
          Text(label, style: TextStyle(color: creamMuted, fontSize: 12, height: 1.25)),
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
