// Nūr's look: deep night blue and warm dawn gold, soft glass over the sky, 16 px corners.

import 'package:flutter/material.dart';

import 'sky.dart';

const gold = Color(0xFFE8B95A);
const night = Color(0xFF0E1430);

/// Words on the night (in sheets and on the dark sky).
const cream = Color(0xFFF4F1EA);

/// Quieter words on the night: notes, labels, units.
const creamMuted = Color.from(alpha: 0.65, red: 0xF4 / 255, green: 0xF1 / 255, blue: 0xEA / 255); // cream at 65%

/// Light buttons on the night sky.
const sand = Color(0xFFF4E6C4);

/// Always dark: the sky is the page, and sheets are night.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF3A4C8C),
    brightness: Brightness.dark,
  ).copyWith(surface: night, surfaceContainerLow: const Color(0xFF171F42), surfaceContainerHigh: const Color(0xFF222B52), tertiary: gold);
  final radius = BorderRadius.circular(16);
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto', // bundled (pubspec.yaml): the same letters on every phone, not Samsung's or others'
    fontFamilyFallback: const ['NotoSansArabic'], // Arabic letters
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    splashFactory: InkRipple.splashFactory, // the sparkle effect loads a shader on first tap
    appBarTheme: const AppBarTheme(backgroundColor: night, foregroundColor: cream, surfaceTintColor: Colors.transparent),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(29)),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      showDragHandle: true,
      dragHandleColor: gold.withValues(alpha: 0.6),
      dragHandleSize: const Size(56, 6),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    pageTransitionsTheme: PageTransitionsTheme(builders: {for (final p in TargetPlatform.values) p: FadeForwardsPageTransitionsBuilder()}),
  );
}

/// A filled button over the sky at [progress]: light at night, night-blue by day.
/// Gold on the sky: bright at night, deeper by day so it still shows.
Color goldOn(double progress) => progress < 0.6 ? gold : const Color(0xFFB07A1E);

ButtonStyle skyButtonStyle(double progress) =>
    FilledButton.styleFrom(backgroundColor: progress < 0.6 ? sand : night, foregroundColor: progress < 0.6 ? night : sand);

/// Glass over the sky: tinted from the sky behind it, light at night, brighter by day.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.progress,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.onTap,
    this.edge,
  });

  final double progress;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  /// A coloured edge instead of the faint white one (a new light: gold).
  final Color? edge;

  /// Tinted from the sky behind it rather than blurring it: no live blur, so nothing behind the card
  /// shifts or flickers while the page scrolls or the sky changes.
  @override
  Widget build(BuildContext context) {
    final day = ((progress - 0.5) / 0.3).clamp(0.0, 1.0);
    final r = BorderRadius.circular(radius);
    final base = Color.alphaBlend(Colors.white.withValues(alpha: 0.1 + 0.45 * day), skyBehind(progress)).withValues(alpha: 0.92);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: edge ?? Colors.white.withValues(alpha: 0.22 + 0.2 * day), width: edge == null ? 1 : 1.5),
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.alphaBlend(Colors.white.withValues(alpha: 0.06), base), base],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(borderRadius: r),
        child: InkWell(
          onTap: onTap,
          borderRadius: r,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Fades and lifts its child in, after [delay].
class FadeIn extends StatefulWidget {
  const FadeIn({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.05), end: Offset.zero).animate(a),
        child: widget.child,
      ),
    );
  }
}

/// Opens a sheet on the night (the theme's), its handle below the status bar so it can be pulled.
/// [scrollControlled]: as tall as it needs; false: at most half the screen.
Future<T?> showNightSheet<T>(BuildContext context, WidgetBuilder builder, {bool scrollControlled = true}) =>
    showModalBottomSheet<T>(context: context, useSafeArea: true, isScrollControlled: scrollControlled, builder: builder);

/// A choice in a sheet (language, daily light, reminder time): gold when chosen.
Widget sheetChip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
  label: Text(label),
  selected: selected,
  onSelected: (_) => onTap(),
  selectedColor: gold,
  labelStyle: TextStyle(color: selected ? night : cream, fontWeight: FontWeight.w600),
  backgroundColor: Colors.white.withValues(alpha: 0.08),
  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
  showCheckmark: false,
);

/// A card to tap (one of the names, a verse with a name): faint on the night, a faint edge, 18 px corners.
class TapCard extends StatelessWidget {
  const TapCard({super.key, required this.onTap, required this.padding, required this.child});

  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// A card in a sheet (Settings and what opens from it): faint on the night, 18 px corners.
class SheetCard extends StatelessWidget {
  const SheetCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Material(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(18), child: child);
}
