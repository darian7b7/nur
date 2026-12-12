// What Nūr decided about each step (counted, held, dropped, asked) and why: shown in the Diagnostics
// sheet to check the outdoor filter. Newest first, the last 300 lines, on this phone only. Kept only in
// developer builds, the only ones that show it: a Google Play build keeps none (its lines tell how far
// from your places you were).

import 'package:shared_preferences/shared_preferences.dart';

import 'clock.dart';
import 'dev_tools.dart';

abstract class CreditLog {
  static const _key = 'nur.debugCreditLog';
  static const _max = 300;

  /// Lines are kept (developer builds). Tests may turn it off.
  static bool keep = devTools;
  static List<String>? _lines;
  static Future<void> _queue = Future.value();

  /// The newest line while it still grows: its run, and the number it adds up.
  static String? _run;
  static int _sum = 0;

  static void add(String text) {
    _run = null;
    _write(text, replace: false);
  }

  /// Steps counted or held as they come in: one line per run, adding up.
  static void live(String tag, int delta, String detail) => _grow(tag, delta, (sum) => '$tag +$sum live: $detail');

  /// [text] again: when it is the newest line already, that line counts it (×2, ×3, …).
  static void again(String text) => _grow(text, 1, (n) => n == 1 ? text : '$text (×$n)');

  static void _grow(String run, int n, String Function(int sum) text) {
    final same = _run == run;
    _sum = same ? _sum + n : n;
    _run = run;
    _write(text(_sum), replace: same);
  }

  static void _write(String text, {required bool replace}) {
    if (!keep) return;
    String two(int n) => n.toString().padLeft(2, '0');
    final t = Clock.now();
    final line = '${two(t.day)}.${two(t.month)} ${two(t.hour)}:${two(t.minute)}:${two(t.second)}  $text';
    _queue = _queue.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final lines = _lines ??= prefs.getStringList(_key) ?? [];
      if (replace && lines.isNotEmpty) lines.removeAt(0);
      lines.insert(0, line);
      if (lines.length > _max) lines.removeRange(_max, lines.length);
      await prefs.setStringList(_key, lines);
    });
  }

  static Future<List<String>> read() async {
    await _queue;
    try {
      return List.of(_lines ??= (await SharedPreferences.getInstance()).getStringList(_key) ?? []);
    } catch (_) {
      return const [];
    }
  }

  static Future<void> clear() async {
    await _queue;
    _lines = [];
    _run = null;
    await (await SharedPreferences.getInstance()).remove(_key);
  }
}
