// Diagnostics, for testing (hold today's distance): the steps, the outdoor filter and its last
// place check, the credit log that tells why each step counted or not, and a way to find every light.
// For whoever tests Nūr: plain English, not translated.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../clock.dart';
import '../core/light.dart';
import '../core/qibla.dart';
import '../credit_log.dart';
import '../place_gate.dart';
import '../premium.dart';
import '../store.dart';
import 'theme.dart';

/// Reads the steps and the place again, then shows what Nūr knows; it follows the store while open.
Future<void> showDiagnostics(BuildContext context) async {
  final store = StoreScope.of(context);
  await store.refresh(); // and a place check
  if (!context.mounted) return;
  await showNightSheet<void>(context, (_) => ListenableBuilder(listenable: store, builder: (context, _) => _Diagnostics(store)));
}

class _Diagnostics extends StatelessWidget {
  const _Diagnostics(this.store);

  final Store store;

  @override
  Widget build(BuildContext context) {
    const muted = creamMuted;
    final s = store;
    final now = Clock.now();
    final today = Store.dayKey(now);
    final outdoor = s.outdoorStepsPerDay[today] ?? 0;
    final fix = s.lastPlaceCheckFix;
    final checked = s.lastPlaceCheckAt;
    final found = allLights.where((l) => s.found.containsKey(l.id)).length;

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: muted, fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(color: cream, fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
    Widget sectionLabel(String text) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Text(
        text,
        style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4),
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Diagnostics',
            style: TextStyle(color: cream, fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          row('Steps today', '${s.stepsToday}'),
          row('Metres today', '${metresFor(s.stepsToday, s.strideCm)} m'),
          row('Stride', '${s.strideCm} cm'),
          row('Health Connect', s.connected ? 'connected' : 'not connected'),
          sectionLabel('Outdoor filter'),
          row('Opt-in', s.countOnlyOutdoor ? 'on' : 'off'),
          row('Places pinned', '${s.places.all.length}'),
          row('Outdoor steps today', '$outdoor'),
          row('Outdoor metres today', '${metresFor(outdoor, s.strideCm)} m'),
          row('Place state', switch (s.placeState) {
            AtPlace.home => 'HOME',
            AtPlace.out => 'OUT',
            AtPlace.unknown => 'UNKNOWN',
          }),
          row('Count anyway', s.countAnyway ? 'on' : 'off'),
          row('Last check', checked == null ? 'never this session' : '${now.difference(checked).inSeconds}s ago'),
          if (s.checkingPlace)
            row('Now', 'looking for a fix…')
          else if (s.noFixSince case final since?)
            row('No fix since', '${now.difference(since).inSeconds}s (no GPS indoors: Wi-Fi helps)'),
          row('Pending batches', '${s.pendingBatches.length} (${s.pendingStepsToday} steps today)'),
          row('Usual steps at home', '${s.habits.rate.toStringAsFixed(1)}/min · ${(s.habits.minutes / 60).round()} h'),
          row('Away fixes (48 h)', '${s.awayAt.length}'),
          FutureBuilder(
            future: s.walkDetectionState(),
            builder: (context, snap) => row('Walk detection', switch (snap.data) {
              null => snap.connectionState == ConnectionState.done ? 'off' : '…',
              (:final since, :final walks) => since == null ? 'off · $walks walks (48 h)' : 'on · $walks walks (48 h)',
            }),
          ),
          FutureBuilder<bool>(
            future: s.locationIsPreciseEnough(),
            builder: (context, snap) => row('Location precision', switch (snap.data) {
              null => '…',
              true => 'precise',
              false => 'REDUCED',
            }),
          ),
          if (fix != null) ...[
            row('Last fix accuracy', '±${fix.accuracy.round()} m'),
            row('Last fix coords', '${fix.lat.toStringAsFixed(5)}, ${fix.lng.toStringAsFixed(5)}'),
            row('Last fix age', '${now.difference(fix.at).inSeconds}s'),
            for (final p in s.places.all)
              row('→ "${p.name}" (r=${p.radiusM} m)', '${haversineM(fix.lat, fix.lng, p.lat, p.lng).round()} m away'),
          ],
          sectionLabel('Credit log (temporary)'),
          FutureBuilder<List<String>>(
            future: CreditLog.read(),
            builder: (context, snap) {
              final lines = snap.data ?? const <String>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Clipboard.setData(ClipboardData(text: lines.join('\n'))),
                        child: const Text('Copy'),
                      ),
                      TextButton(
                        onPressed: () async {
                          await CreditLog.clear();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  if (lines.isEmpty)
                    const Text('Nothing logged yet.', style: TextStyle(color: cream, fontSize: 12))
                  else
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: SelectableText(
                          line,
                          style: const TextStyle(color: cream, fontFamily: 'monospace', fontSize: 11.5, height: 1.35),
                        ),
                      ),
                ],
              );
            },
          ),
          sectionLabel('Lights (dev)'),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$found of ${allLights.length} found',
                  style: const TextStyle(color: cream, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(onPressed: found == allLights.length ? null : s.debugFindAll, child: const Text('Unlock all lights')),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${s.namesMet} of 99 names met',
                  style: const TextStyle(color: cream, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: () => s.debugMeetNames(s.namesMet == 99 ? 0 : 99),
                child: Text(s.namesMet == 99 ? 'Forget the names' : 'Meet all names'),
              ),
            ],
          ),
          sectionLabel('Premium (dev)'),
          // Bought or not, one by one (Everything also gives the others). Off again: Today shows Nūr's own
          // sky and the widgets the Night theme; the choices are kept.
          for (final p in Product.values)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: s.owned.containsKey(p.id),
              onChanged: (on) => s.setOwned(p, on),
              activeThumbColor: gold,
              title: Text(
                '${p.name} (${p.priceLabel})',
                style: const TextStyle(color: cream, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: p == Product.all
                  ? Text('All of them, and the supporter mark on Today.', style: TextStyle(color: muted, fontSize: 12, height: 1.35))
                  : null,
            ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: gold),
                onPressed: s.refresh,
                icon: const Icon(Icons.refresh_rounded, size: 18, color: gold),
                label: const Text('Refresh'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: gold),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
