// The verses of each of the 99 names: every verse where Allah is called by the name, with the words
// that are the name; and for some names the Quran does not have in this form, an authentic hadith.
// Built by tool/build_names.py into assets/content/names.json. Pure Dart.

import 'light.dart';

/// One verse of a name: where it is, its Arabic words, its English (Saheeh International), German
/// (Bubenheim & Elyas) and Russian (Rwwad), which words are the name, and where it is in each
/// translation ({'en': [start, end, …]}).
typedef NameVerse = ({
  String key,
  List<String> words,
  String english,
  String german,
  String russian,
  List<int> name,
  Map<String, List<int>> marks,
});

/// A hadith of a name: which ("bukhari 6099"), its Arabic words, its English (sunnah.com, or
/// HadeethEnc where sunnah.com gives it only in Latin letters), German and Russian (HadeethEnc; null
/// where it has none), and which word to mark, in it and in each translation.
typedef NameHadith = ({
  String id,
  List<String> words,
  String english,
  String? german,
  String? russian,
  List<int> name,
  Map<String, List<int>> marks,
});

class NameVerses {
  NameVerses._(this._surahs, this._names, this._byMeaning, this._books, this._hadiths, this._hadith, this._hadithByMeaning);

  /// From the contents of assets/content/names.json.
  factory NameVerses.fromJson(Map<String, dynamic> j) {
    final verses = (j['verses'] as Map).cast<String, Map>();
    final hadiths = (j['hadiths'] as Map).cast<String, Map>();
    return NameVerses._(
      {for (final e in (j['surahs'] as Map).entries) int.parse(e.key as String): (e.value as List).cast<String>()},
      [
        for (final refs in j['names'] as List)
          [
            for (final r in (refs as List).cast<List>())
              (
                key: r[0] as String,
                words: (verses[r[0]]!['ar'] as String).split(' '),
                english: verses[r[0]]!['en'] as String,
                german: verses[r[0]]!['de'] as String,
                russian: verses[r[0]]!['ru'] as String,
                name: (r[1] as List).cast<int>(),
                marks: _marks(r[2]),
              ),
          ],
      ],
      {...(j['byMeaning'] as List).cast<int>()},
      {for (final e in (j['books'] as Map).entries) e.key as String: (e.value as List).cast<String>()},
      hadiths,
      {
        for (final e in (j['hadith'] as Map).entries)
          int.parse(e.key as String): [
            for (final r in (e.value as List).cast<List>())
              (
                id: r[0] as String,
                words: (hadiths[r[0]]!['ar'] as String).split(' '),
                english: hadiths[r[0]]!['en'] as String,
                german: hadiths[r[0]]!['de'] as String?,
                russian: hadiths[r[0]]!['ru'] as String?,
                name: (r[1] as List).cast<int>(),
                marks: _marks(r[2]),
              ),
          ],
      },
      {...(j['hadithByMeaning'] as List).cast<int>()},
    );
  }

  final Map<int, List<String>> _surahs; // surah -> [English name, Arabic name]
  final List<List<NameVerse>> _names;
  final Set<int> _byMeaning;
  final Map<String, List<String>> _books; // book -> [English name, Arabic name]
  final Map<String, Map> _hadiths; // "bukhari 6099" -> {ar, en, de?, ru?, enHid?, deHid?, ruHid?, grade?: [English, Arabic]}
  final Map<int, List<NameHadith>> _hadith;
  final Set<int> _hadithByMeaning;

  /// The verses of the name at [index] in names99, in the order of the mushaf.
  List<NameVerse> of(int index) => _names[index];

  /// Whether the verses of the name at [index] have its meaning in another word of its root, the
  /// Quran not having the name in this form ("And it is Allah who withholds and extends": al-Qabid).
  bool byMeaning(int index) => _byMeaning.contains(index);

  /// The authentic hadith of the name at [index], if any.
  List<NameHadith> hadith(int index) => _hadith[index] ?? const [];

  /// Whether the hadith of the name at [index] says it in another word of its root ("None is more
  /// patient than Allah": as-Sabur), not the name itself.
  bool hadithByMeaning(int index) => _hadithByMeaning.contains(index);

  /// Where the hadith [id] is, and its grade if not in al-Bukhari or Muslim: "Sahih al-Bukhari 6099",
  /// "Sunan Abi Dawud 3451 · Sahih (al-Albani)", "سنن أبي داود ٣٤٥١ · صححه الألباني".
  String hadithReference(String id, String language) {
    final [book, number] = id.split(' ');
    final ar = language == 'ar';
    final grade = (_hadiths[id]!['grade'] as List?)?.cast<String>();
    return ['${_books[book]![ar ? 1 : 0]} ${ar ? _arabicDigits(number) : number}', if (grade != null) grade[ar ? 1 : 0]].join(' · ');
  }

  /// [verse] as a light: to read in full, and at its source, in the sheet the lights open in.
  Light light(NameVerse verse) {
    final [surah, ayah] = verse.key.split(':');
    return Light(
      id: 'name ${verse.key}',
      en: verse.english,
      de: verse.german,
      ru: verse.russian,
      arabic: verse.words.join(' '),
      source: reference(verse.key, 'en'),
      sourceArabic: reference(verse.key, 'ar'),
      surah: int.parse(surah),
      ayah: int.parse(ayah),
    );
  }

  /// [hadith] as a light, the same; its translations' numbers on HadeethEnc, to read them there.
  Light hadithLight(NameHadith hadith) => Light(
    id: 'name ${hadith.id}',
    en: hadith.english,
    de: hadith.german,
    ru: hadith.russian,
    arabic: hadith.words.join(' '),
    source: hadithReference(hadith.id, 'en'),
    sourceArabic: hadithReference(hadith.id, 'ar'),
    enHid: _hadiths[hadith.id]!['enHid'] as String?,
    deHid: _hadiths[hadith.id]!['deHid'] as String?,
    ruHid: _hadiths[hadith.id]!['ruHid'] as String?,
  );

  /// Where [key] ("2:255") is, as the verses in Nūr say it: "Al-Baqarah 2:255", "البقرة ٢٥٥".
  String reference(String key, String language) {
    final [surah, ayah] = key.split(':');
    final names = _surahs[int.parse(surah)]!;
    if (language != 'ar') return '${names[0]} $key';
    return '${names[1]} ${_arabicDigits(ayah)}';
  }

  static Map<String, List<int>> _marks(Object? j) => {for (final e in (j as Map).entries) e.key as String: (e.value as List).cast<int>()};

  static String _arabicDigits(String n) => n.split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();
}
