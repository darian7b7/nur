// Your usual places (home, work): up to three, each a point and a radius. Steps there still count
// toward your total, but not toward today's light when you choose to count only outdoor walks.
// Kept on this phone only. A fake in tests.

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Place {
  const Place({required this.id, required this.lat, required this.lng, required this.radiusM, required this.name});

  final String id;
  final double lat;
  final double lng;

  /// 100 to 500 m.
  final int radiusM;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'lat': lat, 'lng': lng, 'radiusM': radiusM, 'name': name};

  /// A place, or null if anything is missing or out of range.
  static Place? fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String?;
    final lat = (j['lat'] as num?)?.toDouble();
    final lng = (j['lng'] as num?)?.toDouble();
    final radiusM = (j['radiusM'] as num?)?.toInt();
    final name = j['name'] as String?;
    if (id == null || lat == null || lng == null || radiusM == null || name == null) return null;
    if (lat.isNaN || lng.isNaN || lat.abs() > 90 || lng.abs() > 180 || radiusM < 100 || radiusM > 500) return null;
    return Place(id: id, lat: lat, lng: lng, radiusM: radiusM, name: name);
  }

  Place copyWith({String? name, int? radiusM}) =>
      Place(id: id, lat: lat, lng: lng, radiusM: radiusM ?? this.radiusM, name: name ?? this.name);
}

class Places {
  Places(this._prefs, List<Place> items) : _items = items;

  static const _key = 'places.v1';
  static const max = 3;
  final SharedPreferences? _prefs;
  final List<Place> _items;

  List<Place> get all => List.unmodifiable(_items);

  static Future<Places> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return Places(prefs, [..._decode(prefs.getString(_key))]);
    } catch (e) {
      debugPrint('Could not read pinned places: $e');
      return Places(null, []);
    }
  }

  static List<Place> _decode(String? raw) {
    if (raw == null) return const [];
    try {
      final j = jsonDecode(raw);
      final items = j is Map ? j['items'] as List? ?? const [] : const [];
      return [for (final x in items) if (x is Map<String, dynamic>) Place.fromJson(x)].whereType<Place>().toList();
    } catch (e) {
      debugPrint('Pinned places were damaged, starting over: $e');
      return const [];
    }
  }

  /// `p-<time>-<random>`.
  static String newId() =>
      'p-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${Random().nextInt(4294967296).toRadixString(36)}';

  /// Pins [p] first; false when there are already three.
  Future<bool> add(Place p) async {
    if (_items.length >= max) return false;
    _items.insert(0, p);
    await _write();
    return true;
  }

  Future<void> update(String id, {String? name, int? radiusM}) async {
    final i = _items.indexWhere((p) => p.id == id);
    if (i == -1) return;
    _items[i] = _items[i].copyWith(name: name, radiusM: radiusM);
    await _write();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((p) => p.id == id);
    await _write();
  }

  Future<void> _write() async {
    try {
      await _prefs?.setString(_key, jsonEncode({'v': 2, 'items': [for (final p in _items) p.toJson()]}));
    } catch (e) {
      debugPrint('Could not save pinned places: $e');
    }
  }
}
