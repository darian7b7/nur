// Small helpers shared by the verses: clean Arabic text, and a daily rotation that turns over with
// the Islamic day. Pure Dart.

/// The end-of-ayah marks in Uthmani text, "﴿٣٩﴾", with any space before them.
final RegExp _verseMarker = RegExp(r'\s*\u{FD3F}[٠-٩]+\u{FD3E}', unicode: true);

/// [arabic] without its ayah-number marks, for showing a verse on its own.
String withoutVerseMarkers(String arabic) => arabic.replaceAll(_verseMarker, '').trim();

/// The day [now] belongs to when days turn over at [maghrib] instead of midnight.
DateTime islamicDayOf(DateTime now, DateTime? maghrib) {
  // The day before by the calendar, not 24 hours back (a day with a clock change is 23 or 25 hours).
  return DateTime(now.year, now.month, now.day - (maghrib != null && now.isBefore(maghrib) ? 1 : 0));
}

/// Counts days from 1 January 2026, turning over at [maghrib]: the same pick for a whole Islamic day.
int dailyRotationIndex(DateTime now, DateTime? maghrib) {
  final d = islamicDayOf(now, maghrib);
  return DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2026)).inDays;
}
