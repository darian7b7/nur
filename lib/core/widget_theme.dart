// The home screen widgets' colours: a theme, or your own colours, with how see-through the background
// and the panel are. Pure Dart.

/// What the widgets are drawn with: ARGB colours and opacities (0–255).
typedef WidgetAppearance = ({int bg, int bgAlpha, int font, int fontMuted, int panel, int panelAlpha});

class WidgetTheme {
  const WidgetTheme(this.id, {required this.bg, required this.panel, required this.font, this.premium = false, this.custom = false});

  final String id;
  final int bg;
  final int panel;
  final int font;

  /// Comes with the Themes Pack.
  final bool premium;

  /// Your own colours instead of the theme's.
  final bool custom;
}

const widgetThemes = [
  WidgetTheme('night', bg: 0xFF0E1430, panel: 0xFF2A3263, font: 0xFFF4F1EA),
  WidgetTheme('amber', bg: 0xFF2B1B0E, panel: 0xFF4A3018, font: 0xFFF4E6C4),
  WidgetTheme('sage', bg: 0xFF1A2420, panel: 0xFF2D3F35, font: 0xFFD9E4D4),
  WidgetTheme('plain', bg: 0xFF101010, panel: 0xFF262626, font: 0xFFF4F1EA),
  WidgetTheme('dawn', bg: 0xFF2A1810, panel: 0xFF4E2817, font: 0xFFFFDBA6, premium: true),
  WidgetTheme('oasis', bg: 0xFF0E2416, panel: 0xFF1E4428, font: 0xFFE6D9A3, premium: true),
  WidgetTheme('lantern', bg: 0xFF2A0E1A, panel: 0xFF4A1B2E, font: 0xFFF4D29A, premium: true),
  WidgetTheme('dune', bg: 0xFF302215, panel: 0xFF5A4028, font: 0xFFEADCC2, premium: true),
  WidgetTheme('bosphorus', bg: 0xFF07152E, panel: 0xFF0F3A5C, font: 0xFFC8E3F0, premium: true),
  WidgetTheme('rose', bg: 0xFF2E1520, panel: 0xFF4C2838, font: 0xFFF1D7D9, premium: true),
  WidgetTheme('custom', bg: 0xFF1A1A1A, panel: 0xFF333333, font: 0xFFF4F1EA, custom: true),
];

WidgetTheme widgetThemeById(String id) => widgetThemes.firstWhere((t) => t.id == id, orElse: () => widgetThemes.first);

/// The colours for theme [id]; the custom theme uses [customBg], [customFont] and [customPanel] where
/// set. Muted text is the text colour at 70%.
WidgetAppearance resolveWidgetAppearance(
  String id, {
  int? customBg,
  int? customFont,
  int? customPanel,
  required double bgOpacity,
  required double panelOpacity,
}) {
  final t = widgetThemeById(id);
  final font = t.custom ? customFont ?? t.font : t.font;
  return (
    bg: t.custom ? customBg ?? t.bg : t.bg,
    bgAlpha: (bgOpacity.clamp(0.0, 1.0) * 255).round(),
    font: font,
    fontMuted: font & 0xFFFFFF | 0xB3000000,
    panel: t.custom ? customPanel ?? t.panel : t.panel,
    panelAlpha: (panelOpacity.clamp(0.0, 1.0) * 255).round(),
  );
}
