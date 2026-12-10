// Signs: verses about what is in the sky and on the land, shown when you touch the moon, the sun, the
// stars, the mountains, the sky or the earth. The texts live in assets/content/content.json. Pure Dart.

import 'quran_refs.dart';

enum SignTarget { moon, sun, mountains, stars, sky, earth }

class Sign {
  const Sign({
    required this.target,
    required this.surah,
    required this.ayah,
    required this.surahName,
    required this.arabic,
    required this.translations,
  });

  factory Sign.fromJson(Map<String, dynamic> j) => Sign(
    target: SignTarget.values.firstWhere((t) => t.name == j['target']),
    surah: j['surah'] as int,
    ayah: j['ayah'] as int,
    surahName: j['surahName'] as String,
    arabic: withoutVerseMarkers(j['arabic'] as String),
    translations: Map<String, String>.from(j['translations'] as Map),
  );

  final SignTarget target;
  final int surah;
  final int ayah;

  /// "Yā-Sīn".
  final String surahName;

  /// The verse in Uthmani script, without its ayah mark.
  final String arabic;

  /// The meaning by language code ("en", "de", "ru", "ar").
  final Map<String, String> translations;

  String translationIn(String language) => translations[language] ?? translations['en']!;
}

/// Every sign (set by loadContent).
late List<Sign> signs;

/// Today's sign for [target]: one per Islamic day, taking turns.
Sign signFor(SignTarget target, DateTime now, DateTime? maghrib) {
  final forTarget = [for (final s in signs) if (s.target == target) s];
  return forTarget[dailyRotationIndex(now, maghrib).abs() % forTarget.length];
}
