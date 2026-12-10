// Location, for the prayer times, the Qibla and the Dhuhr reminder: allow it, update it, or forget the
// place kept. Off unless allowed here.

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../store.dart';
import 'theme.dart';
import 'words.dart';

class LocationAccess extends StatefulWidget {
  const LocationAccess({super.key, required this.ink, required this.muted, required this.accent, this.explanation});

  final Color ink;
  final Color muted;
  final Color accent;

  /// Why location is asked for, here (the general reason without).
  final String? explanation;

  @override
  State<LocationAccess> createState() => _LocationAccessState();
}

class _LocationAccessState extends State<LocationAccess> {
  bool _busy = false;

  Future<void> _allow() async {
    setState(() => _busy = true);
    await StoreScope.of(context).allowLocation();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _update() async {
    setState(() => _busy = true);
    final ok = await StoreScope.of(context).updateLocation();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l.locationFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    final allowed = store.locationAllowed == true;
    final hasPlace = store.lat != null && store.lng != null;
    final w = widget;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(allowed ? Icons.check_circle_rounded : Icons.radio_button_off_rounded, color: allowed ? w.accent : w.muted),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.locationTitle, style: TextStyle(color: w.ink, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                allowed ? l.locationAllowed : (hasPlace ? l.locationOff : w.explanation ?? l.locationWhy),
                style: TextStyle(color: w.muted, height: 1.4),
              ),
              if (allowed && hasPlace)
                TextButton(
                  onPressed: _busy ? null : _update,
                  style: TextButton.styleFrom(foregroundColor: w.accent, padding: EdgeInsets.zero, minimumSize: const Size(0, 40)),
                  child: Text(_busy ? l.oneMoment : l.updateLocation),
                ),
              if (!allowed) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _busy ? null : _allow,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: w.accent,
                    side: BorderSide(color: w.accent.withValues(alpha: 0.5)),
                    minimumSize: const Size(0, 44),
                  ),
                  child: Text(_busy ? l.oneMoment : l.allowLocation),
                ),
              ],
              if (hasPlace && !allowed)
                TextButton(
                  onPressed: store.forgetLocation,
                  style: TextButton.styleFrom(foregroundColor: w.muted, padding: EdgeInsets.zero, minimumSize: const Size(0, 40)),
                  child: Text(l.forgetPlace),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown while location is only approximate: usual places need precise location.
class PrecisionBanner extends StatelessWidget {
  const PrecisionBanner({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: StoreScope.of(context).locationIsPreciseEnough(),
    builder: (context, snap) {
      if (snap.data != false) return const SizedBox.shrink();
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: gold.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: gold.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.location_disabled_rounded, size: 20, color: gold),
            const SizedBox(width: 10),
            Expanded(
              child: Text(context.l.needPrecise, style: const TextStyle(color: cream, fontSize: 13, height: 1.35)),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: gold, padding: const EdgeInsets.symmetric(horizontal: 10)),
              onPressed: openAppSettings,
              child: Text(context.l.openSettings),
            ),
          ],
        ),
      );
    },
  );
}
