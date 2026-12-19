#!/usr/bin/env python3
"""Builds the 99 names of Allah, in the order of Jami' at-Tirmidhi 3507.

lib/core/names.dart: each name's Arabic (the hadith's own text), its transliteration and its short
English meaning (both from the hadith's published English translation, Darussalam, as on
sunnah.com).

assets/content/names.json: for each name, every verse of the Qur'an where Allah is called by it, in
the same word: "Allah is Knowing", "He is the Most High, the Most Great", "sufficient is Allah as
Disposer of affairs". Not where the word means something else (al-Akhir in "the Last Day", al-Azim
in "the Great Throne", al-Hakim in "the wise Book") or is said of someone else (ra'uf rahim of the
Prophet in 9:128), and not as a verb or in the plural. For the name Allah, which is in some 2,700
places, the verses that say "I am Allah" and "He is Allah". The lists below were read verse by
verse; this tool checks that each verse has the name in it and marks where. The Arabic is the
Uthmani text and the English Saheeh International, both from quran.com as in build_content.py; the
German (Bubenheim & Elyas) and Russian (Rwwad) from QuranEnc, as the lights. For the names the Quran
has only in another form, the verses with a word of their root (MEANING), and for seven of them an
authentic hadith (NAME_HADITH): its English checked against sunnah.com, its German and Russian
HadeethEnc's (HADITH_TEXT). In each translation the words for the name are marked too
(IN_TRANSLATION).

    python3 tool/build_names.py

Downloads are kept in tool/.cache.
"""
import json
import pathlib
import re
import sys
import urllib.request

sys.dont_write_bytecode = True  # no tool/__pycache__ from the import below
from build_content import excerpt, in_order, norm_en, plain as letters  # noqa: E402

HADITH = 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/{}/3507.min.json'
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'lib' / 'core' / 'names.dart'
JSON = ROOT / 'assets' / 'content' / 'names.json'
CACHE = ROOT / 'tool' / '.cache'
QURAN = ('https://api.quran.com/api/v4/verses/by_chapter/{}?words=true&word_fields=text_uthmani,text_imlaei'
         '&fields=text_uthmani&translations=20&per_page=300')
CHAPTERS = 'https://api.quran.com/api/v4/chapters?language=en'
SUNNAH = 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/{}.min.json'
HADEETHENC = 'https://hadeethenc.com/api/v1/hadeeths/one/?language={}&id={}'
QURANENC = 'https://quranenc.com/api/v1/translation/sura/{}/{}'  # German Bubenheim & Elyas, Russian Rwwad
AR_DIGITS = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩')
PAUSES = 'ۖۗۚۛۙۘ۞'

VERSES = {
    'Allāh': '6:3 18:38 20:14 27:9 28:30 28:70 34:27 39:4 59:22 59:23 59:24 112:1',
    'Ar-Raḥmān': (
        '1:1 1:3 2:163 13:30 17:110 19:18 19:26 19:44 19:45 19:58 19:61 19:69 19:75 19:78 19:85 19:87 '
        '19:88 19:91 19:92 19:93 19:96 20:5 20:90 20:108 20:109 21:26 21:36 21:42 21:112 25:26 25:59 '
        '25:60 25:63 26:5 27:30 36:11 36:15 36:23 36:52 41:2 43:17 43:19 43:20 43:33 43:36 43:45 '
        '43:81 50:33 55:1 59:22 67:3 67:19 67:20 67:29 78:37 78:38'
    ),
    'Ar-Raḥīm': (
        '1:1 1:3 2:37 2:54 2:128 2:143 2:160 2:163 2:173 2:182 2:192 2:199 2:218 2:226 3:31 3:89 '
        '3:129 4:16 4:23 4:25 4:29 4:64 4:96 4:100 4:106 4:110 4:129 4:152 5:3 5:34 5:39 5:74 5:98 '
        '6:54 6:145 6:165 7:153 7:167 8:69 8:70 9:5 9:27 9:91 9:99 9:102 9:104 9:117 9:118 10:107 '
        '11:41 11:90 12:53 12:98 14:36 15:49 16:7 16:18 16:47 16:110 16:115 16:119 17:66 22:65 24:5 '
        '24:20 24:22 24:33 24:62 25:6 25:70 26:9 26:68 26:104 26:122 26:140 26:159 26:175 26:191 '
        '26:217 27:11 27:30 28:16 30:5 32:6 33:5 33:24 33:43 33:50 33:59 33:73 34:2 36:5 36:58 39:53 '
        '41:2 41:32 42:5 44:42 46:8 48:14 49:5 49:12 49:14 52:28 57:9 57:28 58:12 59:10 59:22 60:7 '
        '60:12 64:14 66:1 73:20'
    ),
    'Al-Malik': '20:114 23:116 59:23 62:1 114:2',
    'Al-Quddūs': '59:23 62:1',
    'As-Salām': '59:23',
    'Al-Muʾmin': '59:23',
    'Al-Muhaimin': '59:23',
    'Al-ʿAzīz': (
        '2:129 2:209 2:220 2:228 2:240 2:260 3:4 3:6 3:18 3:62 3:126 4:56 4:158 4:165 5:38 5:95 5:118 '
        '6:96 8:10 8:49 8:63 8:67 9:40 9:71 11:66 14:1 14:4 14:47 16:60 22:40 22:74 26:9 26:68 26:104 '
        '26:122 26:140 26:159 26:175 26:191 26:217 27:9 27:78 29:26 29:42 30:5 30:27 31:9 31:27 32:6 '
        '33:25 34:6 34:27 35:2 35:28 36:5 36:38 38:9 38:66 39:1 39:5 39:37 40:2 40:8 40:42 41:12 42:3 '
        '42:19 43:9 44:42 45:2 45:37 46:2 48:7 48:19 54:42 57:1 57:25 58:21 59:1 59:23 59:24 60:5 '
        '61:1 62:1 62:3 64:18 67:2 85:8'
    ),
    'Al-Jabbār': '59:23',
    'Al-Mutakabbir': '59:23',
    'Al-Khāliq': '6:102 13:16 39:62 40:62 59:24',
    'Al-Bāriʾ': '59:24',
    'Al-Muṣawwir': '59:24',
    'Al-Ghaffār': '20:82 38:66 39:5 40:42 71:10',
    'Al-Qahhār': '12:39 13:16 14:48 38:65 39:4 40:16',
    'Al-Wahhāb': '3:8 38:9 38:35',
    'Ar-Razzāq': '51:58',
    'Al-Fattāḥ': '34:26',
    'Al-ʿAlīm': (
        '2:29 2:32 2:95 2:115 2:127 2:137 2:158 2:181 2:215 2:224 2:227 2:231 2:244 2:246 2:247 2:256 '
        '2:261 2:268 2:273 2:282 2:283 3:34 3:35 3:63 3:92 3:115 3:119 3:121 3:154 4:11 4:12 4:17 '
        '4:24 4:26 4:32 4:35 4:39 4:70 4:92 4:104 4:111 4:127 4:147 4:148 4:170 4:176 5:7 5:54 5:76 '
        '5:97 6:13 6:83 6:96 6:101 6:115 6:128 6:139 7:200 8:17 8:42 8:43 8:53 8:61 8:71 8:75 9:15 '
        '9:28 9:44 9:47 9:60 9:97 9:98 9:103 9:106 9:110 9:115 10:36 10:65 11:5 12:6 12:19 12:34 '
        '12:50 12:83 12:100 15:25 15:86 16:28 16:70 21:4 22:52 22:59 23:51 24:18 24:21 24:28 24:32 '
        '24:35 24:41 24:58 24:59 24:60 24:64 26:220 27:6 27:78 29:5 29:60 29:62 30:54 31:23 31:34 '
        '33:1 33:40 33:51 33:54 34:26 35:8 35:38 35:44 36:38 36:79 36:81 39:7 40:2 41:12 41:36 42:12 '
        '42:24 42:50 43:9 43:84 44:6 48:4 48:26 49:1 49:8 49:13 49:16 51:30 57:3 57:6 58:7 60:10 62:7 '
        '64:4 64:11 66:2 66:3 67:13 76:30'
    ),
    'Al-Qābiḍ': '',
    'Al-Bāsiṭ': '',
    'Al-Khāfiḍ': '',
    'Ar-Rāfiʿ': '',
    'Al-Muʿizz': '',
    'Al-Mudhil': '',
    'As-Samīʿ': (
        '2:127 2:137 2:181 2:224 2:227 2:244 2:256 3:34 3:35 3:38 3:121 4:58 4:134 4:148 5:76 6:13 '
        '6:115 7:200 8:17 8:42 8:53 8:61 9:98 9:103 10:65 12:34 14:39 17:1 21:4 22:61 22:75 24:21 '
        '24:60 26:220 29:5 29:60 31:28 34:50 40:20 40:56 41:36 42:11 44:6 49:1 58:1'
    ),
    'Al-Baṣīr': (
        '2:96 2:110 2:233 2:237 2:265 3:15 3:20 3:156 3:163 4:58 4:134 5:71 8:39 8:72 11:112 17:1 '
        '17:17 17:30 17:96 20:35 22:61 22:75 25:20 31:28 33:9 34:11 35:31 35:45 40:20 40:44 40:56 '
        '41:40 42:11 42:27 48:24 49:18 57:4 58:1 60:3 64:2 67:19 84:15'
    ),
    'Al-Ḥakam': '6:114',
    'Al-ʿAdl': '',
    'Al-Laṭīf': '6:103 12:100 22:63 31:16 33:34 42:19 67:14',
    'Al-Khabīr': (
        '2:234 2:271 3:153 3:180 4:35 4:94 4:128 4:135 5:8 6:18 6:73 6:103 9:16 11:1 11:111 17:17 '
        '17:30 17:96 22:63 24:30 24:53 25:58 27:88 31:16 31:29 31:34 33:2 33:34 34:1 35:14 35:31 '
        '42:27 48:11 49:13 57:10 58:3 58:11 58:13 59:18 63:11 64:8 66:3 67:14 100:11'
    ),
    'Al-Ḥalīm': '2:225 2:235 2:263 3:155 4:12 5:101 17:44 22:59 33:51 35:41 64:17',
    'Al-ʿAẓīm': '2:255 42:4 56:74 56:96 69:33 69:52',
    'Al-Ghafūr': (
        '2:173 2:182 2:192 2:199 2:218 2:225 2:226 2:235 3:31 3:89 3:129 3:155 4:23 4:25 4:43 4:96 '
        '4:99 4:100 4:106 4:110 4:129 4:152 5:3 5:34 5:39 5:74 5:98 5:101 6:54 6:145 6:165 7:153 '
        '7:167 8:69 8:70 9:5 9:27 9:91 9:99 9:102 10:107 11:41 12:53 12:98 14:36 15:49 16:18 16:110 '
        '16:115 16:119 17:25 17:44 18:58 22:60 24:5 24:22 24:33 24:62 25:6 25:70 27:11 28:16 33:5 '
        '33:24 33:50 33:59 33:73 34:2 34:15 35:28 35:30 35:34 35:41 39:53 41:32 42:5 42:23 46:8 48:14 '
        '49:5 49:14 57:28 58:2 58:12 60:7 60:12 64:14 66:1 67:2 73:20 85:14'
    ),
    'Ash-Shakūr': '35:30 35:34 42:23 64:17',
    'Al-ʿAliyy': '2:255 4:34 22:62 31:30 34:23 40:12 42:4 42:51',
    'Al-Kabīr': '4:34 13:9 22:62 31:30 34:23 40:12',
    'Al-Ḥafīẓ': '11:57 34:21 42:6',
    'Al-Muqīt': '4:85',
    'Al-Ḥasīb': '4:6 4:86 33:39',
    'Al-Jalīl': '',
    'Al-Karīm': '27:40 82:6',
    'Ar-Raqīb': '4:1 5:117 33:52',
    'Al-Mujīb': '11:61',
    'Al-Wāsiʿ': '2:115 2:247 2:261 2:268 3:73 4:130 5:54 24:32 53:32',
    'Al-Ḥakīm': (
        '2:32 2:129 2:209 2:220 2:228 2:240 2:260 3:6 3:18 3:62 3:126 4:11 4:17 4:24 4:26 4:56 4:92 '
        '4:104 4:111 4:130 4:158 4:165 4:170 5:38 5:118 6:18 6:73 6:83 6:128 6:139 8:10 8:49 8:63 '
        '8:67 8:71 9:15 9:28 9:40 9:60 9:71 9:97 9:106 9:110 11:1 12:6 12:83 12:100 14:4 15:25 16:60 '
        '22:52 24:10 24:18 24:58 24:59 27:6 27:9 29:26 29:42 30:27 31:9 31:27 33:1 34:1 34:27 35:2 '
        '39:1 40:8 41:42 42:3 42:51 43:84 45:2 45:37 46:2 48:4 48:7 48:19 49:8 51:30 57:1 59:1 59:24 '
        '60:5 60:10 61:1 62:1 62:3 64:18 66:2 76:30'
    ),
    'Al-Wadūd': '11:90 85:14',
    'Al-Majīd': '11:73 85:15',
    'Al-Bāʿith': '',
    'Ash-Shahīd': (
        '3:98 4:33 4:79 4:166 5:117 6:19 10:29 10:46 13:43 17:96 22:17 29:52 33:55 34:47 41:53 46:8 '
        '48:28 58:6 85:9'
    ),
    'Al-Ḥaqq': '6:62 10:30 10:32 18:44 20:114 22:6 22:62 23:116 24:25 31:30',
    'Al-Wakīl': '3:173 4:81 4:132 4:171 6:102 11:12 12:66 17:2 17:65 28:28 33:3 33:48 39:62 73:9',
    'Al-Qawiyy': '8:52 11:66 22:40 22:74 33:25 40:22 42:19 57:25 58:21',
    'Al-Matīn': '51:58',
    'Al-Waliyy': '2:257 3:68 4:45 6:14 42:9 42:28 45:19',
    'Al-Ḥamīd': (
        '2:267 4:131 11:73 14:1 14:8 22:24 22:64 31:12 31:26 34:6 35:15 41:42 42:28 57:24 60:6 64:6 '
        '85:8'
    ),
    'Al-Muḥṣi': '',
    'Al-Mubdiʾ': '',
    'Al-Muʿīd': '',
    'Al-Muḥyi': '30:50 41:39',
    'Al-Mumīt': '',
    'Al-Ḥayyu': '2:255 3:2 20:111 25:58 40:65',
    'Al-Qayyūm': '2:255 3:2 20:111',
    'Al-Wājid': '',
    'Al-Mājid': '',
    'Al-Wāḥid': (
        '2:133 2:163 4:171 5:73 6:19 9:31 12:39 13:16 14:48 14:52 16:22 16:51 18:110 21:108 22:34 '
        '29:46 37:4 38:5 38:65 39:4 40:16 41:6'
    ),
    'Aṣ-Ṣamad': '112:2',
    'Al-Qādir': '6:37 6:65 17:99 36:81 46:33 75:40 86:8',
    'Al-Muqtadir': '18:45 54:42 54:55',
    'Al-Muqaddim': '',
    'Al-Muʾakhkhir': '',
    'Al-Awwal': '57:3',
    'Al-Ākhir': '57:3',
    'Aẓ-Ẓāhir': '57:3',
    'Al-Bāṭin': '57:3',
    'Al-Wāli': '',
    'Al-Mutaʿāli': '13:9',
    'Al-Barr': '52:28',
    'At-Tawwāb': '2:37 2:54 2:128 2:160 4:16 4:64 9:104 9:118 24:10 49:12 110:3',
    'Al-Muntaqim': '',
    'Al-ʿAfuww': '4:43 4:99 4:149 22:60 58:2',
    'Ar-Raʾūf': '2:143 2:207 3:30 9:117 16:7 16:47 22:65 24:20 57:9 59:10',
    'Mālikul-Mulk': '3:26',
    'Dhul Jalāli wal Ikrām': '55:27 55:78',
    'Al-Muqsiṭ': '',
    'Al-Jāmiʿ': '3:9 4:140',
    'Al-Ghaniyy': (
        '2:263 2:267 3:97 4:131 6:133 10:68 14:8 22:64 27:40 29:6 31:12 31:26 35:15 39:7 47:38 57:24 '
        '60:6 64:6'
    ),
    'Al-Mughni': '',
    'Al-Māniʿ': '',
    'Aḍ-Ḍār': '',
    'An-Nāfiʿ': '',
    'An-Nūr': '24:35',
    'Al-Hādi': '22:54 25:31',
    'Al-Badīʿ': '2:117 6:101',
    'Al-Bāqi': '',
    'Al-Wārith': '',
    'Ar-Rashīd': '',
    'Aṣ-Ṣabūr': '',
}

# The names the Quran does not have in this form: the verses where Allah does what the name says, or
# it is His, in a word of its root ("And it is Allah who withholds and extends", 2:245; "You honour whom
# You will", 3:26; "We are the inheritors", 15:23). Found by going through every word of each root
# (the Quranic Arabic Corpus) and reading the verses. Not where the word is said of others, or in
# another sense ("We tamed them", 36:72). "2:245:13" is verse 2:245 with its 13th word marked. Three
# have none: patience (aṣ-Ṣabūr) is never said of Allah in the Quran, nor preventing (al-Māniʿ);
# "lowering, raising" in 56:3 is said of the Hour (al-Khāfiḍ).
MEANING = {
    'Al-Qābiḍ': ('قب?ض', '2:245:13 25:46:2,4 39:67:8'),
    'Al-Bāsiṭ': ('ب[سص]و?ط', (
        '2:245:14 5:64:13 13:26:2 17:30:3 28:82:9 29:62:2 30:37:5 30:48:7 34:36:4 34:39:4 39:52:5 '
        '42:12:5 42:27:2'
    )),
    'Ar-Rāfiʿ': ('را?في?ع', (
        '2:63:4 2:93:4 2:253:11 3:55:7 4:154:1 4:158:2 6:83:7 6:165:6 7:176:3 12:76:25 13:2:3 19:57:1 '
        '40:15:1 43:32:12 55:7:2 58:11:18 79:28:1 94:4:1'
    )),
    'Al-Muʿizz': ('عز', '3:26:13'),
    'Al-Mudhil': ('ذل', '3:26:16'),
    'Al-ʿAdl': ('عدل', '6:115:5'),
    'Al-Jalīl': ('جلال', '55:27:5 55:78:5'),
    'Al-Bāʿith': ('بعث', (
        '2:56:2 2:259:22 6:36:6 6:60:10 16:38:6 16:84:2 16:89:2 17:79:9 18:12:2 18:19:2 22:7:9 '
        '36:52:4 58:6:2 58:18:2'
    )),
    'Al-Muḥṣi': ('حص', '19:94:2 36:12:11 58:6:8 72:28:10 78:29:3'),
    'Al-Mubdiʾ': ('بد', '7:29:15 10:4:8 10:34:12 21:104:8 27:64:2 29:19:4 29:20:7 30:11:2 30:27:3 32:7:6 85:13:3'),
    'Al-Muʿīd': ('عيد', (
        '10:4:11 10:34:15 17:51:9 17:69:4 20:21:5 20:55:4 21:104:11 27:64:5 29:19:8 30:11:5 30:27:6 '
        '71:18:2 85:13:4'
    )),
    'Al-Mumīt': ('م[يا]?ت', (
        '2:28:8 2:258:19 2:259:17 3:156:32 7:158:19 9:116:8 10:56:3 15:23:4 22:66:5 23:80:4 26:81:2 '
        '30:40:7 40:11:3 40:68:4 44:8:6 45:26:5 50:43:4 53:44:3 57:2:6 80:21:2'
    )),
    'Al-Wājid': ('جد', '7:102:2,7 20:115:9 38:44:9 51:36:2 93:6:2 93:7:1 93:8:1'),
    'Al-Mājid': ('مجيد', '11:73:14 85:15:3'),
    'Al-Muqaddim': ('قدم', '50:28:6'),
    'Al-Muʾakhkhir': ('خر', (
        '4:77:34 11:8:2 11:104:2 14:10:14 14:42:9 14:44:10 16:61:12 17:62:8 35:45:14 63:10:14 63:11:2 '
        '71:4:5'
    )),
    'Al-Wāli': ('وال', '13:11:35'),
    'Al-Muntaqim': ('نتق', (
        '3:4:18 5:95:44,50 7:136:1 14:47:11 15:79:1 30:47:10 32:22:13 39:37:12 43:25:1 43:41:6 '
        '43:55:3 44:16:6'
    )),
    'Al-Muqsiṭ': ('قسط', '3:18:12 10:4:17 21:47:3'),
    'Al-Mughni': ('غن', '4:130:3 9:28:18 9:74:20 24:32:11 24:33:7 53:48:3 93:8:3'),
    'Aḍ-Ḍār': ('ضر', '6:17:4 6:42:9 7:94:11 7:188:7 10:49:5 10:107:4 36:23:8 39:38:19,23 48:11:27'),
    'An-Nāfiʿ': ('نفع', '7:188:5 10:49:7 48:11:31'),
    'Al-Bāqi': ('بق', '20:73:14 55:27:1'),
    'Al-Wārith': ('را?ث', '3:180:24 15:23:6 19:40:3 19:80:1 21:89:11 28:58:17 57:10:9'),
    'Ar-Rashīd': ('رشد', '18:10:16 18:17:34 18:24:17 21:51:4 72:10:13'),
}

# Authentic hadith with the name, for the names the Quran does not have in this form. Searched for in
# the six books (fawazahmed0/hadith-api, the texts of sunnah.com): the name itself is said of Allah in
# a sahih hadith only for al-Qabid and al-Basit ("Allah is the one Who fixes prices, Who withholds,
# gives lavishly and provides") and al-Muqaddim and al-Mu'akhkhir ("You are the Advancer and You are
# the Delayer"); al-Majid only in hadith graded weak (at-Tirmidhi 2495). For three that have no verse,
# a hadith that says it of Allah in a word of its root (HADITH_BY_MEANING): "None is more patient than
# Allah", "nobody can give what You held back", "He lowers the scale and lifts it". Where two hadith
# would do, the one HadeethEnc translates. Each: the hadith, and the word of it to mark.
# The meaning of each name in German and Russian, and how Russian books write it: Nūr's own
# translation of the English meanings above (no published German or Russian translation of the list
# is at hand), in the words Bubenheim & Elyas, Rwwad and HadeethEnc use for the name where they have
# one ("der Allerbarmer", "Всемилостивый", "Удерживающий"), and two names with one English word
# ("the Watcher") told apart.
IN_GERMAN_RUSSIAN = {
    'Allāh': ('der Eine, außer dem keiner der Anbetung würdig ist', 'Тот, кроме Которого никто не достоин поклонения', 'Аллах'),
    'Ar-Raḥmān': ('der Allerbarmer (gegenüber der ganzen Schöpfung)', 'Всемилостивый (ко всем творениям)', 'Ар-Рахман'),
    'Ar-Raḥīm': ('der Barmherzige (gegenüber den Gläubigen)', 'Милующий (верующих)', 'Ар-Рахим'),
    'Al-Malik': ('der König', 'Царь', 'Аль-Малик'),
    'Al-Quddūs': ('der von allen Mängeln Freie', 'Свободный от всяких недостатков', 'Аль-Куддус'),
    'As-Salām': ('der Gewährer des Heils', 'Дарующий благополучие', 'Ас-Салям'),
    'Al-Muʾmin': ('der Gewährer der Sicherheit', 'Дарующий безопасность', 'Аль-Му’мин'),
    'Al-Muhaimin': ('der Wächter', 'Блюститель', 'Аль-Мухаймин'),
    'Al-ʿAzīz': ('der Allmächtige', 'Могущественный', 'Аль-Азиз'),
    'Al-Jabbār': ('der Gewalthaber', 'Всесильный', 'Аль-Джаббар'),
    'Al-Mutakabbir': ('der Überragende', 'Превосходящий', 'Аль-Мутакаббир'),
    'Al-Khāliq': ('der Schöpfer', 'Творец', 'Аль-Халик'),
    'Al-Bāriʾ': ('der Erschaffer', 'Создатель', 'Аль-Бари'),
    'Al-Muṣawwir': ('der Gestalter', 'Придающий облик', 'Аль-Мусаввир'),
    'Al-Ghaffār': ('der immer wieder Vergebende', 'Всепрощающий', 'Аль-Гаффар'),
    'Al-Qahhār': ('der Allbezwinger', 'Всепокоряющий', 'Аль-Каххар'),
    'Al-Wahhāb': ('der Schenkende', 'Дарующий', 'Аль-Ваххаб'),
    'Ar-Razzāq': ('der Versorger', 'Дарующий удел', 'Ар-Раззак'),
    'Al-Fattāḥ': ('der Öffnende', 'Открывающий', 'Аль-Фаттах'),
    'Al-ʿAlīm': ('der Allwissende', 'Знающий', 'Аль-Алим'),
    'Al-Qābiḍ': ('der Zurückhaltende', 'Удерживающий', 'Аль-Кабид'),
    'Al-Bāsiṭ': ('der Gebende', 'Простирающий', 'Аль-Басит'),
    'Al-Khāfiḍ': ('der Herabsetzende', 'Понижающий', 'Аль-Хафид'),
    'Ar-Rāfiʿ': ('der Erhöhende', 'Возвышающий', 'Ар-Рафи'),
    'Al-Muʿizz': ('der Ehre Verleihende', 'Дарующий величие', 'Аль-Муизз'),
    'Al-Mudhil': ('der Demütigende', 'Унижающий', 'Аль-Музилль'),
    'As-Samīʿ': ('der Allhörende', 'Слышащий', 'Ас-Сами'),
    'Al-Baṣīr': ('der Allsehende', 'Видящий', 'Аль-Басир'),
    'Al-Ḥakam': ('der Richter', 'Судья', 'Аль-Хакам'),
    'Al-ʿAdl': ('der Gerechte', 'Справедливый', 'Аль-Адль'),
    'Al-Laṭīf': ('der Feinfühlige', 'Добрый', 'Аль-Латыф'),
    'Al-Khabīr': ('der Kundige', 'Сведущий', 'Аль-Хабир'),
    'Al-Ḥalīm': ('der Nachsichtige', 'Сдержанный', 'Аль-Халим'),
    'Al-ʿAẓīm': ('der Allgewaltige', 'Великий', 'Аль-Азым'),
    'Al-Ghafūr': ('der Allvergebende', 'Прощающий', 'Аль-Гафур'),
    'Ash-Shakūr': ('der Dankbare', 'Благодарный', 'Аш-Шакур'),
    'Al-ʿAliyy': ('der Höchste', 'Всевышний', 'Аль-Алий'),
    'Al-Kabīr': ('der Große', 'Превеликий', 'Аль-Кабир'),
    'Al-Ḥafīẓ': ('der Hüter', 'Хранитель', 'Аль-Хафиз'),
    'Al-Muqīt': ('der Mächtige', 'Могучий', 'Аль-Мукит'),
    'Al-Ḥasīb': ('der Abrechner', 'Ведущий счёт', 'Аль-Хасиб'),
    'Al-Jalīl': ('der Majestätische', 'Величественный', 'Аль-Джалиль'),
    'Al-Karīm': ('der Freigebige', 'Щедрый', 'Аль-Карим'),
    'Ar-Raqīb': ('der Beobachter', 'Наблюдающий', 'Ар-Ракиб'),
    'Al-Mujīb': ('der Erhörende', 'Отвечающий', 'Аль-Муджиб'),
    'Al-Wāsiʿ': ('der reichlich Gebende', 'Щедро дарующий', 'Аль-Васи'),
    'Al-Ḥakīm': ('der Allweise', 'Мудрый', 'Аль-Хаким'),
    'Al-Wadūd': ('der Liebevolle', 'Любящий', 'Аль-Вадуд'),
    'Al-Majīd': ('der Ruhmvolle', 'Славный', 'Аль-Маджид'),
    'Al-Bāʿith': ('der Auferweckende', 'Воскрешающий', 'Аль-Баис'),
    'Ash-Shahīd': ('der Zeuge', 'Свидетель', 'Аш-Шахид'),
    'Al-Ḥaqq': ('die Wahrheit', 'Истина', 'Аль-Хакк'),
    'Al-Wakīl': ('der Sachwalter', 'Попечитель', 'Аль-Вакиль'),
    'Al-Qawiyy': ('der Starke', 'Сильный', 'Аль-Кавий'),
    'Al-Matīn': ('der Feste', 'Несокрушимый', 'Аль-Матин'),
    'Al-Waliyy': ('der Schutzherr', 'Покровитель', 'Аль-Валий'),
    'Al-Ḥamīd': ('der Lobenswürdige', 'Достохвальный', 'Аль-Хамид'),
    'Al-Muḥṣi': ('der alles Erfassende', 'Исчисляющий', 'Аль-Мухсы'),
    'Al-Mubdiʾ': ('der, Der die Schöpfung beginnt', 'Начинающий творение', 'Аль-Мубди'),
    'Al-Muʿīd': ('der, Der die Schöpfung zurückbringt', 'Возвращающий творение', 'Аль-Муид'),
    'Al-Muḥyi': ('der Lebenspendende', 'Оживляющий', 'Аль-Мухьи'),
    'Al-Mumīt': ('der, Der sterben lässt', 'Умерщвляющий', 'Аль-Мумит'),
    'Al-Ḥayyu': ('der Lebendige', 'Живой', 'Аль-Хайй'),
    'Al-Qayyūm': ('der durch Sich Selbst Bestehende', 'Самосущий', 'Аль-Каййум'),
    'Al-Wājid': ('der ins Dasein Bringende', 'Дающий бытие', 'Аль-Ваджид'),
    'Al-Mājid': ('der Ruhmreiche', 'Достославный', 'Аль-Маджид'),
    'Al-Wāḥid': ('der Eine', 'Единственный', 'Аль-Вахид'),
    'Aṣ-Ṣamad': ('der Gebieter', 'Владыка', 'Ас-Самад'),
    'Al-Qādir': ('der Fähige', 'Способный', 'Аль-Кадир'),
    'Al-Muqtadir': ('der Machtvolle', 'Всевластный', 'Аль-Муктадир'),
    'Al-Muqaddim': ('der Vorausschickende', 'Выдвигающий вперёд', 'Аль-Мукаддим'),
    'Al-Muʾakhkhir': ('der Aufschiebende', 'Отодвигающий', 'Аль-Муаххир'),
    'Al-Awwal': ('der Erste', 'Первый', 'Аль-Авваль'),
    'Al-Ākhir': ('der Letzte', 'Последний', 'Аль-Ахир'),
    'Aẓ-Ẓāhir': ('der Offenbare', 'Явный', 'Аз-Захир'),
    'Al-Bāṭin': ('der Verborgene', 'Скрытый', 'Аль-Батын'),
    'Al-Wāli': ('der Verwalter', 'Правитель', 'Аль-Вали'),
    'Al-Mutaʿāli': ('der Hocherhabene', 'Возвышенный', 'Аль-Мутаали'),
    'Al-Barr': ('der Gütige', 'Всеблагой', 'Аль-Барр'),
    'At-Tawwāb': ('der Reue-Annehmende', 'Принимающий покаяние', 'Ат-Таввааб'),
    'Al-Muntaqim': ('der Vergeltende', 'Карающий', 'Аль-Мунтаким'),
    'Al-ʿAfuww': ('der Allverzeihende', 'Снисходительный', 'Аль-Афувв'),
    'Ar-Raʾūf': ('der Gnädige', 'Сострадательный', 'Ар-Рауф'),
    'Mālikul-Mulk': ('der Herr der Herrschaft', 'Владыка царства', 'Малик-уль-Мульк'),
    'Dhul Jalāli wal Ikrām': ('der Besitzer der Erhabenheit und Ehre', 'Обладатель величия и щедрости', 'Зуль-Джаляли валь-Икрам'),
    'Al-Muqsiṭ': ('der gerecht Handelnde', 'Беспристрастный', 'Аль-Муксит'),
    'Al-Jāmiʿ': ('der Versammelnde', 'Собирающий', 'Аль-Джами'),
    'Al-Ghaniyy': ('der Reiche', 'Богатый', 'Аль-Ганий'),
    'Al-Mughni': ('der Bereichernde', 'Обогащающий', 'Аль-Мугни'),
    'Al-Māniʿ': ('der Verwehrende', 'Препятствующий', 'Аль-Мани'),
    'Aḍ-Ḍār': ('der Schaden Zufügende', 'Причиняющий вред', 'Ад-Дарр'),
    'An-Nāfiʿ': ('der Nutzen Bringende', 'Приносящий пользу', 'Ан-Нафи'),
    'An-Nūr': ('das Licht', 'Свет', 'Ан-Нур'),
    'Al-Hādi': ('der Rechtleitende', 'Наставляющий на прямой путь', 'Аль-Хади'),
    'Al-Badīʿ': ('der Urheber', 'Первосоздатель', 'Аль-Бади'),
    'Al-Bāqi': ('der Bleibende', 'Вечный', 'Аль-Баки'),
    'Al-Wārith': ('der Erbe', 'Наследующий', 'Аль-Варис'),
    'Ar-Rashīd': ('der Wegweiser', 'Указывающий верный путь', 'Ар-Рашид'),
    'Aṣ-Ṣabūr': ('der Geduldige', 'Терпеливый', 'Ас-Сабур'),
}

NAME_HADITH = {
    'Al-Qābiḍ': ('abudawud 3451', 'القابض'),
    'Al-Bāsiṭ': ('abudawud 3451', 'الباسط'),
    'Al-Khāfiḍ': ('muslim 179', 'يخفض'),
    'Al-Muqaddim': ('bukhari 6398', 'المقدم'),
    'Al-Muʾakhkhir': ('bukhari 6398', 'المؤخر'),
    'Al-Māniʿ': ('bukhari 844', 'منعت'),
    'Aṣ-Ṣabūr': ('bukhari 6099', 'اصبر'),
}
HADITH_BY_MEANING = {'Al-Khāfiḍ', 'Al-Māniʿ', 'Aṣ-Ṣabūr'}
BOOKS = {
    'bukhari': ('Sahih al-Bukhari', 'صحيح البخاري'),
    'muslim': ('Sahih Muslim', 'صحيح مسلم'),
    'abudawud': ('Sunan Abi Dawud', 'سنن أبي داود'),
}
# Each as shown: the Arabic from the narrator's companion (the chain before left out) to the last
# words given; the sunnah.com English, checked word for word (in al-Bukhari 844 the Arabic it gives in
# Latin letters left out, its English kept); and the languages HadeethEnc translates it into, by its
# number there: its German and Russian (and for al-Bukhari 6398 its English too, sunnah.com giving
# that one only in Latin letters), each checked to be the same hadith.
HADITH_TEXT = {
    'abudawud 3451': (
        ('عن أنس، قال قال الناس', 'في دم ولا مال'),
        'Narrated Anas ibn Malik: The people said: Messenger of Allah, prices have shot up, so fix prices for us. Thereupon the '
        'Messenger of Allah (ﷺ) said: "Allah is the one Who fixes prices, Who withholds, gives lavishly and provides, and I hope '
        'that when I meet Allah, none of you will have any claim on me for an injustice regarding blood or property."',
        ('8290', ['ru']),
    ),
    'muslim 179': (
        ('عن أبي موسى، قال قام فينا', 'بصره من خلقه'),
        'Abu Musa reported: The Messenger of Allah (ﷺ) was standing amongst us and he told us five things. He said: Verily the '
        'Exalted and Mighty God does not sleep, and it does not befit Him to sleep. He lowers the scale and lifts it. The deeds '
        'in the night are taken up to Him before the deeds of the day, and the deeds of the day before the deeds of the night. '
        'His veil is the light. In the hadith narrated by Abu Bakr (instead of the word "light") it is fire. If he withdraws it '
        '(the veil), the splendour of His countenance would consume His creation so far as His sight reaches.',
        ('65114', ['ru']),
    ),
    'bukhari 6398': (
        ('عن النبي صلى الله عليه وسلم أنه كان يدعو', 'وأنت على كل شيء قدير'),
        None,
        ('5483', ['en', 'de', 'ru']),
    ),
    'bukhari 844': (
        ('عن وراد', 'منك الجد'),
        'Narrated Warrad (the clerk of Al-Mughira bin Shuʿba): Once Al-Mughira dictated to me in a letter addressed to Muawiya '
        'that the Prophet (ﷺ) used to say after every compulsory prayer, "There is no Deity but Allah, Alone, no Partner to '
        'Him. His is the Kingdom and all praise, and Omnipotent is He. O Allah! Nobody can hold back what you gave, nobody can '
        'give what You held back, and no struggler\'s effort can benefit against You."',
        ('65102', ['de', 'ru']),
    ),
    'bukhari 6099': (
        ('عن أبي موسى', 'ويرزقهم'),
        'Narrated Abu Musa: The Prophet (ﷺ) said: None is more patient than Allah against the harmful saying. He hears from the '
        'people they ascribe children to Him, yet He gives them health and (supplies them with) provision.',
        ('8299', ['ru']),
    ),
}

# The words for each name in the English, German and Russian of its verses and hadith, to mark in
# gold as in the Arabic (the lists read verse by verse, as above): German and Russian words with any
# ending, Russian in either case; where a pattern has groups, only they are marked ("weiß … Bescheid").
# A verse's translation is marked only where these find the name as often as the Arabic has it, or
# as often as the Arabic has its word at all, then the same ones ("who begins creation … Allah
# begins creation").
IN_TRANSLATION = {
    'Allāh': (r'(?:I am|He is|I -|\] is) (Allāh)', '(?:Ich bin|Er ist|ist Er|Er,) (Allah)', '(?:Я —|Он —|Он,) (Аллах)'),
    'Ar-Raḥmān': ('Most Merciful|Entirely Merciful', 'Allerbarmer|Allerbanner', 'Всемилостив|Милостив'),
    'Ar-Raḥīm': ('(?<!Most )(?<!Entirely )(?:Especially )?Merciful', '[Bb]armherzig(?!keit)', 'Милующ|Милосерд'),
    'Al-Malik': ('Sovereign|King', 'König', 'Владык|Царь|Царя|Царю'),
    'Al-Quddūs': ('Pure', 'Heilig', 'Пресвят'),
    'As-Salām': ('Perfection', 'Friede', 'Пречист'),
    'Al-Muʾmin': ('Grantor of Security', 'Gewährer der Sicherheit', 'Дарующий безопасность'),
    'Al-Muhaimin': ('Overseer', 'Wächter', 'Хранитель'),
    'Al-ʿAzīz': ('Exalted in Might', 'Allmächtig', 'Могуществен'),
    'Al-Jabbār': ('Compeller', 'Gewalthaber', 'Всесильн'),
    'Al-Mutakabbir': ('Superior', 'Stolze', 'Величествен'),
    'Al-Khāliq': ('Creator', 'Schöpfer', 'Творец|Творца|Творцом'),
    'Al-Bāriʾ': ('Producer', 'Erschaffer', 'Создатель'),
    'Al-Muṣawwir': ('Fashioner', 'Gestalter', 'Придающий облик'),
    'Al-Ghaffār': ('Perpetual Forgiver', 'Allvergebend', 'Всепрощающ|Прощающ'),
    'Al-Qahhār': ('Prevailing', 'Allbezwinger', 'Всеподчиняющ|Всепобеждающ|Всепокоряющ|Одолевающ|Господствующ'),
    'Al-Wahhāb': ('Bestower', 'Schenkend', 'Дарующ'),
    'Ar-Razzāq': ('Provider', 'Versorger', 'Дарующий удел'),
    'Al-Fattāḥ': ('Judge', 'Entscheider', 'Судья'),
    'Al-ʿAlīm': ('Knowing', r'All-?wissend|(weiß|wußte)\b[^.;:!?]*?\b(Bescheid|wohl)|(Bescheid) (weiß)', 'Знающ|Ведающ'),
    'Al-Qābiḍ': ('withholds|withdraw|grip', 'zurückhält|entzieht|Griff', 'удерживает|стягиваем|горсти'),
    'Al-Bāsiṭ': (
        'extends|extended|extend|spreads?|grants abundance',
        'großzügig|ausgestreckt|breitet',
        'увеличивает|расширяет|щедро|распрост|увеличил',
    ),
    'Al-Khāfiḍ': ('lowers', 'senkt', 'опускает'),
    'Ar-Rāfiʿ': (
        'raised?|raises|elevated|erected|Exalted(?= above)',
        r'emporgehoben|emporheben|emporhob|erhöh|(hoben?)\b[^.;:!?]*?\b(empor)\b',
        'возвыс|вознес|вознёс|возвыш|поднял|воздвиг',
    ),
    'Al-Muʿizz': ('honor', 'machst mächtig', 'возвышаешь'),
    'Al-Mudhil': ('humble', 'erniedrigst', 'унижаешь'),
    'As-Samīʿ': ('Hearing|Hearer', 'Allhörend|Gebetserhörer|Erhörer', 'Слышащ|внемлющ'),
    'Al-Baṣīr': ('Seeing|Seer', r'Allsehend|sieht|siehst|sehe\b', 'Видящ|видит'),
    'Al-Ḥakam': ('judge', 'Schiedsrichter', 'судью'),
    'Al-ʿAdl': ('justice', 'Gerechtigkeit', 'справедливост'),
    'Al-Laṭīf': ('Subtle', '[Ff]einfühlig', 'Проницательн|Добр'),
    'Al-Khabīr': ('Aware|Acquainted', 'Allkundig|Kundig|kundig|kennt|Kenner|Kenntnis', 'Сведущ|ведает|ведающ|осведомл'),
    'Al-Ḥalīm': ('Forbearing', 'Nachsichtig', 'Сдержанн'),
    'Al-ʿAẓīm': ('Most Great|Great', 'Allgewaltig', 'Велик'),
    'Al-Ghafūr': ('Forgiving', 'Allvergebend', 'Прощающ'),
    'Ash-Shakūr': ('Appreciative', 'Dank bereit|Dankbar', 'Благодарн|Признательн'),
    'Al-ʿAliyy': ('Most High|High', 'Erhaben', 'Возвышенн|Высочайш|Всевышн'),
    'Al-Kabīr': ('Most Great|Grand', 'Groß', 'Велик'),
    'Al-Ḥafīẓ': ('Guardian', 'Hüter', 'Хранител|Оберегающ'),
    'Al-Muqīt': ('Keeper', 'Fähig', 'наблюдающ'),
    'Al-Ḥasīb': ('Accountant', 'Abrechner', r'ведущ\w* сч[её]т|сч[её]т'),
    'Al-Jalīl': ('Majesty', 'Erhabenheit', 'величия'),
    'Al-Karīm': ('Generous', 'freigebig|edelmütig', 'щедр'),
    'Ar-Raqīb': ('Observer', 'Wächter', 'наблюдающ'),
    'Al-Mujīb': ('responsive', 'erhört', 'отвечающ'),
    'Al-Wāsiʿ': ('all-Encompassing|Encompassing|vast', 'Allumfassend', 'Объемлющ|Всеобъемлющ|безграничн'),
    'Al-Ḥakīm': ('Wise', 'Allweise', 'Мудр(?!ост)'),
    'Al-Wadūd': ('Affectionate', 'Liebevoll', 'Любящ'),
    'Al-Majīd': ('Honorable', 'Ruhmvoll', 'Славн'),
    'Al-Bāʿith': (
        r'resurrect\w*|revive[sd]?|awakened|raised|send',
        'auferweck|erweck|auferstehen',
        'воскрес|пробу[дж]|воскреш|возвед|поднял',
    ),
    'Ash-Shahīd': ('[Ww]itness', 'Zeuge', 'Свидетел(?!ьств)'),
    'Al-Ḥaqq': ('True Reality|Truth|True|Reality', '[Ww]ahr(?!heit)', 'Истин'),
    'Al-Wakīl': ('Disposer|Trustee', 'Sachwalter', 'Попечител|Поручител|Хранител|Покровител'),
    'Al-Qawiyy': ('Powerful', 'Stark', r'Сильн(?:ый|ым|ого|ому)(?!\w)'),
    'Al-Matīn': ('firm', 'Feste', 'Несокрушим'),
    'Al-Waliyy': ('[Aa]lly|[Pp]rotector|Protecting', 'Schutzherr(?!en)', r'Покровител(?:ь|я|ю|ем)(?!\w)'),
    'Al-Ḥamīd': ('Praiseworthy', 'Lobenswürdig', 'Достохвальн'),
    'Al-Muḥṣi': ('enumerated|recorded', 'erfaß', 'исчисл|пересчит|подсчит'),
    'Al-Mubdiʾ': (r'begins|began|originate\w*', 'Anfang|anfangs', 'начинает|начал|впервые'),
    'Al-Muʿīd': (
        r'repeats|repeat|restore\w*|send (?:you|them) back',
        r'wiederhol|zurückbring|wiederkehren|(bringen?)\b[^.;:!?]{0,25}?\b(zurück)',
        'повторяет|воссозда|возвратит|вернёт|вернет|вернём',
    ),
    'Al-Muḥyi': ('Giver of Life|give life', '(lebendig) mach', 'Оживляющ|оживит'),
    'Al-Mumīt': (r'causes? (?:\w+ )?death|(?:causes?|caused) (?:\w+ )?(?:to )?die|lifeless', 'sterben', 'умерщвля|умертв'),
    'Al-Ḥayyu': ('Ever-Living', 'Lebendig', 'Живой|Живого|Живому|Живым'),
    'Al-Qayyūm': ('Self-Sustaining|Sustainer', 'Beständig', r'Поддерживающ\w* всё сущее|Вседержител'),
    'Al-Wājid': ('found|find', 'fand|gefunden|finden', 'нашёл|нашли|найд'),
    'Al-Mājid': ('Honorable', 'Ruhmvoll', 'Славн'),
    'Al-Wāḥid': ('One|one', 'Einzig|Eine|einzig', 'Единствен|Един'),
    'Aṣ-Ṣamad': ('Eternal Refuge', 'Überlegene', 'Самодостаточн'),
    'Al-Qādir': ('[Aa]ble', 'Macht', 'способен|властен'),
    'Al-Muqtadir': ('Perfect in Ability|Ability', '[Aa]llmächtig|völlig die Macht', 'Всесильн|Всевластн'),
    'Al-Muqaddim': ('presented', 'vorausgeschickt', 'направил'),
    'Al-Muʾakhkhir': (
        r'delay\w*|defer\w*|reprieve\w*|postponed?|hold back',
        r'zurückstell|zurückzustell|zurückgestellt|aufschieb|Aufschub|(stell\w*)\b[^.;:!?]{0,40}?\b(zurück)',
        'отсроч|отдал|отклад',
    ),
    'Al-Awwal': ('First', 'Erste', 'Первый'),
    'Al-Ākhir': ('Last', 'Letzte', 'Последний'),
    'Aẓ-Ẓāhir': ('Ascendant', 'Offenbare', 'Явный'),
    'Al-Bāṭin': ('Intimate', 'Verborgene', 'Скрытый'),
    'Al-Wāli': ('patron', 'Schutzherrn', 'покровителя'),
    'Al-Mutaʿāli': ('Exalted', 'hoch Erhabene', 'Возвышенный'),
    'Al-Barr': ('Beneficent', 'Gütige', 'Всеблагой'),
    'At-Tawwāb': (
        'Accepting of [Rr]epentance|Accepting',
        'Reue-Annehmend|Reue [Aa]nnehmend',
        r'Принимающ\w* покаяни\w*|Принимающ',
    ),
    'Al-Muntaqim': ('[Rr]etribution', 'Vergeltung', 'отомсти|возмезди|мщени|покарает'),
    'Al-ʿAfuww': ('Pardoning', 'Allverzeihend', 'Снисходительн|извиняющ'),
    'Ar-Raʾūf': ('Kind', 'Gnädig|Gütig', 'Сострадател'),
    'Mālikul-Mulk': ('Owner of Sovereignty', 'Herr der Herrschaft', 'Владыка царства'),
    'Dhul Jalāli wal Ikrām': (
        'Owner of Majesty and Honor',
        'Besitzer der Erhabenheit und Ehre',
        r'Обладател\w* величия и щедрости',
    ),
    'Al-Muqsiṭ': ('justice', 'Gerechtigkeit|gerecht', 'справедлив'),
    'Al-Jāmiʿ': ('gather', 'versammeln', 'соберёшь|соберёт'),
    'Al-Ghaniyy': ('[Ff]ree (?:of|from) need', '[Uu]nbedürftig', 'Богат|не нужда'),
    'Al-Mughni': (r'enrich\w*|self-sufficient', 'reich|bereicher', 'обога[тщ]'),
    'Al-Māniʿ': ('withhold', 'vorenthältst', 'препятств'),
    'Aḍ-Ḍār': ('harm|adversity|hardship', 'Unheil|Schaden|schaden|Leid', 'вред|бедстви|бедами|бедам|беды|беда|зло'),
    'An-Nāfiʿ': ('benefit', 'Nutzen|nützen', 'польз'),
    'An-Nūr': ('the (Light) of the heavens', 'das (Licht) der Himmel', '(Свет) небес'),
    'Al-Hādi': ('Guide|guide', 'leitet|Führer', 'наставляет|наставляющ'),
    'Al-Badīʿ': ('Originator', 'Schöpfer', 'Первосоздател'),
    'Al-Bāqi': ('more enduring|remain', 'be ständiger|bleiben', 'долговечнее|пребудет'),
    'Al-Wārith': (r'inherit\w*|heritage|Inheritor', 'erb|Erbe', 'наслед|унаслед'),
    'Ar-Rashīd': ('right course|guidance|guide', 'rechten|Besonnenheit', 'наставит|прям'),
    'Aṣ-Ṣabūr': ('more patient', 'geduldiger', 'терпелив'),
}
# Verses and hadith whose translation has its own word for the name, marked as found.
IN_THIS_TRANSLATION = {
    ('Ar-Raḥīm', '12:98'): (None, None, 'Милостив'),
    ('Ar-Raḥīm', '26:217'): (None, None, 'Всемилостив'),
    ('Al-ʿAlīm', '60:10'): (None, 'Allwissend', None),
    ('Al-ʿAlīm', '35:38'): (None, None, 'Он — (знающий)'),
    ('Al-ʿAlīm', '67:13'): (None, None, 'знает'),
    ('Al-Qābiḍ', '2:245'): (None, 'hält zurück', None),
    ('Al-Qābiḍ', '25:46'): ('hold|grasp', r'ziehen|ein(?=\.)', 'стягиваем'),
    ('Al-Qābiḍ', '39:67'): (None, 'Seiner (Hand)', 'длани'),
    ('Al-Bāsiṭ', '2:245'): (None, 'gewährt', None),
    ('Ar-Rāfiʿ', '13:2'): (None, 'emporgehoben', 'воздвиг'),
    ('Ar-Rāfiʿ', '40:15'): (None, '(hohen) Rangstufen', None),
    ('Ar-Rāfiʿ', '2:253'): (None, None, 'Он (возвысил)'),
    ('Ar-Rāfiʿ', '3:55'): (None, None, 'вознесу'),
    ('As-Samīʿ', '58:1'): (None, 'Allhörend', None),
    ('Al-Baṣīr', '84:15'): (None, None, 'видел'),
    ('Al-ʿAliyy', '4:34'): ('Exalted', None, None),
    ('Al-Ḥakīm', '8:49'): (None, 'Allwissend', None),
    ('Al-Ḥaqq', '6:62'): ('true', None, None),
    ('Al-Ḥaqq', '10:32'): (None, None, 'Истинный'),
    ('Al-Wakīl', '12:66'): ('Entrusted', None, None),
    ('Al-Wakīl', '28:28'): ('Witness', None, None),
    ('Al-Mumīt', '2:259'): (None, '(tot) sein', None),
    ('Al-Muḥṣi', '36:12'): ('enumerated', None, None),
    ('Al-Wāḥid', '37:4'): (None, None, 'один'),
    ('Al-Wāḥid', '38:5'): (None, None, 'одного'),
    ('Al-Qādir', '46:33'): (None, r'(?<=\(auch\) die )Macht', None),
    ('Aḍ-Ḍār', '7:188'): ('benefit or (harm)', None, None),
    ('Ar-Rashīd', '18:10'): (None, None, 'верный путь'),
    ('Ar-Rashīd', '18:17'): (None, None, 'наставника'),
    ('Ar-Rashīd', '21:51'): ('sound judgement', None, 'руководство'),
    ('Al-Qābiḍ', 'abudawud 3451'): ('withholds', None, 'Удерживающ'),
    ('Al-Bāsiṭ', 'abudawud 3451'): ('gives lavishly', None, 'Простирающ'),
    ('Al-Khāfiḍ', 'muslim 179'): ('lowers', None, 'понижает'),
    ('Al-Muqaddim', 'bukhari 6398'): ('Advancer', 'vorausschickt', 'Выдвигающий вперёд'),
    ('Al-Muʾakhkhir', 'bukhari 6398'): ('Delayer', 'Zurückhält', 'Отодвигающ'),
    ('Al-Māniʿ', 'bukhari 844'): ('held back', 'zurückhältst', 'лишил'),
    ('Aṣ-Ṣabūr', 'bukhari 6099'): ('more patient', None, 'более терпеливого'),
    ('Al-ʿAlīm', '4:70'): ('Knower', None, None),
    ('Ar-Rāfiʿ', '4:158'): (None, 'erhoben', None),
    ('Al-Khabīr', '6:73'): (None, 'Allkundig', None),
    ('Al-Ghafūr', '34:15'): ('forgiving', None, None),
    ('Ash-Shahīd', '4:166'): ('(?<=as )Witness', None, None),
    ('Ash-Shahīd', '13:43'): ('(?<=as )Witness', None, None),
    ('Al-Ḥaqq', '22:6'): (None, 'Wahrheit', None),
    ('Al-Ḥaqq', '22:62'): (None, 'Wahrheit', None),
    ('Al-Ḥaqq', '31:30'): (None, 'Wahrheit', None),
    ('Al-Waliyy', '6:14'): (None, 'Schutzherren', None),
    ('Al-Ḥamīd', '31:12'): (None, None, 'славный'),
    ('Al-Muḥṣi', '19:94'): (None, None, 'исчислил'),
    ('Al-Muʿīd', '20:21'): ('return', None, None),
    ('Al-Muʿīd', '20:55'): ('return', None, None),
    ('Al-Muʿīd', '71:18'): ('return', None, None),
    ('Al-Muḥyi', '30:50'): (None, '(?<=Toten wieder )lebendig macht', None),
    ('Al-Mumīt', '2:28'): ('cause you to die', None, None),
    ('Al-Wāḥid', '5:73'): (None, 'Einen Einzigen', None),
    ('Al-Wāḥid', '14:48'): (None, 'Einen', None),
    ('Al-Ghaniyy', '64:6'): (None, None, 'богатый'),
}


def text(edition):
    with urllib.request.urlopen(HADITH.format(edition)) as r:
        return json.load(r)['hadiths'][0]['text']


def bare(word):
    """[word] without its vowel marks: to find words whatever order the marks are stored in."""
    return re.sub('[\u064b-\u0652\u0670]', '', word)


def arabic_names():
    words = re.sub('[\u200e\u200f]', '', text('ara-tirmidhi')).split()
    # The names follow "هو الله الذي لا إله إلا هو", up to the closing quote.
    opening = [bare(w) for w in 'هو الله الذي لا إله إلا هو'.split()]
    at = next(i for i in range(len(words)) if [bare(w) for w in words[i:i + 7]] == opening)
    allah = words[at + 1]  # "He is Allah": the first of the 99 in this narration
    words = words[at + 7:words.index('"', at)]
    names, i = [allah], 0
    while i < len(words):
        n = {'مالك': 2, 'ذو': 3}.get(bare(words[i]), 1)  # Malik al-Mulk, Dhul-Jalali wal-Ikram
        names.append(' '.join(words[i:i + n]))
        i += n
    return names


def english_names():
    """The transliteration and the short meaning of each name, as the English edition gives them:
    "the Wise (Al-Ḥakīm)". It writes ʿayn as ` and hamza as ’."""
    t = text('eng-tirmidhi')
    opening = 'He is Allah, '
    t = t[t.index(opening) + len(opening):t.rindex('.')]
    out, meaning = [], ''
    for i, part in enumerate(re.split(r'\(([^()]+)\)', t)):
        if i % 2 and part[0].isupper():  # a name, after its meaning
            out.append((part.replace('`', 'ʿ').replace('’', 'ʾ'), meaning.strip(' ,')))
            meaning = ''
        else:  # the meaning, or a note in it: "the Most Merciful (to the creation)"
            meaning += f'({part})' if i % 2 else part
    allah, *rest = out
    return [('Allāh', allah[1])] + rest


def fetch(url, name):
    CACHE.mkdir(exist_ok=True)
    path = CACHE / name
    if not path.exists():
        req = urllib.request.Request(url, headers={'User-Agent': 'curl/8.5.0'})
        with urllib.request.urlopen(req, timeout=120) as r:
            path.write_bytes(r.read())
    return json.loads(path.read_text(encoding='utf-8'))


def plain(word):
    """[word] without its marks and with one kind of alef: to find the name in it."""
    word = re.sub(r'[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640\s]', '', word)  # and pause marks
    return re.sub('[أإآٱ]', 'ا', word)


# How each name is written in the verses, without al- and marks; with wa-/fa-, bi-/li-/ka- before it
# and the alif of -an after it. Two names are more than one word.
STEMS = {
    'Ar-Raḥmān': 'رحمن', 'Ar-Raḥīm': 'رحيم', 'Al-Malik': 'ملك', 'Al-Quddūs': 'قدوس', 'As-Salām': 'سلام',
    'Al-Muʾmin': 'مؤمن', 'Al-Muhaimin': 'مهيمن', 'Al-ʿAzīz': 'عزيز', 'Al-Jabbār': 'جبار', 'Al-Mutakabbir': 'متكبر',
    'Al-Khāliq': 'خالق', 'Al-Bāriʾ': 'بارئ', 'Al-Muṣawwir': 'مصور', 'Al-Ghaffār': 'غفار', 'Al-Qahhār': 'قهار',
    'Al-Wahhāb': 'وهاب', 'Ar-Razzāq': 'رزاق', 'Al-Fattāḥ': 'فتاح', 'Al-ʿAlīm': 'عليم', 'As-Samīʿ': 'سميع',
    'Al-Baṣīr': 'بصير', 'Al-Ḥakam': 'حكم', 'Al-Laṭīf': 'لطيف', 'Al-Khabīr': 'خبير', 'Al-Ḥalīm': 'حليم',
    'Al-ʿAẓīm': 'عظيم', 'Al-Ghafūr': 'غفور', 'Ash-Shakūr': 'شكور', 'Al-ʿAliyy': 'علي', 'Al-Kabīr': 'كبير',
    'Al-Ḥafīẓ': 'حفيظ', 'Al-Muqīt': 'مقيت', 'Al-Ḥasīb': 'حسيب', 'Al-Karīm': 'كريم', 'Ar-Raqīb': 'رقيب',
    'Al-Mujīb': 'مجيب', 'Al-Wāsiʿ': 'واسع', 'Al-Ḥakīm': 'حكيم', 'Al-Wadūd': 'ودود', 'Al-Majīd': 'مجيد',
    'Ash-Shahīd': 'شهيد', 'Al-Ḥaqq': 'حق', 'Al-Wakīl': 'وكيل', 'Al-Qawiyy': 'قوي', 'Al-Matīn': 'متين',
    'Al-Waliyy': 'ولي', 'Al-Ḥamīd': 'حميد', 'Al-Muḥyi': 'محيي', 'Al-Ḥayyu': 'حي', 'Al-Qayyūm': 'قيوم',
    'Al-Wāḥid': 'واحد', 'Aṣ-Ṣamad': 'صمد', 'Al-Qādir': 'قادر', 'Al-Muqtadir': 'مقتدر', 'Al-Awwal': 'اول',
    'Al-Ākhir': 'اخر', 'Aẓ-Ẓāhir': 'ظاهر', 'Al-Bāṭin': 'باطن', 'Al-Mutaʿāli': 'متعال', 'Al-Barr': 'بر',
    'At-Tawwāb': 'تواب', 'Al-ʿAfuww': 'عفو', 'Ar-Raʾūf': 'رءوف', 'Al-Jāmiʿ': 'جامع', 'Al-Ghaniyy': 'غني',
    'An-Nūr': 'نور', 'Al-Hādi': 'هادي?', 'Al-Badīʿ': 'بديع',
}
PHRASES = {'Allāh': ['الله'], 'Mālikul-Mulk': ['مالك', 'الملك'], 'Dhul Jalāli wal Ikrām': ['ذو|ذي', 'الجلال', 'والاكرام']}
# Who the name is said of, in the words just before it: to mark the name, not the same word in
# another sense in that verse ("the Lord, the Truth; and what is beyond the truth").
OF_ALLAH = re.compile(r'^(و|ف)?(ب|ل)?(الله|لله|هو|انا|ربك|ربي|ربنا|ربكم|ربه|ربهم|انه|انك|اني|انني|ان)$')

# Where the rule above marks the wrong one: in 5:117 Jesus says "I was a witness over them" first,
# then "You are, over all things, Witness".
MARK = {('Ash-Shahīd', '5:117'): [28]}


def name_words(name, words, every=False):
    """Where [name] is in a verse's [words] (plain): the indexes to mark (with [every], wherever the
    word is)."""
    if name in PHRASES:
        parts = PHRASES[name]
        hits = [i + j for i in range(len(words)) if all(re.fullmatch(p, w) for p, w in zip(parts, words[i:]))
                and len(words) - i >= len(parts) for j in range(len(parts))]
        if name == 'Allāh':  # "I am Allah", "He is Allah"
            hits = [i for i in hits if i and words[i - 1] in ('انا', 'هو', 'وهو')]
        return hits
    form = re.compile(rf'(و|ف)?(ب|ك|ل)?(ال|ل)?{STEMS[name]}(ا)?')
    hits = [i for i, w in enumerate(words) if form.fullmatch(w)]
    if name == 'Ar-Raḥmān':  # always with al-, as a name ("rahimna" is a verb)
        hits = [i for i in hits if 'ل' in words[i][:4]]
    if every:
        return hits
    near = 1 if name == 'Al-Ḥaqq' else 3  # "Allah will pay them their due [haqq] … Allah is the Truth"
    said = [i for i in hits if any(OF_ALLAH.match(w) for w in words[max(0, i - near):i])
            or any(j in hits for j in (i - 1, i + 1)) or any(n != name and n in STEMS and re.fullmatch(
                rf'(و|ف)?(ال)?{STEMS[n]}(ا)?', w) for n in STEMS for w in words[max(0, i - 1):i + 2] if w != words[i])]
    return said or hits


def in_translation(name, key, at, texts, every=None):
    """Where [name] is in the translations [texts] ({'en': …, 'de': …}) of the verse or hadith [key],
    the name at the words [at] of its Arabic ([every]: wherever the Arabic has its word):
    {'en': [start, end, …]} in UTF-16 code units, as Dart counts."""
    starts = [w for j, w in enumerate(at) if j == 0 or at[j - 1] != w - 1]
    every = [w for j, w in enumerate(every or []) if j == 0 or every[j - 1] != w - 1]
    out = {}
    for n, lang in enumerate(('en', 'de', 'ru')):
        text = texts.get(lang)
        if not text:
            continue
        own = IN_THIS_TRANSLATION.get((name, key), (None,) * 3)[n]
        ending = r'\b' if lang == 'en' else r'\w*'
        found = re.compile(rf'\b(?:{own or IN_TRANSLATION[name][n]}){ending}', re.I if lang == 'ru' else 0)
        hits = [[m.span(g) for g in range(1, found.groups + 1) if m.group(g)] or [m.span()] for m in found.finditer(text)]
        if not own and len(hits) != len(starts):
            assert len(hits) == len(every) and set(starts) <= set(every), (name, key, lang, len(hits), len(starts))
            hits = [hits[every.index(w)] for w in starts]
        assert hits, (name, key, lang)
        out[lang] = [len(text[:i].encode('utf-16-le')) // 2 for spans in hits for span in spans for i in span]
    return out


def flat(text):
    """Arabic letters only, one kind of alef: to tell two texts of one hadith are the same."""
    return re.sub(r'[^\u0621-\u064A]', '', letters(text))


def hadiths():
    """The hadith of NAME_HADITH as shown: {'bukhari 6099': {'ar', 'en', 'ru'?, 'ruHid'?, …, 'grade'?}}."""
    out = {}
    for book in BOOKS:
        ar, en = {}, {}
        for h in fetch(SUNNAH.format(f'ara-{book}'), f'ara-{book}.json')['hadiths']:
            ar.setdefault(str(h.get('arabicnumber', h['hadithnumber'])).split('.')[0], h)  # Muslim: 179 is 179a
        for h in fetch(SUNNAH.format(f'eng-{book}'), f'eng-{book}.json')['hadiths']:
            en.setdefault(str(h.get('arabicnumber', h['hadithnumber'])).split('.')[0], h['text'])
        for id, ((first, last), english, (hid, languages)) in HADITH_TEXT.items():
            if id.split()[0] != book:
                continue
            n = id.split()[1]
            text = re.sub(r' ([.،])', r'\1', excerpt(ar[n]['text'], first, last))
            out[id] = {'ar': text}
            if english:
                assert in_order(norm_en(english), norm_en(en[n])), f'{id}: English differs from sunnah.com'
                out[id]['en'] = english
            # HadeethEnc: the same hadith (its Arabic has these words too), and its translations.
            henc = flat(fetch(HADEETHENC.format('ar', hid), f'hadeethenc-{hid}-ar.json')['hadeeth'])
            assert flat(first.split()[-1]) in henc and flat(last) in henc, (id, hid)
            for lang in languages:
                t = fetch(HADEETHENC.format(lang, hid), f'hadeethenc-{hid}-{lang}.json')['hadeeth']
                t = re.sub(r'\s*\[(Бухари|Муслим)\]', '', t)  # its own note of the source, at the end
                t = re.sub(r' /Ля иляха[^/]*/', '', t)  # the Arabic in Cyrillic letters, as in 844's English
                out[id][lang], out[id][f'{lang}Hid'] = ' '.join(t.split()), hid
            assert 'en' in out[id], id
            grades = {g['name']: g['grade'] for g in ar[n]['grades']}
            if book == 'abudawud':
                assert grades.get('Al-Albani') == 'Sahih', (id, grades)
                out[id]['grade'] = ['Sahih (al-Albani)', 'صححه الألباني']
    assert set(out) == set(HADITH_TEXT) == {h for h, _ in NAME_HADITH.values()}
    return out


def translations(surahs):
    """German and Russian of every verse of [surahs] from QuranEnc, its footnote marks left out:
    {'2:245': {'de', 'ru'}}."""
    out = {}
    for lang, key in [('de', 'german_bubenheim'), ('ru', 'russian_rwwad')]:
        for s in surahs:
            for v in fetch(QURANENC.format(key, s), f'quranenc-{key}-{s}.json')['result']:
                text = re.sub(r'\[\d+\]', '', v['translation'])
                out.setdefault(f"{v['sura']}:{v['aya']}", {})[lang] = ' '.join(text.split())
    return out


def quran():
    """Every verse: its Uthmani words (as the verse cards show them) and their plain forms, and its
    English."""
    verses = {}
    for n in range(1, 115):
        for v in fetch(QURAN.format(n), f'names-chapter-{n}.json')['verses']:
            ws = [w for w in v['words'] if w['char_type_name'] == 'word']
            shown = [w['text_uthmani'].strip(' ' + PAUSES).strip() for w in ws]
            english = re.sub(r'<sup[^>]*>.*?</sup>', '', v['translations'][0]['text'])
            verses[v['verse_key']] = (shown, [plain(w['text_imlaei']) for w in ws], re.sub('<[^>]+>', '', english))
    return verses


def main():
    ar, en = arabic_names(), english_names()
    assert len(ar) == 99 and len(en) == 99, (len(ar), len(en))
    assert [n for n, _ in en] == list(VERSES), 'VERSES must follow the order of the names'
    verses, chapters = quran(), {c['id']: c for c in fetch(CHAPTERS, 'names-chapters.json')['chapters']}
    assert all(not VERSES[n] for n in MEANING), 'a name the Quran has, by its meaning'
    used, names, by_meaning = {}, [], []
    hadith_texts, name_hadith, hadith_by_meaning = hadiths(), {}, []
    for i, (name, keys) in enumerate(VERSES.items()):
        refs = []
        for key in keys.split():
            shown, plain_words, english = verses[key]
            at = MARK.get((name, key)) or name_words(name, plain_words)
            assert at, f'{name} is not in {key}'
            assert set(at) <= set(name_words(name, plain_words, every=True)), (name, key)
            refs.append([key, at])
            used[key] = (shown, english)
        if name in MEANING:
            root, items = MEANING[name]
            by_meaning.append(i)
            for item in items.split():
                surah, ayah, marked = item.split(':')
                key, at = f'{surah}:{ayah}', [int(w) - 1 for w in marked.split(',')]
                shown, plain_words, english = verses[key]
                assert all(re.search(root, plain_words[w]) for w in at), (name, item, [plain_words[w] for w in at])
                refs.append([key, at])
                used[key] = (shown, english)
            assert [k for k, _ in refs] == sorted({k for k, _ in refs}, key=lambda k: [int(x) for x in k.split(':')]), name
        names.append(refs)
        if name in NAME_HADITH:
            id, word = NAME_HADITH[name]
            words = hadith_texts[id]['ar'].split(' ')
            at = [w for w, x in enumerate(words) if re.fullmatch(f'(و|ف)?{word}', re.sub('[،,.؛:]', '', plain(x)))]
            assert len(at) == 1, (name, id, at)
            name_hadith[i] = [[id, at]]
            if name in HADITH_BY_MEANING:
                hadith_by_meaning.append(i)
    surahs = sorted({int(k.split(':')[0]) for k in used})
    translated = translations(surahs)
    for name, refs in zip(VERSES, names):  # each with where the name is in its translations
        for ref in refs:
            key, at = ref
            words = verses[key][1]
            every = ([w for w, x in enumerate(words) if re.search(MEANING[name][0], x)] if name in MEANING
                     else name_words(name, words, every=True))
            ref.append(in_translation(name, key, at, {'en': used[key][1], **translated[key]}, every))
    for i, refs in name_hadith.items():
        for ref in refs:
            ref.append(in_translation(list(VERSES)[i], *ref, hadith_texts[ref[0]]))
    JSON.write_text(json.dumps({
        'surahs': {s: [chapters[s]['name_simple'], chapters[s]['name_arabic']] for s in surahs},
        'verses': {k: {'ar': ' '.join(shown), 'en': english, **translated[k]} for k, (shown, english) in used.items()},
        'names': names,
        'byMeaning': by_meaning,
        'books': BOOKS,
        'hadiths': hadith_texts,
        'hadith': name_hadith,
        'hadithByMeaning': hadith_by_meaning,
    }, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    assert list(IN_GERMAN_RUSSIAN) == [e for e, _ in en], 'IN_GERMAN_RUSSIAN must follow the order of the names'
    rows = '\n'.join(
        f"  (arabic: '{a}', latin: '{e}', meaning: {dart_string(m)}, german: {dart_string(IN_GERMAN_RUSSIAN[e][0])}, "
        f"russian: {dart_string(IN_GERMAN_RUSSIAN[e][1])}, cyrillic: {dart_string(IN_GERMAN_RUSSIAN[e][2])}),"
        for a, (e, m) in zip(ar, en)
    )
    OUT.write_text(
        '// Generated by tool/build_names.py: do not edit by hand.\n'
        '//\n'
        "// The 99 names of Allah in the order of Jami' at-Tirmidhi 3507: the Arabic of the hadith, and the\n"
        '// transliteration and short meaning of each from its published English translation (Darussalam, as\n'
        '// on sunnah.com). Its text: "He is Allah, there is no god but Him", then 98 names: Allah is the first\n'
        "// of the 99. (Other printings add al-Ahad after al-Wahid and count from ar-Rahman.) That Allah has\n"
        "// 99 names is in al-Bukhari 2736 and Muslim 2677; this list of them is at-Tirmidhi's, graded weak\n"
        '// by al-Albani and others, and the one most books follow. The verses of each name are in\n'
        '// assets/content/names.json.\n'
        '\n'
        '/// One of the 99 names: the Arabic, how it is written in Latin letters, what it means in English\n'
        "/// (the hadith's translation), German and Russian (Nūr's, from it), and how Russian books write it.\n"
        'typedef Name99 = ({String arabic, String latin, String meaning, String german, String russian, String cyrillic});\n'
        '\n'
        '/// The 99 names.\n'
        'const names99 = <Name99>[\n'
        f'{rows}\n'
        '];\n'
        '\n'
        '/// A name as a reader of [language] sees it.\n'
        'extension NameIn on Name99 {\n'
        '  /// In Latin letters, in Cyrillic for Russian.\n'
        "  String latinIn(String language) => language == 'ru' ? cyrillic : latin;\n"
        '\n'
        '  /// What it means, its first letter capital: "The Most Merciful (to the creation)".\n'
        '  String meaningIn(String language) {\n'
        "    final m = switch (language) {'de' => german, 'ru' => russian, _ => meaning};\n"
        '    return m[0].toUpperCase() + m.substring(1);\n'
        '  }\n'
        '}\n'
        '\n'
        '/// Where the list and its order come from.\n'
        "final namesSource = Uri.parse('https://sunnah.com/tirmidhi:3507');\n",
        encoding='utf-8',
    )
    print(f'{OUT}: {len(ar)} names, {ar[0]} … {ar[-1]}')
    print(f'{JSON}: {len(used)} verses, {sum(map(len, names))} for {sum(1 for n in names if n)} names '
          f'({len(by_meaning)} by their meaning), {len(name_hadith)} with a hadith, '
          f'{JSON.stat().st_size // 1024} KB')


def dart_string(s):
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"


if __name__ == '__main__':
    main()
