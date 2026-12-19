// A page for each of the names of Allah met, opened from the collection or Today: the name and what it
// means, and one quiet button to its verses, read one at a time, the name marked in gold (for some
// names the Quran does not have in this form, an authentic hadith too). Swipe for the next name met
// or the one before.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/light.dart';
import '../core/name_verses.dart';
import '../core/names.dart';
import '../store.dart';
import 'light_card.dart';
import 'support_ui.dart';
import 'theme.dart';
import 'words.dart';

void openName(BuildContext context, int index) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => NamePages(initial: index)));

/// Under the names, what the scholars say of them: the hadith of the 99 names is authentic, the list
/// itself at-Tirmidhi's (a narrator's, many hadith scholars held), and His names are more than these.
/// Then the sources: the hadith and the verse a link each, the two commentaries by name.
void showNamesAbout(BuildContext context) => showNightSheet<void>(context, (sheet) {
  final (l, lang) = (sheet.l, sheet.lang);
  final ar = lang == 'ar';
  final verse = switch (lang) {
    'de' => 'https://quranenc.com/en/browse/german_bubenheim/42/11', // the translation quoted
    'ru' => 'https://quranenc.com/en/browse/russian_rwwad/42/11',
    _ => 'https://quran.com/42/11',
  };
  final sources = [
    (ar ? 'صحيح البخاري ٢٧٣٦' : 'Sahih al-Bukhari 2736', Uri.parse('https://sunnah.com/bukhari:2736')),
    (ar ? 'صحيح مسلم ٢٦٧٧' : 'Sahih Muslim 2677', Uri.parse('https://sunnah.com/muslim:2677')),
    (ar ? 'جامع الترمذي ٣٥٠٧' : "Jami' at-Tirmidhi 3507", Uri.parse('https://sunnah.com/tirmidhi:3507')),
    (ar ? 'الشورى ١١' : 'Ash-Shuraa 42:11', Uri.parse(verse)),
    (l.namesRefIbnHajar, null),
    (l.namesRefNawawi, null),
  ];
  const muted = TextStyle(color: creamMuted, fontSize: 14, height: 1.4);
  return SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: gold, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l.namesAbout.toUpperCase(),
                  style: TextStyle(color: gold, fontSize: 12, letterSpacing: ar ? 0 : 1.2, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          for (final text in [l.namesAboutHadith, l.namesAboutList, l.namesAboutMore])
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(text, style: TextStyle(color: cream.withValues(alpha: 0.92), fontSize: 16.5, height: 1.6)),
            ),
          Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 8), color: cream.withValues(alpha: 0.08)),
          Text(
            l.namesReferences.toUpperCase(),
            style: TextStyle(color: creamMuted, fontSize: 12, letterSpacing: ar ? 0 : 1.2, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          for (final (name, url) in sources)
            url == null
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(name, style: muted),
                  )
                : InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => openLink(sheet, url, url.host),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: muted.copyWith(color: cream, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Transform.flip(
                            flipX: ar,
                            child: const Icon(Icons.open_in_new_rounded, size: 14, color: creamMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
        ],
      ),
    ),
  );
});

/// The verses of the names, read the first time a name is opened.
final Future<NameVerses> _verses = rootBundle
    .load('assets/content/names.json')
    .then((data) => NameVerses.fromJson(jsonDecode(utf8.decode(data.buffer.asUint8List())) as Map<String, dynamic>));

class NamePages extends StatefulWidget {
  const NamePages({super.key, required this.initial});

  /// The name to open at, its index in names99.
  final int initial;

  @override
  State<NamePages> createState() => _NamePagesState();
}

class _NamePagesState extends State<NamePages> {
  late final _pages = PageController(initialPage: widget.initial);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: night,
    appBar: AppBar(),
    body: FutureBuilder(
      future: _verses,
      builder: (context, verses) => PageView.builder(
        controller: _pages,
        itemCount: max(StoreScope.of(context).namesMet, widget.initial + 1),
        itemBuilder: (context, i) => _Name(index: i, all: verses.data),
      ),
    ),
  );
}

/// One name: the Arabic large, then (not for Arabic readers) its Latin letters and meaning, and the
/// button to its verses or hadith.
class _Name extends StatelessWidget {
  const _Name({required this.index, required this.all});

  final int index;
  final NameVerses? all; // null until read

  @override
  Widget build(BuildContext context) {
    final (name, all, l) = (names99[index], this.all, context.l);
    final count = all?.of(index).length ?? 0;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Text(
                name.arabic,
                textDirection: TextDirection.rtl,
                style: const TextStyle(color: cream, fontFamily: 'Amiri', fontSize: 54, height: 1.6),
              ),
              if (context.lang != 'ar') ...[
                Text(
                  name.latinIn(context.lang),
                  style: const TextStyle(color: creamMuted, fontSize: 17, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 10),
                Text(
                  name.meaningIn(context.lang),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: cream, fontSize: 20, height: 1.3, fontWeight: FontWeight.w500),
                ),
              ],
              const SizedBox(height: 20),
              if (all != null)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _Reader(index: index, all: all),
                    ),
                  ),
                  style: TextButton.styleFrom(foregroundColor: creamMuted, minimumSize: const Size(0, 44)),
                  child: Text(count > 0 ? l.namesShowVerses(count) : l.namesShowHadith),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A name's verses, then its hadith, one to a screen: swipe for the next. The first with its note where
/// one is needed; whose translation each is, in the sheet it opens.
class _Reader extends StatelessWidget {
  const _Reader({required this.index, required this.all});

  final int index;
  final NameVerses all;

  @override
  Widget build(BuildContext context) {
    final (l, lang) = (context.l, context.lang);
    final verses = all.of(index);
    final hadith = all.hadith(index);
    final pages = <(List<String>, Widget)>[
      for (final (i, v) in verses.indexed)
        (
          [if (i == 0 && index == 0) l.namesAllahVerses, if (i == 0 && all.byMeaning(index)) l.namesByMeaning],
          _Text(words: v.words, name: v.name, marks: v.marks, reference: all.reference(v.key, lang), light: all.light(v)),
        ),
      for (final (i, h) in hadith.indexed)
        (
          [if (i == 0 && verses.isEmpty) l.namesNotInQuran, if (i == 0 && all.hadithByMeaning(index)) l.namesHadithByMeaning],
          _Text(
            words: h.words,
            name: h.name,
            marks: h.marks,
            reference: all.hadithReference(h.id, lang),
            light: all.hadithLight(h),
            quran: false,
          ),
        ),
    ];
    const muted = TextStyle(color: creamMuted, fontSize: 13, height: 1.45);
    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 72,
        // Whose verses these are: the name, and (not for Arabic readers) its Latin letters.
        title: Column(
          children: [
            Text(
              names99[index].arabic,
              style: const TextStyle(color: cream, fontFamily: 'Amiri', fontSize: 26, height: 1.5),
            ),
            if (lang != 'ar')
              Text(
                names99[index].latinIn(lang),
                style: const TextStyle(color: creamMuted, fontSize: 13, fontWeight: FontWeight.w500),
              ),
          ],
        ),
      ),
      body: PageView.builder(
        itemCount: pages.length,
        itemBuilder: (context, i) {
          final (notes, text) = pages[i];
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final note in notes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(note, style: muted),
                      ),
                    text,
                    const SizedBox(height: 14),
                    Text('${i + 1} / ${pages.length}', textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: muted),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A verse or hadith: the Arabic with the name in gold, its meaning in the reader's language with
/// the name in gold too (not for Arabic readers; English where a hadith has none in theirs), and
/// where it is. Tapped: the whole of it in the sheet the lights open in, with a link to its source.
class _Text extends StatelessWidget {
  const _Text({
    required this.words,
    required this.name,
    required this.marks,
    required this.reference,
    required this.light,
    this.quran = true,
  });

  final List<String> words;
  final List<int> name; // the words that are the name
  final Map<String, List<int>> marks; // where the name is in each translation: [start, end, …]
  final String reference;
  final bool quran; // the Quran's own script, or a hadith's
  final Light light; // it, to read and to open

  @override
  Widget build(BuildContext context) => TapCard(
    onTap: () => showLight(context, light),
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            children: [
              for (final (i, word) in words.indexed)
                TextSpan(
                  text: i == 0 ? word : ' $word',
                  style: name.contains(i) ? const TextStyle(color: gold) : null,
                ),
            ],
          ),
          textDirection: TextDirection.rtl,
          style: quran
              ? const TextStyle(color: cream, fontFamily: 'AmiriQuran', fontSize: 26, height: 2)
              : const TextStyle(color: cream, fontFamily: 'Amiri', fontSize: 23, height: 1.9),
        ),
        if (context.lang != 'ar') ...[const SizedBox(height: 6), _meaning(context.lang)],
        const SizedBox(height: 8),
        Text(
          reference,
          textAlign: TextAlign.end,
          style: const TextStyle(color: creamMuted, fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );

  /// Its meaning in [language], the name in gold (as English where a hadith has none in [language]).
  Widget _meaning(String language) {
    final text = light.textIn(language);
    final at = marks[text == light.en ? 'en' : language] ?? const [];
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < at.length; i += 2) ...[
            TextSpan(text: text.substring(i == 0 ? 0 : at[i - 1], at[i])),
            TextSpan(
              text: text.substring(at[i], at[i + 1]),
              style: const TextStyle(color: gold),
            ),
          ],
          TextSpan(text: text.substring(at.isEmpty ? 0 : at.last)),
        ],
      ),
      style: const TextStyle(color: cream, fontSize: 16.5, height: 1.5),
    );
  }
}
