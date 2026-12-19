// A light you found on a sky, full size, to share as a picture; with the night skies yours, also to set
// as the wallpaper. Swipe for the other lights you found. What is shared is exactly what you see, without
// the buttons.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/light.dart';
import '../premium.dart';
import '../share.dart';
import '../store.dart';
import 'light_card.dart';
import 'night_skies.dart';
import 'sky.dart';
import 'theme.dart';
import 'words.dart';

/// Opens the view: on [sky] (null: Nūr's own sky, as it is now), from [start]. With [wallpaper] (from
/// the night skies in Settings) the sky alone comes first, before the lights.
Future<void> openLightView(BuildContext context, {NightSky? sky, Light? start, bool wallpaper = false}) =>
    Navigator.of(context).push(lightViewRoute(sky: sky, start: start, wallpaper: wallpaper));

Route<void> lightViewRoute({NightSky? sky, Light? start, bool wallpaper = false}) => PageRouteBuilder<void>(
  transitionDuration: const Duration(milliseconds: 450),
  pageBuilder: (_, _, _) => LightView(sky: sky, start: start, wallpaper: wallpaper),
  transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
);

class LightView extends StatefulWidget {
  const LightView({super.key, this.sky, this.start, this.wallpaper = false});

  final NightSky? sky;
  final Light? start;
  final bool wallpaper;

  @override
  State<LightView> createState() => _LightViewState();
}

class _LightViewState extends State<LightView> {
  final _shot = GlobalKey();
  late NightSky? _sky = widget.sky;
  List<Light?> _pages = const [];
  PageController? _pager;
  var _page = 0;
  var _busy = false;

  /// The pages: the sky alone (for a wallpaper), then the lights you found, newest first, with [start]
  /// among them (first, if it is not one you found, like the light before the first step).
  List<Light?> _build(Store store) {
    final found = [
      for (final l in allLights)
        if (store.found.containsKey(l.id)) l,
    ]..sort((a, b) => store.found[b.id]!.compareTo(store.found[a.id]!));
    final start = widget.start;
    return [
      if (widget.wallpaper || (start == null && found.isEmpty)) null,
      if (start != null && !found.any((l) => l.id == start.id)) start,
      ...found,
    ];
  }

  @override
  void dispose() {
    _pager?.dispose();
    super.dispose();
  }

  /// What you see, without the buttons, at the screen's own size: the picture shared or set.
  Future<Uint8List?> _picture() async {
    final boundary = _shot.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }

  Future<void> _do(Future<bool> Function(Uint8List png) action, {String? done, required String failed}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final png = await _picture();
    final ok = png != null && await action(png);
    if (!mounted) return;
    setState(() => _busy = false);
    final text = ok ? done : failed;
    if (text != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        // Above the buttons and the sky strip, not over them.
        ..showSnackBar(
          SnackBar(content: Text(text), behavior: SnackBarBehavior.floating, margin: const EdgeInsets.fromLTRB(16, 0, 16, 180)),
        );
    }
  }

  void _share() {
    final light = _pages[_page], lang = context.lang;
    _do((png) => shareImage(png, light == null ? '' : '${light.textIn(lang)}\n${light.sourceIn(lang)}'), failed: context.l.shareFailed);
  }

  Future<void> _wallpaper() async {
    final l = context.l;
    final where = await showNightSheet<WallpaperPlace>(
      context,
      (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(l.wallpaperWhere, style: const TextStyle(color: creamMuted, fontSize: 14)),
              ),
              for (final (place, icon, label) in [
                (WallpaperPlace.home, Icons.home_outlined, l.wallpaperHome),
                (WallpaperPlace.lock, Icons.lock_outline_rounded, l.wallpaperLock),
                (WallpaperPlace.both, Icons.smartphone_rounded, l.wallpaperBoth),
              ])
                ListTile(
                  leading: Icon(icon, color: gold),
                  title: Text(label, style: const TextStyle(color: cream)),
                  onTap: () => Navigator.of(sheet).pop(place),
                ),
            ],
          ),
        ),
      ),
      scrollControlled: false,
    );
    if (where == null || !mounted) return;
    await _do((png) => setWallpaper(png, where), done: l.wallpaperSet, failed: l.wallpaperFailed);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    // The pages as they were when it opened (a light found meanwhile does not move them).
    if (_pager == null) {
      _pages = _build(store);
      _page = widget.start == null ? 0 : _pages.indexWhere((l) => l?.id == widget.start!.id);
      _pager = PageController(initialPage: _page);
    }
    final l = context.l;
    final skies = store.owns(Product.skies); // the night skies yours: any of them, and wallpapers
    final light = _pages[_page];
    final more = _pages.length > 1;

    return Scaffold(
      backgroundColor: night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // The picture: the sky (the real one where you are, or a night sky with the real moon, lit
          // as far as you walked today) and the light on it.
          RepaintBoundary(
            key: _shot,
            child: Sky(
              key: ValueKey(_sky?.id),
              progress: store.progress,
              lat: store.lat,
              lng: store.lng,
              realTime: true,
              night: _sky,
              builder: (context, p) => PageView.builder(
                controller: _pager,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _pages[i] == null ? const SizedBox.expand() : _LightOnSky(light: _pages[i]!),
              ),
            ),
          ),
          // The buttons, not in the picture.
          SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: cream),
                      style: IconButton.styleFrom(backgroundColor: night.withValues(alpha: 0.35)),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _sky?.name ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: cream, fontSize: 16, shadows: [Shadow(blurRadius: 12)]),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (more) ...[
                  if (light == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        l.swipeForLights,
                        style: const TextStyle(color: cream, fontSize: 14, shadows: [Shadow(blurRadius: 12)]),
                      ),
                    ),
                  _Dots(count: _pages.length, at: _page),
                  const SizedBox(height: 14),
                ],
                if (skies)
                  SizedBox(
                    height: 72,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        for (final s in [null, ...nightSkies])
                          NightSkyTile(sky: s, compact: true, selected: s == _sky, onTap: () => setState(() => _sky = s)),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Row(
                    children: [
                      if (skies) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : _wallpaper,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: cream,
                              backgroundColor: night.withValues(alpha: 0.45),
                              side: BorderSide(color: cream.withValues(alpha: 0.4)),
                              minimumSize: const Size(0, 52),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            icon: const Icon(Icons.wallpaper_rounded, size: 20),
                            label: Text(l.setAsWallpaper, textAlign: TextAlign.center),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : _share,
                          style: FilledButton.styleFrom(
                            backgroundColor: gold,
                            foregroundColor: night,
                            minimumSize: const Size(0, 52),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          icon: _busy
                              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: night))
                              : const Icon(Icons.share_rounded, size: 20),
                          label: Text(l.share, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A light on the sky, as it is shared: the Arabic, its meaning in the reader's language, the source,
/// and Nūr's name, on dark glass a little below the middle (clear of a lock screen's clock). Smaller
/// if a long one would not fit.
class _LightOnSky extends StatelessWidget {
  const _LightOnSky({required this.light});

  final Light light;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = (box.maxWidth - 40).clamp(0.0, 440.0);
          return Align(
            alignment: const Alignment(0, 0.15),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: width,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: night.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: cream.withValues(alpha: 0.1)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LightWords(
                            light: light,
                            language: 'ar',
                            style: const TextStyle(color: cream, fontSize: 19),
                          ),
                          if (lang != 'ar') ...[
                            const SizedBox(height: 14),
                            LightWords(
                              light: light,
                              language: lang,
                              style: TextStyle(color: cream.withValues(alpha: 0.92), fontSize: 16, height: 1.5),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            light.sourceIn(lang),
                            style: const TextStyle(color: creamMuted, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Nūr',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: gold, fontSize: 15, fontWeight: FontWeight.w300, letterSpacing: 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Which page you are on: a small dot each, gold for this one (few at most: a line past twelve).
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.at});

  final int count;
  final int at;

  @override
  Widget build(BuildContext context) {
    if (count > 12) {
      return Text(
        '${at + 1} / $count',
        style: const TextStyle(color: cream, fontSize: 13, shadows: [Shadow(blurRadius: 10)]),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == at ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(color: i == at ? gold : cream.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(3)),
          ),
      ],
    );
  }
}
