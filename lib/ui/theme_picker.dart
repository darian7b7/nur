// How the home screen widgets look: a preview, the themes, and how see-through the background and the
// panel are.

import 'package:flutter/material.dart';

import '../core/widget_theme.dart';
import '../store.dart';
import 'theme.dart';
import 'words.dart';

class ThemePicker extends StatefulWidget {
  const ThemePicker({super.key});

  @override
  State<ThemePicker> createState() => _ThemePickerState();
}

class _ThemePickerState extends State<ThemePicker> {
  /// While a slider is dragged: its value (saved when let go).
  double? _bg, _panel;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    final bg = _bg ?? store.widgetBackgroundOpacity;
    final panel = _panel ?? store.widgetPanelOpacity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Preview(resolveWidgetAppearance(store.widgetThemeId, bgOpacity: bg, panelOpacity: panel)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in widgetThemes.where((t) => !t.premium && !t.custom)) _themeChip(t, t.id == store.widgetThemeId),
          ],
        ),
        const SizedBox(height: 14),
        _opacitySlider(
          l.widgetBackground,
          bg,
          (v) => setState(() => _bg = v),
          (v) => setState(() {
            _bg = null;
            store.setWidgetAppearance(backgroundOpacity: v);
          }),
        ),
        _opacitySlider(
          l.widgetPanel,
          panel,
          (v) => setState(() => _panel = v),
          (v) => setState(() {
            _panel = null;
            store.setWidgetAppearance(panelOpacity: v);
          }),
        ),
      ],
    );
  }

  Widget _opacitySlider(String label, double value, ValueChanged<double> onChanged, ValueChanged<double> onChangeEnd) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: cream.withValues(alpha: 0.65), fontSize: 13)),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(trackHeight: 3),
        child: Slider(value: value, activeColor: gold, onChanged: onChanged, onChangeEnd: onChangeEnd),
      ),
    ],
  );

  Widget _themeChip(WidgetTheme t, bool selected) => GestureDetector(
    onTap: () => StoreScope.of(context).setWidgetAppearance(theme: t.id),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
      decoration: BoxDecoration(
        color: Color(t.bg),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? gold : Colors.white.withValues(alpha: 0.18),
          width: selected ? 2 : 1,
        ),
      ),
      child: Text(_themeLabel(t.id), style: TextStyle(color: Color(t.font), fontSize: 12, fontWeight: FontWeight.w600)),
    ),
  );

  String _themeLabel(String id) {
    final l = context.l;
    return switch (id) {
      'amber' => l.themeAmber,
      'sage' => l.themeSage,
      'plain' => l.themePlain,
      _ => l.themeNight,
    };
  }
}

/// The prayer times widget as it will look, over a plain wallpaper.
class _Preview extends StatelessWidget {
  const _Preview(this.a);

  final WidgetAppearance a;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final font = Color(a.font);
    final muted = font.withValues(alpha: 0.7);
    Widget slot(String name) => Expanded(
      child: Column(
        children: [
          Text(name, style: TextStyle(color: muted, fontSize: 9, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('--:--', style: TextStyle(color: font, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8C8580), Color(0xFF514842)],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(color: Color(a.bg).withAlpha(a.bgAlpha), borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.nextPrayerCaps,
                style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.1),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(l.prayerDhuhr, style: TextStyle(color: font, fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  const Text('--:--', style: TextStyle(color: gold, fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Color(a.panel).withAlpha(a.panelAlpha), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    slot(l.prayerFajr),
                    slot(l.prayerDhuhr),
                    slot(l.prayerAsr),
                    slot(l.prayerMaghrib),
                    slot(l.prayerIsha),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
