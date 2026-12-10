// Your usual places (up to three), for "Only count outdoor walks": pin the place you are at, resize or
// unpin one. Pinning needs precise location.

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../place_gate.dart';
import '../places.dart';
import '../store.dart';
import 'number_field.dart';
import 'theme.dart';
import 'words.dart';

const _minRadius = 100;
const _maxRadius = 500;

enum ActivateOutcome { turnedOff, ready, permissionRefused, precisionReduced }

/// Turns the outdoor filter on or off. On: with no place yet, offers to pin this one; then makes sure
/// location may be used, precisely.
Future<ActivateOutcome> activateOutdoorFilter(BuildContext context, bool on) async {
  final store = StoreScope.of(context);
  store.setCountOnlyOutdoor(on);
  if (!on) return ActivateOutcome.turnedOff;
  if (store.places.all.isEmpty) {
    await showPinPlaceSheet(context);
  } else {
    await store.ensureLocationPermission();
  }
  if (!context.mounted || store.locationAllowed != true) return ActivateOutcome.permissionRefused;
  if (!await store.locationIsPreciseEnough()) {
    if (context.mounted) await openAppSettings();
    return ActivateOutcome.precisionReduced;
  }
  return ActivateOutcome.ready;
}

/// Reads where you are and asks for a name and a radius to keep it as a usual place.
Future<void> showPinPlaceSheet(BuildContext context) async {
  final store = StoreScope.of(context);
  final l = context.l;
  final messenger = ScaffoldMessenger.of(context);
  void say(String text, {SnackBarAction? action, int seconds = 4}) => messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      action: action,
      duration: Duration(seconds: seconds),
    ),
  );

  if (store.places.all.length >= Places.max) return say(l.maxPlaces);
  if (!await store.ensureLocationPermission()) return say(l.placesNeedLocation);
  if (!await store.locationIsPreciseEnough()) {
    return say(
      l.needPrecise,
      action: SnackBarAction(label: l.openSettings, onPressed: openAppSettings),
      seconds: 8,
    );
  }
  if (!context.mounted) return;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );
  final fix = await store.readLocationForPin();
  if (!context.mounted) return;
  Navigator.of(context).pop();
  if (fix == null) return say(l.locationFailed);
  await showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _PinSheet(fix));
}

/// The places pinned, each with its radius, and "Add this place".
class PlacesSection extends StatelessWidget {
  const PlacesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    final places = store.places.all;
    return SheetCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.placesNote, style: TextStyle(color: cream.withValues(alpha: 0.65), height: 1.35)),
            const SizedBox(height: 8),
            for (final p in places) Padding(padding: const EdgeInsets.only(top: 6), child: _PlaceRow(p)),
            if (places.length < Places.max) ...[
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: gold),
                  onPressed: () => showPinPlaceSheet(context),
                  icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                  label: Text(l.addThisPlace),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow(this.place);

  final Place place;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                place.name,
                style: const TextStyle(color: cream, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: context.l.delete,
              color: cream,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => store.removePlace(place.id),
            ),
          ],
        ),
        _RadiusPicker(
          radius: place.radiusM,
          onChanged: (r) => store.updatePlace(place.id, radiusM: r),
        ),
      ],
    );
  }
}

/// A radius from 100 to 500 m: a slider, and a box to type it in.
class _RadiusPicker extends StatelessWidget {
  const _RadiusPicker({required this.radius, required this.onChanged});

  final int radius;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final unit = context.l.unitM;
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: radius.clamp(_minRadius, _maxRadius).toDouble(),
            min: _minRadius.toDouble(),
            max: _maxRadius.toDouble(),
            divisions: 40,
            activeColor: gold,
            label: '$radius $unit',
            onChanged: (v) {
              FocusScope.of(context).unfocus();
              onChanged(v.round());
            },
          ),
        ),
        SizedBox(
          width: 84,
          child: NumberField(
            value: radius,
            unit: unit,
            min: _minRadius,
            max: _maxRadius,
            onChanged: onChanged,
            ink: cream,
            muted: cream.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

class _PinSheet extends StatefulWidget {
  const _PinSheet(this.fix);

  final LocationFix fix;

  @override
  State<_PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<_PinSheet> {
  late final _name = TextEditingController(text: 'Home');
  var _radius = 250;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l;
    final name = _name.text.trim();
    final place = Place(
      id: Places.newId(),
      lat: widget.fix.lat,
      lng: widget.fix.lng,
      radiusM: _radius,
      name: name.isEmpty ? l.yourUsualPlaces : name,
    );
    final ok = await StoreScope.of(context).addPlace(place);
    if (!mounted) return;
    if (ok) return Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.maxPlaces)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final muted = cream.withValues(alpha: 0.65);
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.saveUsualPlace,
            style: const TextStyle(color: cream, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(color: cream),
            cursorColor: gold,
            decoration: InputDecoration(
              labelText: l.placeName,
              labelStyle: TextStyle(color: muted),
              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: muted)),
              focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: gold, width: 1.6)),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.placeRadius,
            style: TextStyle(color: muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          _RadiusPicker(radius: _radius, onChanged: (r) => setState(() => _radius = r)),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cream,
                    side: BorderSide(color: muted),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: night),
                  onPressed: _save,
                  child: Text(l.save),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
