// The light you find by walking: verses and authentic hadith about walking, the earth, light, hardship
// and hope. The texts live in assets/content/content.json (the original Arabic, English, German and
// Russian, each with its source); this file is what Nūr does with them. Pure Dart.

import 'dart:convert';
import 'dart:math';

import 'quran_refs.dart';
import 'signs.dart';
import 'sun_times.dart';

class Light {
  const Light({
    required this.id,
    required this.en,
    required this.arabic,
    this.de,
    this.ru,
    required this.source,
    required this.sourceArabic,
    this.sourceDe,
    this.sourceRu,
    this.enHid,
    this.deHid,
    this.ruHid,
    this.surah,
    this.ayah,
  });

  factory Light.fromJson(Map<String, dynamic> j) => Light(
    id: j['id'] as String,
    en: j['en'] as String,
    arabic: j['ar'] as String,
    de: j['de'] as String?,
    ru: j['ru'] as String?,
    source: j['source'] as String,
    sourceArabic: j['sourceAr'] as String,
    sourceDe: j['sourceDe'] as String?,
    sourceRu: j['sourceRu'] as String?,
    enHid: j['enHid'] as String?,
    deHid: j['deHid'] as String?,
    ruHid: j['ruHid'] as String?,
    surah: j['surah'] as int?,
    ayah: j['ayah'] as int?,
  );

  final String id;

  /// The English: Saheeh International for the Quran, the sunnah.com English for hadith.
  final String en;

  /// The original Arabic (the Quran in Uthmani script).
  final String arabic;

  /// German: Bubenheim for the Quran, HadeethEnc for hadith (none where HadeethEnc has none: English).
  final String? de;

  /// Russian: Rwwad for the Quran; for hadith Abdullah Nirsha, or HadeethEnc where [ruHid] says so.
  final String? ru;

  /// "Al-Mulk 67:15", "Sahih Muslim 898", and the same in Arabic, German and Russian.
  final String source;
  final String sourceArabic;
  final String? sourceDe;
  final String? sourceRu;

  /// The hadith's number on HadeethEnc, for its German page; and for its English and Russian, where
  /// those are HadeethEnc's too.
  final String? enHid;
  final String? deHid;
  final String? ruHid;

  /// The surah and ayah (null for hadith).
  final int? surah;
  final int? ayah;

  bool get isQuran => surah != null;

  /// The text to read in [language]; English where there is no translation yet.
  String textIn(String language) => switch (language) {
    'ar' => withoutVerseMarkers(arabic),
    'de' => de ?? en,
    'ru' => ru ?? en,
    _ => en,
  };

  String sourceIn(String language) => switch (language) {
    'ar' => sourceArabic,
    'de' => sourceDe ?? source,
    'ru' => sourceRu ?? source,
    _ => source,
  };

  /// Where to read it at its source: the exact ayah on quran.com, the exact hadith on sunnah.com.
  Uri get sourceUrl {
    final q = RegExp(r'(\d+):(\d+)(?:–(\d+))?$').firstMatch(source);
    if (surah != null && q != null) return Uri.parse('https://quran.com/${q[1]}/${q[2]}${q[3] == null ? '' : '-${q[3]}'}');
    final h = RegExp(r'^(Sahih Muslim|Sahih al-Bukhari|Sunan Abi Dawud) (\d+)').firstMatch(source)!;
    final book = {'Sahih Muslim': 'muslim', 'Sahih al-Bukhari': 'bukhari', 'Sunan Abi Dawud': 'abudawud'}[h[1]];
    return Uri.parse('https://sunnah.com/$book:${h[2]}');
  }

  /// Where the translation in [language] comes from (QuranEnc, HadeethEnc), or null if none is shown.
  Uri? translationSourceUrl(String language) {
    if (surah != null && ayah != null) {
      final translation = switch (language) {
        'de' when de != null => 'german_bubenheim',
        'ru' when ru != null => 'russian_rwwad',
        _ => null,
      };
      if (translation == null) return null;
      return Uri.parse('https://quranenc.com/en/browse/$translation/$surah/$ayah');
    }
    final hid = switch (language) {
      'en' => enHid,
      'de' => deHid,
      'ru' => ruHid,
      _ => null,
    };
    return hid == null ? null : Uri.parse('https://hadeethenc.com/$language/browse/hadith/$hid');
  }
}

/// Where the day's lights are found, in metres for a goal of 2 km (see [_mark]).
const dayMarks = [300, 1000, 2000, 3000, 4000];

/// The themes of the day's path. Each round of a theme uses its own order.
const _themes = ['setOut', 'gratitude', 'way', 'fullLight', 'striving', 'near'];

/// Reads the content file (call once, before anything else here is used).
void loadContent(String json) {
  final j = jsonDecode(json) as Map<String, dynamic>;
  List<Light> list(String key) => [for (final x in j[key] as List) Light.fromJson(x as Map<String, dynamic>)];
  dawn = Light.fromJson(j['dawn'] as Map<String, dynamic>);
  dawnPool = list('dawnPool');
  pool = list('pool');
  times = list('times');
  _hourOf = {for (final x in j['times'] as List) (x as Map<String, dynamic>)['id'] as String: x['time'] as String};
  longPath = [for (final x in j['long'] as List) ((x as Map<String, dynamic>)['km'] as int, Light.fromJson(x))];
  hardDays = list('hardDays');
  rains = list('rains');
  why = list('why');
  signs = [for (final x in j['signs'] as List) Sign.fromJson(x as Map<String, dynamic>)];
  final themeOf = {for (final x in j['pool'] as List) (x as Map<String, dynamic>)['id'] as String: x['theme'] as String?};
  // Each theme in two fixed halves. A round is the first half shuffled, then the second: nothing
  // repeats within a round, and where one round meets the next, the end and the start share nothing.
  _halves = {
    for (final theme in _themes)
      theme: () {
        final of = [for (final l in pool) if (themeOf[l.id] == theme) l];
        return [
          [for (var i = 0; i < of.length; i += 2) of[i]],
          [for (var i = 1; i < of.length; i += 2) of[i]],
        ];
      }(),
  };
  _rounds.clear();
}

/// Shown at dawn, before the first step: what the app is about; and the other verses for dawn.
late Light dawn;
late List<Light> dawnPool;

/// Everything that can be found along a day's path, by theme (see [markThemesOn]).
late List<Light> pool;

/// The light of the hour: verses for Fajr, the forenoon, Asr, Maghrib and the night.
late List<Light> times;
late Map<String, String> _hourOf;

/// Found over all your walks together: (kilometres in total, the light). Found once; always the same.
late List<(int km, Light)> longPath;

/// For a hard day: small is enough. One a day, taking turns.
late List<Light> hardDays;

/// For rain: a mercy, not a reason to stay in. One a day, taking turns.
late List<Light> rains;

/// Why walking matters: shown at the start and in the collection.
late List<Light> why;

/// Everything there is to find.
List<Light> get allLights => [...pool, ...times, for (final (_, l) in longPath) l, ...hardDays, ...rains];

/// The first light, shown when you start.
Light get welcomeLight => pool.firstWhere((l) => l.id == 'q25_62');

/// The day number, counted from 1 January 2026 (by the calendar, not the clock).
int dayNumber(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2026)).inDays;

late Map<String, List<List<Light>>> _halves;

List<Light> _round(String theme, int r) => [
  for (final (h, half) in _halves[theme]!.indexed)
    ...([...half]..shuffle(Random(r * 2 + h + 7 + 1000 * _themes.indexOf(theme)))),
];

final _rounds = <(String, int), List<Light>>{};

/// The themes of [day]'s five lights: always setting out first, then the others taking turns.
List<String> markThemesOn(int day) {
  const pair = ['gratitude', 'way'], three = ['fullLight', 'near', 'striving'], pairBack = ['way', 'gratitude'];
  return ['setOut', pair[day % 2], three[day % 3], pairBack[day % 2], three[(day + 1) % 3]];
}

/// How often [theme] came up on the days before [day].
int _themeCountBefore(String theme, int day) {
  var n = 0;
  for (var d = 0; d < 6; d++) {
    final c = markThemesOn(d).where((t) => t == theme).length;
    n += c * (day ~/ 6) + (d < day % 6 ? c : 0);
  }
  return n;
}

/// A day mark for a daily goal of [goal] metres, to the nearest 10 m.
int _mark(int metres, int goal) => (metres * goal / 2000 / 10).round() * 10;

/// The lights on [day]'s path for a daily [goal]: one at each of [dayMarks]. Each theme's lights come
/// in turn; one not [seen] before is preferred, and none comes twice in a day.
List<(int metres, Light)> pathFor(DateTime day, int goal, Set<String> seen) {
  final d = max(0, dayNumber(day));
  final themes = markThemesOn(d);
  final used = <String>{};
  return [
    for (final (i, m) in dayMarks.indexed)
      () {
        final theme = themes[i];
        final n = _halves[theme]!.expand((h) => h).length;
        final k = _themeCountBefore(theme, d) + themes.take(i).where((t) => t == theme).length;
        final round = _rounds.putIfAbsent((theme, k ~/ n), () => _round(theme, k ~/ n));
        final order = [for (var j = 0; j < n; j++) round[(k + j) % n]];
        final l =
            order.where((l) => !seen.contains(l.id) && !used.contains(l.id)).firstOrNull ??
            order.firstWhere((l) => !used.contains(l.id), orElse: () => order.first);
        used.add(l.id);
        return (_mark(m, goal), l);
      }(),
  ];
}

/// [day]'s one of [all], taking turns day by day.
T _onDay<T>(List<T> all, DateTime day) => all[max(0, dayNumber(day)) % all.length];

/// The light for a hard day on [day], for rain, and for dawn.
Light hardDayFor(DateTime day) => _onDay(hardDays, day);
Light rainFor(DateTime day) => _onDay(rains, day);
Light dawnFor(DateTime day) => _onDay([dawn, ...dawnPool], day);

/// Shown before the first step: the light for dawn in the morning (Fajr until Dhuhr, or 5 to 12
/// without prayer times), otherwise why walking matters.
Light beforeFirstStep(DateTime now, PrayerTimes? t) {
  final morning = t != null ? !now.isBefore(t.fajr) && now.isBefore(t.dhuhr) : now.hour >= 5 && now.hour < 12;
  return morning ? dawnFor(now) : why.first;
}

/// The light for the part of the day [hour] (see hourOf) on [day], one not [seen] before, or null.
Light? hourLightFor(String hour, DateTime day, Set<String> seen) {
  final of = [for (final l in times) if (_hourOf[l.id] == hour) l];
  if (of.isEmpty) return null;
  final start = max(0, dayNumber(day)) % of.length;
  return [for (var i = 0; i < of.length; i++) of[(start + i) % of.length]].where((l) => !seen.contains(l.id)).firstOrNull;
}

/// The day's lights found by [metres] walked on [day].
List<Light> foundToday(int metres, DateTime day, int goal, Set<String> seen) => [
  for (final (m, l) in pathFor(day, goal, seen))
    if (metres >= m) l,
];

/// The next light on [day]'s path and how far it is, or null when all are found.
(num metres, Light)? nextToday(num metres, DateTime day, int goal, Set<String> seen) {
  for (final (m, l) in pathFor(day, goal, seen)) {
    if (metres < m) return (m - metres, l);
  }
  return null;
}

/// Where on [day]'s path [l] was found, in metres (null if it isn't on it).
int? foundAt(Light l, DateTime day, int goal, Set<String> seen) =>
    pathFor(day, goal, seen).where((e) => e.$2.id == l.id).firstOrNull?.$1;

/// The long-path lights found by [km] in total.
List<Light> foundLong(double km) => [
  for (final (k, l) in longPath)
    if (km >= k) l,
];

/// The kilometres in total that find [l] on the long path (null if it isn't on it).
int? longPathKm(Light l) => longPath.where((e) => e.$2.id == l.id).firstOrNull?.$1;

/// Every metre, for a walk in progress: "37 m", "648 m", "1.24 km", "12.3 km". [m] and [km] are the
/// units in the reader's language.
String preciseDistance(num metres, {String m = 'm', String km = 'km'}) {
  if (metres < 1000) return '${metres.round()} $m';
  final k = metres / 1000;
  return k >= 10 ? '${k.toStringAsFixed(1)} $km' : '${k.toStringAsFixed(2)} $km';
}

/// "650 m", "1.4 km", "12.4 km", "120 km".
String distanceText(num metres, {String m = 'm', String km = 'km'}) {
  if (metres < 1000) return '${(metres / 10).round() * 10} $m';
  final k = metres / 1000;
  final shown = k >= 100 ? '${k.round()}' : '${(k * 10).round() / 10}'.replaceAll(RegExp(r'\.0$'), '');
  return '$shown $km';
}

/// Steps to metres with a stride length.
int metresFor(int steps, int strideCm) => (steps * strideCm / 100).round();

/// A stride from body height: about 41.5% of it.
int strideFor(int heightCm) => (heightCm * _stridePerHeight).round();

/// The height a stride was worked out from (the other way round from [strideFor]).
int heightFor(int strideCm) => (strideCm / _stridePerHeight).round();

/// A step is about 0.415 of your height.
const _stridePerHeight = 0.415;

/// New way: one simple rule for today's walk, so old paths and old memories don't decide it. The rules
/// are in the language files (newWay0 … newWay11).
const newWayCount = 12;

/// The smallest goal, for a hard day: just step outside.
const hardDayMetres = 200;

/// No weather is a reason to stay in. What to wear for each is in the language files.
enum Weather { rain, cold, heat, dark, grey }
