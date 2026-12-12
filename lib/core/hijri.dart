// Today's Hijri date from the calculated (civil, tabular) Islamic calendar. Pure Dart.

const _monthsEn = [
  'Muharram',
  'Safar',
  "Rabi' al-awwal",
  "Rabi' al-thani",
  'Jumada al-awwal',
  'Jumada al-thani',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhu al-Qi'dah",
  'Dhu al-Hijjah',
];

const _monthsAr = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

// German and Russian as they are usually written there (German without the long-vowel marks).
const _monthsDe = [
  'Muharram',
  'Safar',
  "Rabi' al-awwal",
  "Rabi' ath-thani",
  'Dschumada l-ula',
  'Dschumada th-thaniya',
  'Radschab',
  "Scha'ban",
  'Ramadan',
  'Schawwal',
  "Dhu l-qa'da",
  'Dhu l-hiddscha',
];

const _monthsRu = [
  'Мухаррам',
  'Сафар',
  'Раби аль-авваль',
  'Раби ас-сани',
  'Джумада аль-уля',
  'Джумада ас-сани',
  'Раджаб',
  'Шаабан',
  'Рамадан',
  'Шавваль',
  'Зуль-када',
  'Зуль-хиджа',
];

const _months = {'ar': _monthsAr, 'de': _monthsDe, 'ru': _monthsRu};

/// The month's name (1 to 12) in [language]: Arabic, German, Russian, else English (transliterated).
String hijriMonthName(int month, String language) => (_months[language] ?? _monthsEn)[month - 1];

/// The civil Hijri date of [date]'s day: the Julian day number, then the 30-year cycle.
({int day, int month, int year}) hijriDate(DateTime date) {
  final a = (14 - date.month) ~/ 12;
  final y = date.year + 4800 - a;
  final m = date.month + 12 * a - 3;
  final jd = date.day + (153 * m + 2) ~/ 5 + 365 * y + y ~/ 4 - y ~/ 100 + y ~/ 400 - 32045;

  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) + (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
  final month = (24 * l) ~/ 709;
  return (day: l - (709 * month) ~/ 24, month: month, year: 30 * n + j - 30);
}
