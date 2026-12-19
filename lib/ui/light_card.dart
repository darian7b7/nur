// A light (verse or hadith) on glass over the sky, and the sheet to read it in full.
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/light.dart';
import '../store.dart';
import 'share_view.dart';
import 'sky.dart';
import 'support_ui.dart';
import 'theme.dart';
import 'words.dart';

/// The words of [light] in [language] ('ar' or 'en'), in the right script and font: the Quran in
/// Amiri Quran, hadith in Amiri, a little larger and right to left; English as it is.
class LightWords extends StatelessWidget {
  const LightWords({super.key, required this.light, required this.language, required this.style, this.maxLines});

  final Light light;
  final String language;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final arabic = language == 'ar';
    return Text(
      light.textIn(language),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textDirection: arabic ? TextDirection.rtl : null,
      style: arabic
          ? style.copyWith(
              fontFamily: light.isQuran ? 'AmiriQuran' : 'Amiri',
              fontSize: (style.fontSize ?? 17) * 1.25,
              height: 1.9,
              fontStyle: FontStyle.normal,
            )
          : style,
    );
  }
}

class LightCard extends StatelessWidget {
  const LightCard({
    super.key,
    required this.light,
    required this.progress,
    this.label,
    this.maxLines = 4,
    this.onTap,
    this.isNew = false,
    this.today = const [],
  });

  final Light light;
  final double progress;
  final String? label; // e.g. "Found at 1 km"
  final int maxLines;
  final VoidCallback? onTap;

  /// Found today for the first time and not opened yet (Today): a gold edge.
  final bool isNew;

  /// The lights found on today's walk (Today): opened, the earlier ones are a swipe away.
  final List<Light> today;

  @override
  Widget build(BuildContext context) {
    final ink = inkOn(progress);
    // Holding the card opens it too: its long press wins over the sign of the sky behind it.
    return GestureDetector(
      onLongPress: () => showLight(context, light, today: today),
      child: Glass(
        progress: progress,
        edge: isNew ? goldOn(progress) : null,
        onTap: onTap ?? () => showLight(context, light, today: today),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null) ...[
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 15, color: goldOn(progress)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label!.toUpperCase(),
                      style: TextStyle(
                        color: mutedOn(progress),
                        fontSize: 12,
                        letterSpacing: context.lang == 'ar' ? 0 : 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            LightWords(
              light: light,
              language: context.lang,
              maxLines: maxLines,
              style: TextStyle(color: ink, fontSize: 17, height: 1.45),
            ),
            const SizedBox(height: 8),
            Text(
              light.sourceIn(context.lang),
              style: TextStyle(color: mutedOn(progress), fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// The whole verse or hadith, calm and large: what kind it is, the Arabic, its meaning in the reader's
/// language (not for Arabic), the source and whose translation, and a link to read it at its source.
/// Opened, a new light is new no more. With [today], the lights found on today's walk, the others are
/// a swipe away: the sheet as tall as the tallest of them, so it stays still.
void showLight(BuildContext context, Light l, {String? label, List<Light> today = const []}) {
  final store = context.getInheritedWidgetOfExactType<StoreScope>()?.notifier;
  store?.opened(l);
  final at = today.indexWhere((t) => t.id == l.id);
  final swipe = PageController(initialPage: max(at, 0));
  showNightSheet<void>(context, (sheet) {
    if (today.length < 2 || at < 0) return SafeArea(child: SingleChildScrollView(child: _light(context, sheet, l, label)));
    final pages = [for (final t in today) _light(context, sheet, t, t.id == l.id ? label : null)];
    return SafeArea(
      child: SingleChildScrollView(
        child: Stack(
          children: [
            for (final page in pages)
              Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: page),
            Positioned.fill(
              child: PageView(controller: swipe, onPageChanged: (i) => store?.opened(today[i]), children: pages),
            ),
          ],
        ),
      ),
    );
  }).whenComplete(swipe.dispose);
}

/// One light in the sheet.
Widget _light(BuildContext context, BuildContext sheet, Light l, String? label) {
  const ink = cream;
  final words = sheet.l;
  final lang = sheet.lang;
  // The link: its translation in the reader's language if there is one, else the source (for Arabic
  // always the source).
  final own = lang == 'ar' ? null : l.translationSourceUrl(lang);
  final url = own ?? l.sourceUrl;
  final inOwnLanguage = own != null || lang == 'en' || lang == 'ar';
  final link = inOwnLanguage ? words.readOwnOn(url.host) : words.readEnglishOn(url.host);
  final english = lang != 'en' && l.textIn(lang) == l.en; // no translation in the reader's language
  final note = l.isQuran
      ? (english ? words.noteQuranEnglish : words.noteQuran)
      : english
      ? words.noteSunnahEnglish
      : own?.host == 'hadeethenc.com'
      ? words.noteHadeethEnc
      : words.noteSunnah;
  return Padding(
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
                (label ?? (l.isQuran ? words.fromQuran : words.fromSunnah)).toUpperCase(),
                style: TextStyle(color: gold, fontSize: 12, letterSpacing: lang == 'ar' ? 0 : 1.2, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: LightWords(
            light: l,
            language: 'ar',
            style: const TextStyle(color: ink, fontSize: 22),
          ),
        ),
        const SizedBox(height: 20),
        if (lang != 'ar') ...[
          Container(height: 1, color: ink.withValues(alpha: 0.08)),
          const SizedBox(height: 20),
          LightWords(
            light: l,
            language: lang,
            style: TextStyle(color: ink.withValues(alpha: 0.92), fontSize: 18, height: 1.6),
          ),
          const SizedBox(height: 20),
        ],
        Text(
          l.sourceIn(lang),
          style: TextStyle(color: ink.withValues(alpha: 0.78), fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(note, style: TextStyle(color: ink.withValues(alpha: 0.55), fontSize: 13, height: 1.4)),
        if (!l.isQuran && lang == 'ru' && l.ru != null && own == null) ...[
          const SizedBox(height: 10),
          Text(words.noteRussian, style: TextStyle(color: ink.withValues(alpha: 0.6), fontSize: 13, height: 1.5)),
        ],
        const SizedBox(height: 22),
        // Shared as a picture: this light on the sky.
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: night,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              textStyle: const TextStyle(
                fontFamily: 'Roboto',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () {
              Navigator.of(sheet).pop();
              openLightView(context, start: l);
            },
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text(words.share),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: gold.withValues(alpha: 0.14),
              foregroundColor: gold,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              textStyle: const TextStyle(
                fontFamily: 'Roboto',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => openLink(context, url, url.host),
            icon: Transform.flip(
              flipX: Directionality.of(sheet) == TextDirection.rtl,
              child: const Icon(Icons.open_in_new_rounded, size: 18),
            ),
            label: Text(link, textAlign: TextAlign.center),
          ),
        ),
      ],
    ),
  );
}
