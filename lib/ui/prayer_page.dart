// The prayer times: today's Hijri date; today's times, each a tap from moving it a few minutes to match
// the mosque, and from the Sunnah (sitting after Fajr, Ḍuḥā, the angels at Fajr and Asr); how they are worked out
// (the method, the one for the area unless another is chosen), each choice shown with the times it
// gives; and Asr by either shadow, with its time. Opened from Settings and the prayer widget.

import 'package:flutter/material.dart';

import '../clock.dart';
import '../core/hijri.dart';
import '../core/sun_times.dart';
import '../l10n/app_localizations.dart';
import '../store.dart';
import 'location_access.dart';
import 'theme.dart';
import 'words.dart';

void openPrayerTimes(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrayerPage()));

/// The method's name in the reader's language.
String prayerMethodName(L l, String id) => switch (id) {
  'isna' => l.prayerMethodIsna,
  'egypt' => l.prayerMethodEgypt,
  'makkah' => l.prayerMethodMakkah,
  'karachi' => l.prayerMethodKarachi,
  'turkey' => l.prayerMethodTurkey,
  'dubai' => l.prayerMethodDubai,
  'qatar' => l.prayerMethodQatar,
  'kuwait' => l.prayerMethodKuwait,
  'seasia' => l.prayerMethodSeasia,
  _ => l.prayerMethodMwl,
};

/// "+3 min", "−2 min": how far a time is moved (the number kept left to right, also in Arabic).
String movedBy(L l, int minutes) {
  final sign = minutes > 0 ? '+' : (minutes < 0 ? '−' : '');
  return l.prayerMinutes('\u2066$sign${minutes.abs()}\u2069');
}

class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});

  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  /// The prayer (0 Fajr … 4 Isha) whose minutes are open.
  int? _moving;

  static const _muted = TextStyle(color: creamMuted, fontSize: 13, height: 1.4);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    final now = Clock.now();
    final t = store.todaySunTimes;

    final Widget body;
    if (t == null) {
      body = Glass(progress: 0, child: LocationAccess(explanation: l.prayerTimesNote));
    } else {
      final moved = store.prayerAdjust;
      // The five and sunrise; sunrise (the end of Fajr) is not moved.
      final rows = [
        (l.prayerFajr, t.fajr, 0),
        (l.prayerSunrise, t.sunrise, null),
        (now.weekday == DateTime.friday ? l.prayerJumuah : l.prayerDhuhr, t.dhuhr, 1),
        (l.prayerAsr, t.asr, 2),
        (l.prayerMaghrib, t.maghrib, 3),
        (l.prayerIsha, t.isha, 4),
      ];
      final area = store.prayerMethodId == null;
      final hijri = hijriDate(now);
      const note = TextStyle(color: creamMuted, fontSize: 12, height: 1.4);
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Today in the (calculated) Islamic calendar.
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${hijri.day} ${hijriMonthName(hijri.month, context.lang)} ${hijri.year}',
                  style: const TextStyle(color: cream, fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(l.hijriNote, style: note),
              ],
            ),
          ),
          SheetCard(
            child: Column(
              children: [
                for (final (name, at, i) in rows) ...[
                  _TimeRow(
                    name: name,
                    at: at,
                    moved: i == null ? 0 : moved[i],
                    open: i != null && _moving == i,
                    onTap: i == null ? null : () => setState(() => _moving = _moving == i ? null : i),
                  ),
                  if (i != null && _moving == i) _Minutes(minutes: moved[i], onChanged: (m) => store.setPrayerAdjust(i, m)),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Text(l.prayerTapToMove, style: _muted),
          ),
          if (moved.any((m) => m != 0))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: gold),
                onPressed: () {
                  store.resetPrayerAdjust();
                  setState(() => _moving = null);
                },
                child: Text(l.prayerReset),
              ),
            ),
          // After Fajr, Ḍuḥā, and the angels at Fajr and Asr: a tap away.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: gold),
              icon: const Icon(Icons.auto_stories_outlined, size: 18),
              label: Text(l.prayerFromSunnah),
              onPressed: () => _fromTheSunnah(t),
            ),
          ),
          _heading(l.prayerMethod),
          SheetCard(
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Text(
                prayerMethodName(l, store.prayerMethod.id),
                style: const TextStyle(color: cream, fontWeight: FontWeight.w600),
              ),
              subtitle: area ? Text(l.prayerForArea, style: _muted) : null,
              trailing: const Icon(Icons.chevron_right_rounded, color: creamMuted),
              onTap: () => _chooseMethod(context, store),
            ),
          ),
          _heading(l.prayerAsr),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (shadow, name, note) in [(1, l.asrMajority, l.asrMajorityNote), (2, l.asrHanafi, l.asrHanafiNote)]) ...[
                  if (shadow == 2) const SizedBox(width: 10),
                  Expanded(
                    child: _AsrChoice(
                      at: store.prayerTimesWith(now, asr: shadow)!.asr,
                      name: name,
                      note: note,
                      chosen: store.asrShadow == shadow,
                      onTap: () => store.setAsrShadow(shadow),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(l.prayerCalculated, style: _muted),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.prayerTimes)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: body),
        ),
      ),
    );
  }

  /// From Fajr until a quarter of an hour after sunrise, then Ḍuḥā: each its time and its hadith (only al-Bukhari
  /// and Muslim), quoted in a published translation; and the angels at Fajr and Asr.
  void _fromTheSunnah(PrayerTimes t) => showNightSheet<void>(context, (sheet) {
    final l = sheet.l;
    final lang = sheet.lang;
    const text = TextStyle(color: cream, fontSize: 15, height: 1.5);
    final up = hhmm(t.sunrise.add(const Duration(minutes: 15))); // the sun risen enough: a prayer allowed again
    // Whose translation: Muslim 670 has no German (the English shown) and HadeethEnc's Russian; al-Bukhari 1981
    // HadeethEnc's German and Russian. In Arabic, the hadith itself.
    final (afterFajr, duha) = switch (lang) {
      'ar' => (null, null),
      'de' => (l.noteSunnahEnglish, l.noteHadeethEnc),
      'ru' => (l.noteHadeethEnc, l.noteHadeethEnc),
      _ => (l.noteSunnah, l.noteSunnah),
    };
    Widget hadith(String when, String words, String source, String? note) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          when,
          style: const TextStyle(color: gold, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(words, style: lang == 'ar' ? text.copyWith(fontFamily: 'Amiri', fontSize: 19, height: 1.9) : text),
        const SizedBox(height: 8),
        Text(
          source,
          style: TextStyle(color: cream.withValues(alpha: 0.78), fontSize: 13, fontWeight: FontWeight.w600),
        ),
        if (note != null) Text(note, style: TextStyle(color: cream.withValues(alpha: 0.55), fontSize: 12, height: 1.4)),
      ],
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.prayerFromSunnah,
              style: const TextStyle(color: cream, fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            // From Fajr to the sun up, kept in this order in Arabic too.
            hadith(l.sunnahAfterFajr('\u2066${hhmm(t.fajr)}–$up\u2069'), l.sunnahAfterFajrHadith, l.sunnahAfterFajrSource, afterFajr),
            const SizedBox(height: 22),
            hadith(l.sunnahDuha(up), l.sunnahDuhaHadith, l.sunnahDuhaSource, duha),
            const SizedBox(height: 22),
            Text(l.angelsNote, style: text),
          ],
        ),
      ),
    );
  });

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(color: gold, fontSize: 12, letterSpacing: context.lang == 'ar' ? 0 : 1.2, fontWeight: FontWeight.w700),
    ),
  );

  /// The methods, each with the Fajr and Isha it gives today: the area's first, then the others.
  void _chooseMethod(BuildContext context, Store store) {
    final now = Clock.now();
    final area = methodForArea(store.timeZoneId, store.lat, store.lng);
    showNightSheet<void>(context, (sheet) {
      final l = sheet.l;
      Widget choice(PrayerMethod m, {required bool chosen, required String? id, String? note}) {
        final t = store.prayerTimesWith(now, method: m)!;
        final times = '${l.prayerFajr} ${hhmm(t.fajr)} · ${l.prayerIsha} ${hhmm(t.isha)}';
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            store.setPrayerMethod(id);
            Navigator.of(sheet).pop();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prayerMethodName(l, m.id),
                        style: TextStyle(color: chosen ? gold : cream, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(note == null ? times : '$note · $times', style: _muted),
                    ],
                  ),
                ),
                if (chosen) const Icon(Icons.check_rounded, color: gold),
              ],
            ),
          ),
        );
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              choice(area, chosen: store.prayerMethodId == null, id: null, note: l.prayerForArea),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
                child: Text(l.prayerOtherMethods.toUpperCase(), style: _muted.copyWith(fontWeight: FontWeight.w700, fontSize: 12)),
              ),
              for (final m in prayerMethods)
                if (m.id != area.id) choice(m, chosen: store.prayerMethodId == m.id, id: m.id),
            ],
          ),
        ),
      );
    });
  }
}

/// A prayer and its time; moved, by how much. Tapped: its minutes open below it.
class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.name, required this.at, required this.moved, required this.open, this.onTap});

  final String name;
  final DateTime at;
  final int moved;
  final bool open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: TextStyle(color: onTap == null ? creamMuted : cream, fontWeight: FontWeight.w600),
            ),
          ),
          if (moved != 0) ...[
            Text(movedBy(context.l, moved), style: const TextStyle(color: gold, fontSize: 12)),
            const SizedBox(width: 10),
          ],
          Text(
            hhmm(at),
            style: TextStyle(
              color: open ? cream : gold,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    ),
  );
}

/// − and + a minute, and how far the time is moved.
class _Minutes extends StatelessWidget {
  const _Minutes({required this.minutes, required this.onChanged});

  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget step(IconData icon, int by) => IconButton.filledTonal(
      style: IconButton.styleFrom(backgroundColor: gold.withValues(alpha: 0.14), foregroundColor: gold),
      onPressed: (minutes + by).abs() > 60 ? null : () => onChanged(minutes + by),
      icon: Icon(icon),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          step(Icons.remove_rounded, -1),
          SizedBox(
            width: 96,
            child: Text(
              movedBy(context.l, minutes),
              textAlign: TextAlign.center,
              style: const TextStyle(color: cream, fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          step(Icons.add_rounded, 1),
        ],
      ),
    );
  }
}

/// One way to time Asr: the time it gives today, whose way it is, and what it means. Gold when chosen.
class _AsrChoice extends StatelessWidget {
  const _AsrChoice({required this.at, required this.name, required this.note, required this.chosen, required this.onTap});

  final DateTime at;
  final String name;
  final String note;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: chosen ? gold.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.06),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: chosen ? gold : Colors.transparent, width: 1.5),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hhmm(at),
              style: TextStyle(
                color: chosen ? gold : cream,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              name,
              style: const TextStyle(color: cream, fontWeight: FontWeight.w600, height: 1.3),
            ),
            const SizedBox(height: 4),
            Text(note, style: const TextStyle(color: creamMuted, fontSize: 12, height: 1.35)),
          ],
        ),
      ),
    ),
  );
}
