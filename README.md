# Nūr

A calm walking app: your day starts at night, and as you walk the sun rises over your path. Along the way you find verses of the Quran (Saheeh International) and authentic hadith (Sahih al-Bukhari, Sahih Muslim), a new path every day.

- Steps from the phone's step sensor and Health Connect. Location only if the user allows it (prayer times, Qibla, and the "Only count outdoor walks" place check), and Android's walk detection only with that filter on. No account, and release builds have no internet permission (`android/app/src/release/AndroidManifest.xml`): nothing leaves the phone.
- Flutter. `flutter test` runs the tests; `flutter build appbundle --release` builds the Play Store bundle (needs `android/key.properties`, kept outside git).
- Play Store material: `store/`. Website and privacy policy: https://darian7b7.github.io/nur/

## Languages

- **App words:** `lib/l10n/app_en.arb`, `app_ar.arb`, `app_de.arb` and `app_ru.arb` (Flutter's gen-l10n; nothing hardcoded in the screens). To add a language, copy `app_en.arb` to `app_<code>.arb`, translate the values, and add it.
- **Verses and hadith:** `assets/content/content.json`, with the original Arabic and each language. `tool/build_content.py` filled in the Arabic from quran.com and Sahih al-Bukhari / Sahih Muslim and checked every English text word for word against its source, but it still reads the older `assets/content/lights.json` and doesn't know the newer sections (`dawnPool`, `times`, `signs`): update it before using it again.
- **Fonts:** Amiri Quran (Quran), Amiri (hadith), Noto Sans Arabic (Arabic labels), all SIL Open Font License (`assets/fonts/`).
