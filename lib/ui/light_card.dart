// A light (verse or hadith) on glass over the sky, and the sheet to read it in full.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/light.dart';
import 'sky.dart';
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
  const LightCard({super.key, required this.light, required this.progress, this.label, this.maxLines = 4, this.onTap});

  final Light light;
  final double progress;
  final String? label; // e.g. "Found at 1 km"
  final int maxLines;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = inkOn(progress);
    // Holding the card opens it too: its long press wins over the sign of the sky behind it.
    return GestureDetector(
      onLongPress: () => showLight(context, light),
      child: Glass(
        progress: progress,
        onTap: onTap ?? () => showLight(context, light),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null) ...[
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 15, color: progress < 0.6 ? gold : const Color(0xFFB07A1E)),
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
void showLight(BuildContext context, Light l, {String? label}) {
  showModalBottomSheet<void>(
    useSafeArea: true, // the handle stays below the status bar, so it can be pulled
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (sheet) {
      const ink = cream;
      final words = sheet.l;
      final lang = sheet.lang;
      // The link: its translation in the reader's language (English for Arabic) if there is one, else
      // the source.
      final own = l.translationSourceUrl(lang == 'ar' ? 'en' : lang);
      final url = own ?? l.sourceUrl;
      final inOwnLanguage = own != null || lang == 'en' || lang == 'ar';
      final link = l.isQuran || inOwnLanguage ? words.readOwnOn(url.host) : words.readEnglishOn(url.host);
      final note = l.isQuran
          ? words.noteQuran
          : lang == 'de' && l.de == null && l.deDraft != null
          ? words.noteGermanDraft
          : l.textIn(lang) == l.en
          ? words.noteSunnahEnglish
          : words.noteSunnah;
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
                      (label ?? (l.isQuran ? words.fromQuran : words.fromSunnah)).toUpperCase(),
                      style: TextStyle(color: gold, fontSize: 12, letterSpacing: lang == 'ar' ? 0 : 1.2, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: LightWords(light: l, language: 'ar', style: const TextStyle(color: ink, fontSize: 22)),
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
              Text(l.sourceIn(lang), style: TextStyle(color: ink.withValues(alpha: 0.78), fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(note, style: TextStyle(color: ink.withValues(alpha: 0.55), fontSize: 13, height: 1.4)),
              if (!l.isQuran && lang == 'ru') ...[
                const SizedBox(height: 10),
                Text(words.noteRussian, style: TextStyle(color: ink.withValues(alpha: 0.6), fontSize: 13, height: 1.5)),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: gold.withValues(alpha: 0.14),
                    foregroundColor: gold,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final failed = words.couldNotOpen(url.host);
                    var ok = false;
                    try {
                      ok = await launchUrl(url, mode: LaunchMode.externalApplication);
                    } catch (_) {}
                    if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
                  },
                  icon: Transform.flip(
                    flipX: Directionality.of(sheet) == TextDirection.rtl,
                    child: const Icon(Icons.open_in_new_rounded, size: 18),
                  ),
                  label: Text(link, textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
