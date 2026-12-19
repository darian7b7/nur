// How the home screen widgets look: a preview, the themes, and how see-through the background and the
// panel are. Developer builds also show the premium themes and your own colours (premium.dart): locked
// until yours, a locked one opens the premium page.

import 'package:flutter/material.dart';

import '../core/widget_theme.dart';
import '../dev_tools.dart';
import '../premium.dart';
import '../store.dart';
import 'premium.dart';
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

  /// Your own colours: which one is being changed (background, panel, text), and while it is dragged,
  /// the colour so far (saved when let go).
  var _part = 0;
  HSVColor? _colour;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final l = context.l;
    final bg = _bg ?? store.widgetBackgroundOpacity;
    final panel = _panel ?? store.widgetPanelOpacity;
    final shown = store.widgetThemeShown;
    final own = [store.customWidgetBackground, store.customWidgetPanel, store.customWidgetFont];
    if (_colour case final c?) own[_part] = c.toColor().toARGB32();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Preview(
          resolveWidgetAppearance(shown, customBg: own[0], customPanel: own[1], customFont: own[2], bgOpacity: bg, panelOpacity: panel),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in widgetThemes.where((t) => devTools || !t.premium && !t.custom))
              _themeChip(t, t.id == shown, locked: !store.owns(t.custom ? Product.custom : Product.colours) && (t.premium || t.custom)),
          ],
        ),
        if (shown == 'custom') ...[const SizedBox(height: 14), _ownColours(store, own)],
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
      Text(label, style: TextStyle(color: creamMuted, fontSize: 13)),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(trackHeight: 3),
        child: Slider(value: value, activeColor: gold, onChanged: onChanged, onChangeEnd: onChangeEnd),
      ),
    ],
  );

  Widget _themeChip(WidgetTheme t, bool selected, {bool locked = false}) => GestureDetector(
    onTap: () => locked ? openPremium(context) : StoreScope.of(context).setWidgetAppearance(theme: t.id),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
      decoration: BoxDecoration(
        color: t.custom ? null : Color(t.bg),
        // Your own: every colour.
        gradient: t.custom
            ? const SweepGradient(
                colors: [Color(0xFF6A2B3A), Color(0xFF6A5A22), Color(0xFF235A3A), Color(0xFF22465E), Color(0xFF4A2B6A), Color(0xFF6A2B3A)],
              )
            : null,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? gold : Colors.white.withValues(alpha: 0.18),
          width: selected ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_themeLabel(t.id), style: TextStyle(color: Color(t.font), fontSize: 12, fontWeight: FontWeight.w600)),
          if (locked) ...[const SizedBox(width: 5), Icon(Icons.lock_outline_rounded, size: 12, color: gold.withValues(alpha: 0.9))],
        ],
      ),
    ),
  );

  String _themeLabel(String id) {
    final l = context.l;
    return switch (id) {
      'amber' => l.themeAmber,
      'sage' => l.themeSage,
      'plain' => l.themePlain,
      'dawn' => l.themeDawn,
      'oasis' => l.themeOasis,
      'lantern' => l.themeLantern,
      'dune' => l.themeDune,
      'bosphorus' => l.themeBosphorus,
      'rose' => l.themeRose,
      'custom' => l.themeOwn,
      _ => l.themeNight,
    };
  }

  /// Your own colours: the background, the panel or the text, any colour (its hue, strength and
  /// brightness), seen on the preview while it moves.
  Widget _ownColours(Store store, List<int?> own) {
    final theme = widgetThemeById('custom');
    final now = _colour ?? HSVColor.fromColor(Color(own[_part] ?? [theme.bg, theme.panel, theme.font][_part]));
    void drag(HSVColor c) => setState(() => _colour = c);
    // A grey has no hue to see: moving the hue gives it some strength.
    HSVColor hue(double v) => now.withHue(v * 360).withSaturation(now.saturation < 0.1 ? 0.5 : now.saturation);
    void done(HSVColor c) {
      final v = c.toColor().toARGB32();
      setState(() => _colour = null);
      store.setCustomWidgetColours(background: _part == 0 ? v : null, panel: _part == 1 ? v : null, font: _part == 2 ? v : null);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your own colours', style: TextStyle(color: creamMuted, fontSize: 13)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final (i, name) in const ['Background', 'Panel', 'Text'].indexed)
              sheetChip(
                name,
                i == _part,
                () => setState(() {
                  _part = i;
                  _colour = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 6),
        _ColourBar(
          label: 'Hue',
          value: now.hue / 360,
          thumb: now.toColor(),
          colors: [for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h.toDouble(), 1, 1).toColor()],
          onChanged: (v) => drag(hue(v)),
          onChangeEnd: (v) => done(hue(v)),
        ),
        _ColourBar(
          label: 'Strength',
          value: now.saturation,
          thumb: now.toColor(),
          colors: [now.withSaturation(0).toColor(), now.withSaturation(1).toColor()],
          onChanged: (v) => drag(now.withSaturation(v)),
          onChangeEnd: (v) => done(now.withSaturation(v)),
        ),
        _ColourBar(
          label: 'Brightness',
          value: now.value,
          thumb: now.toColor(),
          colors: [now.withValue(0).toColor(), now.withValue(1).toColor()],
          onChanged: (v) => drag(now.withValue(v)),
          onChangeEnd: (v) => done(now.withValue(v)),
        ),
      ],
    );
  }
}

/// A bar of colours to slide along (0 to 1), its thumb showing the colour chosen.
class _ColourBar extends StatelessWidget {
  const _ColourBar({
    required this.label,
    required this.value,
    required this.thumb,
    required this.colors,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final double value;
  final Color thumb;
  final List<Color> colors;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final up = (value + 0.05).clamp(0.0, 1.0), down = (value - 0.05).clamp(0.0, 1.0);
    String percent(double v) => '${(v * 100).round()}%';
    return Semantics(
      slider: true,
      label: label,
      value: percent(value),
      increasedValue: percent(up),
      decreasedValue: percent(down),
      onIncrease: () => onChangeEnd(up),
      onDecrease: () => onChangeEnd(down),
      child: _bar(),
    );
  }

  Widget _bar() => LayoutBuilder(
    builder: (context, box) {
      const d = 24.0;
      double at(Offset o) => ((o.dx - d / 2) / (box.maxWidth - d)).clamp(0.0, 1.0);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (e) => onChanged(at(e.localPosition)),
        onHorizontalDragUpdate: (e) => onChanged(at(e.localPosition)),
        onHorizontalDragEnd: (_) => onChangeEnd(value),
        onTapUp: (e) => onChangeEnd(at(e.localPosition)),
        child: SizedBox(
          height: 40,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: d / 2),
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: LinearGradient(colors: colors),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                ),
              ),
              Positioned(
                left: value * (box.maxWidth - d),
                child: Container(
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: thumb,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 4, offset: Offset(0, 1))],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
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
