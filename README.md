# Nūr

A calm walking app: your day starts at night, and as you walk the sun rises over your path. Along the way you find verses of the Quran (Saheeh International) and authentic hadith (Sahih al-Bukhari, Sahih Muslim), a new path every day.

- **Prayer times** for where you are: ten calculation methods, the Asr of your school, each time movable by a few minutes to match your mosque, and a short "From the Sunnah" note for the hours after Fajr.
- **Qibla** with the phone's compass, true north from the magnetic declination where you are, and a warning when something magnetic nearby disturbs it.
- **The 99 names of Allah** in the order of Jami' at-Tirmidhi 3507, each with the verses of the Quran that call Allah by it, and hadith where there are any: from al-Bukhari or Muslim, or graded sahih with the grade shown.
- **Share** a verse or hadith you found as a picture, through Android's share sheet.
- Steps from the phone's step sensor and Health Connect. Location only if the user allows it (prayer times, Qibla, the sun and moon in the sky, and the "Only count outdoor walks" place check), and Android's walk detection only with that filter on. No account, and release builds have no internet permission (`android/app/src/release/AndroidManifest.xml`): nothing leaves the phone.
- Premium (widget colours, your own colours, night skies as wallpapers) is in developer builds only: worship is never locked.
- Flutter. `flutter test` runs the tests; `flutter build appbundle --release` builds the Play Store bundle (needs `android/key.properties`, kept outside git).
- Play Store material: `store/`. Website and privacy policy: https://darian7b7.github.io/nur/ (from `docs/`).

## Languages

English, Arabic, German and Russian.

- **App words:** `lib/l10n/app_en.arb`, `app_ar.arb`, `app_de.arb` and `app_ru.arb` (Flutter's gen-l10n; nothing hardcoded in the screens). To add a language, copy `app_en.arb` to `app_<code>.arb`, translate the values, and add it.
- **Verses and hadith:** only published translations, never by hand. Quran: Saheeh International (English), Bubenheim & Elyas (German) and Rwwad (Russian), from quran.com and quranenc.com. Hadith: sunnah.com (English) and HadeethEnc (German and Russian); a hadith with no published German shows the English, marked as English.
- **Content files:** `assets/content/content.json` (the lights) is checked and filled in by `tool/build_content.py`; `assets/content/names.json` (the 99 names) is built by `tool/build_names.py`. Both take the Arabic from its source, and nothing Arabic is typed by hand.
- **Fonts:** Amiri Quran (Quran), Amiri (hadith), Noto Sans Arabic (Arabic labels), Roboto, all SIL Open Font License (`assets/fonts/`).
