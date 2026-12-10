// Small helpers shared by the verses: clean Arabic text, and a daily rotation that turns over with
// the Islamic day. Pure Dart.

/// The end-of-ayah marks in Uthmani text, "﴿٣٩﴾", with any space before them.
final RegExp _verseMarker = RegExp(r'\s*\u{FD3F}[٠-٩]+\u{FD3E}', unicode: true);

/// [arabic] without its ayah-number marks, for showing a verse on its own.
String withoutVerseMarkers(String arabic) => arabic.replaceAll(_verseMarker, '').trim();

/// The day [now] belongs to when days turn over at [maghrib] instead of midnight.
DateTime islamicDayOf(DateTime now, DateTime? maghrib) {
  final d = maghrib != null && now.isBefore(maghrib) ? now.subtract(const Duration(days: 1)) : now;
  return DateTime(d.year, d.month, d.day);
}

/// Counts days from 1 January 2026, turning over at [maghrib]: the same pick for a whole Islamic day.
int dailyRotationIndex(DateTime now, DateTime? maghrib) {
  final d = islamicDayOf(now, maghrib);
  return DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2026)).inDays;
}
