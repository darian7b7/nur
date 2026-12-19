// Nineteen night skies, to set as the wallpaper or share with a light you found (share_view.dart),
// drawn in code like Nūr's own sky (no image files), from the design "Night skies for Nūr.html".
// Premium someday; for now only in developer builds (dev_tools.dart): unlocked in Diagnostics.
//
// Each scene is the design's canvas code, line for line, on a small stand-in for the browser's 2D
// canvas (_C), with the same seeded random numbers, so every sky looks as it does in the design.
// Plain English names: for whoever tests Nūr, not translated yet.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../premium.dart';
import '../store.dart';
import 'premium.dart';
import 'share_view.dart';
import 'sky.dart';
import 'theme.dart';

/// The night sky Today shows: only in developer builds, with the night skies yours, and one chosen.
NightSky? nightSkyById(String? id) {
  for (final s in nightSkies) {
    if (s.id == id) return s;
  }
  return null;
}

/// The skies in the design's order, those left out too (the path, the moonlit terraces, the evening
/// conjunction, gentle rain and the lighthouse): each sky's seed is its place here.
const _designOrder = [
  'moon-path', 'acacia', 'dunes', 'mountain-lake', 'pine-fog', 'old-city', 'oasis', 'the-path', 'aurora', 'first-light', //
  'reed-lake', 'open-plain', 'quiet-bay', 'highlands', 'cypress-ridge', 'karst-islands', 'salt-flat', 'fjord', //
  'moonlit-terraces', 'evening-conjunction', 'gentle-rain', 'lighthouse', 'snowfall', 'night-camp',
];

typedef _Draw = void Function(_C c, double W, double H, double t, Map<String, dynamic> d);

class NightSky {
  NightSky(this.id, this.name, this.note, this._init, this._draw);

  final String id;
  final String name;

  /// What it shows, in a line.
  final String note;
  final Map<String, dynamic> Function(double Function() r) _init;
  final _Draw _draw;

  /// What the scene is made of (its stars, reeds, windows…): the same each time, from its seed.
  late final Map<String, dynamic> _data = _init(_rng(101 + _designIndex * 7));

  /// Its place in the design, which its seed comes from: the skies left out (_designOrder) keep their
  /// places, so the others keep their own stars, reeds and snow.
  int get _designIndex => _designOrder.indexOf(id);

  /// The scene at [t] seconds (2: the still frame, as with Motion off). With [moon]: the real moon,
  /// where Nūr's own sky has it, in place of the design's. With [walk] (0 to 1 of today's goal): the
  /// skies that light up as you walk show how far you are; without, all their lights (as designed).
  void paint(Canvas canvas, Size size, double t, {MoonState? moon, bool rtl = false, double? walk}) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _real = moon == null ? null : (moon: moon, rtl: rtl);
    _walk = walk;
    try {
      _draw(_C(canvas), size.width, size.height, t, _data);
    } finally {
      _real = null;
      _walk = null;
    }
    canvas.restore();
  }
}

/// A night sky filling its place, moving slowly (about 30 frames a second) while this screen is in
/// front and the phone allows motion; still otherwise.
class NightSkyView extends StatefulWidget {
  const NightSkyView({super.key, required this.sky, this.moon, this.rtl = false, this.walk, this.child});

  final NightSky sky;

  /// The real moon (as on Nūr's own sky), and which side the title is on.
  final MoonState? moon;
  final bool rtl;

  /// How far today's walk is (0 to 1), for the skies that light up as you walk.
  final double? walk;
  final Widget? child;

  @override
  State<NightSkyView> createState() => _NightSkyViewState();
}

/// The night skies' time in seconds: one for every screen, only ever counting up (no jumps from screen to screen).
double _nightTime = 2;

class _NightSkyViewState extends State<NightSkyView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _t = ValueNotifier<double>(_nightTime);
  var _from = 2.0;
  var _last = Duration.zero;

  void _tick(Duration elapsed) {
    if (elapsed - _last < const Duration(milliseconds: 33)) return;
    _last = elapsed;
    _t.value = _nightTime = _from + elapsed.inMicroseconds / 1e6;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final inFront = ModalRoute.isCurrentOf(context) ?? true;
    if ((still || !inFront) && _ticker.isActive) _ticker.stop();
    if (!still && inFront && !_ticker.isActive) {
      _from = _nightTime; // on from where the night sky was
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(child: CustomPaint(painter: _NightSkyPainter(widget.sky, _t, widget.moon, widget.rtl, widget.walk))),
      ?widget.child,
    ],
  );
}

class _NightSkyPainter extends CustomPainter {
  _NightSkyPainter(this.sky, [this.time, this.moon, this.rtl = false, this.walk]) : super(repaint: time);

  final NightSky sky;
  final ValueListenable<double>? time;
  final MoonState? moon;
  final bool rtl;
  final double? walk;

  @override
  void paint(Canvas canvas, Size size) => sky.paint(canvas, size, time?.value ?? 2, moon: moon, rtl: rtl, walk: walk);

  @override
  bool shouldRepaint(_NightSkyPainter old) => old.sky != sky || old.time != time || old.moon != moon || old.rtl != rtl || old.walk != walk;
}

/// A sky's still picture (a tile), drawn once into an image at the screen's own sharpness: scrolling
/// past it then moves one picture, not the whole scene drawn again on every frame.
class _StillSky extends StatefulWidget {
  const _StillSky(this.sky);

  final NightSky sky;

  @override
  State<_StillSky> createState() => _StillSkyState();
}

class _StillSkyState extends State<_StillSky> {
  ui.Image? _image;
  (NightSky, Size, double)? _drawn;

  ui.Image? _imageFor(Size size, double ratio) {
    if (_drawn == (widget.sky, size, ratio)) return _image;
    _image?.dispose();
    _image = null;
    _drawn = (widget.sky, size, ratio);
    if (size.isEmpty) return null;
    final recorder = ui.PictureRecorder();
    widget.sky.paint(Canvas(recorder)..scale(ratio), size, 2);
    final picture = recorder.endRecording();
    _image = picture.toImageSync((size.width * ratio).ceil(), (size.height * ratio).ceil());
    picture.dispose();
    return _image;
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => RawImage(image: _imageFor(box.biggest, MediaQuery.devicePixelRatioOf(context)), fit: BoxFit.fill),
  );
}

/// Settings (developer builds): the night skies, to set as the wallpaper or share with a light you
/// found. A sky tapped opens it full size (share_view.dart); locked, the premium page with it behind.
class NightSkyPicker extends StatelessWidget {
  const NightSkyPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final locked = !StoreScope.of(context).owns(Product.skies);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Text(
            locked
                ? 'Wallpapers, and pictures to share with a light you found, each with the moon as it really is. Tap one to see it full size.'
                : 'Yours: tap one to set it as your wallpaper, or share it with a light you found.',
            style: const TextStyle(color: creamMuted, height: 1.35),
          ),
        ),
        SizedBox(
          // The pictures, and two lines of their names at the phone's text size.
          height: 116 + 6 + MediaQuery.textScalerOf(context).scale(11) * 1.15 * 2 + 16,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              for (final s in nightSkies)
                NightSkyTile(
                  sky: s,
                  locked: locked,
                  onTap: () => locked ? openPremium(context, preview: s) : openLightView(context, sky: s, wallpaper: true),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A sky's picture and its name (Settings), or, [compact], the picture alone (the sky strip of the
/// full-size view). [sky] null: Nūr's own sky.
class NightSkyTile extends StatelessWidget {
  const NightSkyTile({super.key, required this.sky, required this.onTap, this.locked = false, this.selected = false, this.compact = false});

  final NightSky? sky;
  final VoidCallback onTap;
  final bool locked;
  final bool selected;
  final bool compact;

  String get name => sky?.name ?? 'Nūr';

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: locked ? '$name, locked' : name,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: compact ? 44 : 72,
          child: Column(
            children: [
              Container(
                width: compact ? 44 : 72,
                height: compact ? 72 : 116,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: selected ? gold : Colors.white.withValues(alpha: 0.12), width: selected ? 2 : 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(selected ? 12 : 13),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (sky case final s?)
                        _StillSky(s)
                      else
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF070B1E), Color(0xFF111A3A), Color(0xFF1C2550)],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Nūr',
                              style: TextStyle(color: cream, fontSize: compact ? 12 : 18, fontWeight: FontWeight.w200, letterSpacing: 1.5),
                            ),
                          ),
                        ),
                      if (locked)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.35),
                          child: const Center(child: Icon(Icons.lock_outline_rounded, color: cream, size: 20)),
                        ),
                    ],
                  ),
                ),
              ),
              if (!compact) ...[
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? gold : creamMuted,
                    fontSize: 11,
                    height: 1.15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------------------------
// The browser's 2D canvas, as much of it as the scenes use: a path, fill and stroke styles,
// globalAlpha, 'lighter' (BlendMode.plus), save and restore.

class _C {
  _C(this.k);

  final Canvas k;
  Path _p = Path();
  bool _open = false; // the path has a current point
  Object fillStyle = const Color(0xFF000000); // a Color or a Shader
  Object strokeStyle = const Color(0xFF000000);
  double lineWidth = 1;
  double globalAlpha = 1;
  BlendMode blend = BlendMode.srcOver;
  final _saved = <(Object, Object, double, double, BlendMode)>[];

  void save() {
    k.save();
    _saved.add((fillStyle, strokeStyle, lineWidth, globalAlpha, blend));
  }

  void restore() {
    k.restore();
    final (f, st, lw, ga, b) = _saved.removeLast();
    fillStyle = f;
    strokeStyle = st;
    lineWidth = lw;
    globalAlpha = ga;
    blend = b;
  }

  void translate(double x, double y) => k.translate(x, y);
  void scale(double x, double y) => k.scale(x, y);

  void beginPath() {
    _p = Path();
    _open = false;
  }

  void moveTo(double x, double y) {
    _p.moveTo(x, y);
    _open = true;
  }

  /// As in the browser: on an empty path, a lineTo only starts it.
  void lineTo(double x, double y) => _open ? _p.lineTo(x, y) : moveTo(x, y);

  void quadTo(double cx, double cy, double x, double y) {
    if (!_open) moveTo(cx, cy);
    _p.quadraticBezierTo(cx, cy, x, y);
  }

  void bezierTo(double c1x, double c1y, double c2x, double c2y, double x, double y) {
    if (!_open) moveTo(c1x, c1y);
    _p.cubicTo(c1x, c1y, c2x, c2y, x, y);
  }

  void closePath() => _p.close();

  void rect(double x, double y, double w, double h) {
    _p.addRect(Rect.fromLTWH(x, y, w, h));
    _open = true;
  }

  /// arc(x, y, r, 0, TAU): a whole circle.
  void circle(double x, double y, double r) {
    _p.addOval(Rect.fromCircle(center: Offset(x, y), radius: max(0, r)));
    _open = true;
  }

  /// ellipse(x, y, rx, ry, rotation, from, to): a part joins the path with a line, as in the browser.
  void ellipse(double x, double y, double rx, double ry, double rot, double a0, double a1) {
    final oval = Rect.fromCenter(center: Offset.zero, width: 2 * max(0, rx), height: 2 * max(0, ry));
    final whole = a1 - a0 >= _tau - 1e-9;
    final sub = Path();
    whole ? sub.addOval(oval) : sub.arcTo(oval, a0, a1 - a0, true);
    final c = cos(rot), s = sin(rot);
    final placed = sub.transform(Float64List.fromList([c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, x, y, 0, 1]));
    _open && !whole ? _p.extendWithPath(placed, Offset.zero) : _p.addPath(placed, Offset.zero);
    _open = true;
  }

  Paint _paint(Object style) {
    final p = Paint()..blendMode = blend;
    if (style is Color) {
      p.color = style.withValues(alpha: style.a * globalAlpha);
    } else {
      p
        ..shader = style as Shader
        ..color = Color.fromRGBO(0, 0, 0, globalAlpha);
    }
    return p;
  }

  void fill({bool evenOdd = false}) {
    _p.fillType = evenOdd ? PathFillType.evenOdd : PathFillType.nonZero;
    k.drawPath(_p, _paint(fillStyle));
  }

  void stroke() => k.drawPath(
    _p,
    _paint(strokeStyle)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth
      ..strokeCap = StrokeCap.round,
  );

  void fillRect(double x, double y, double w, double h) => k.drawRect(Rect.fromLTWH(x, y, w, h), _paint(fillStyle));

  void clip() => k.clipPath(_p);
}

// ---------------------------------------------------------------------------------------------
// The design's helpers.

const _tau = 2 * pi;
const _plus = BlendMode.plus; // 'lighter'
const _over = BlendMode.srcOver;

double _clamp(double v, [double a = 0, double b = 1]) => max(a, min(b, v));
double _hypot(double x, double y) => sqrt(x * x + y * y);

/// JavaScript's %: the sign of [a] (Dart's % is never negative).
double _mod(double a, double b) => a.remainder(b);

@visibleForTesting
double Function() nightSkyRandom(int seed) => _rng(seed);

/// mulberry32, as in the design: the same numbers from the same seed.
double Function() _rng(int seed) {
  var a = seed;
  int imul(int x, int y) => (x * y).toSigned(32);
  return () {
    a = (a + 0x6D2B79F5).toSigned(32);
    var t = imul(a ^ (a.toUnsigned(32) >> 15), 1 | a);
    t = (t + imul(t ^ (t.toUnsigned(32) >> 7), 61 | t)).toSigned(32) ^ t;
    return (t ^ (t.toUnsigned(32) >> 14)).toUnsigned(32) / 4294967296;
  };
}

double _gauss(double Function() r) => (r() + r() + r() - 1.5) / 1.5;

Color _h(int rgb) => Color(0xFF000000 | rgb);
Color _rgba(int r, int g, int b, double a) => Color.fromRGBO(r, g, b, a);

typedef _Rgb = (int, int, int);

Shader _lg(double y0, double y1, List<(double, Color)> stops) =>
    ui.Gradient.linear(Offset(0, y0), Offset(0, y1), [for (final s in stops) s.$2], [for (final s in stops) s.$1]);

void _sky(_C c, double W, double H, double y1, List<(double, Color)> stops) {
  c.fillStyle = _lg(0, y1, stops);
  c.fillRect(0, 0, W, y1 + 1);
}

void _glow(_C c, double x, double y, double r, _Rgb rgb, double a) {
  if (!(r > 0)) return;
  final (red, g, b) = rgb;
  c.fillStyle = ui.Gradient.radial(Offset(x, y), r, [_rgba(red, g, b, _clamp(a)), _rgba(red, g, b, 0)]);
  c.fillRect(x - r, y - r, 2 * r, 2 * r);
}

void _disc(_C c, double x, double y, double r, Color col) {
  c.beginPath();
  c.circle(x, y, r);
  c.fillStyle = col;
  c.fill();
}

void _crescent(_C c, double x, double y, double r, double dx, double dy, Color col) {
  _disc(c, x, y, r, _rgba(210, 220, 255, 0.05)); // the dark part, barely there
  c.save();
  c.beginPath();
  c.circle(x, y, r);
  c.clip();
  c.beginPath();
  c.moveTo(x + r, y);
  c.circle(x, y, r);
  c.moveTo(x + dx * r + r, y + dy * r);
  c.circle(x + dx * r, y + dy * r, r);
  c.fillStyle = col;
  c.fill(evenOdd: true);
  c.restore();
}

/// The real moon while a scene is drawn (NightSky.paint); null: the design's moon.
({MoonState moon, bool rtl})? _real;

/// How far today's walk is while a scene is drawn (NightSky.paint); null: not known (the picker).
double? _walk;

/// How lit a light is that comes on as the walk goes from [from] to [to] (0 to 1 of the goal): fully
/// lit when the walk is not known, as in the picker.
double _byWalk(double from, [double? to]) {
  final w = _walk;
  if (w == null) return 1;
  return _clamp((w - from) / ((to ?? from + 0.06) - from));
}

/// Where the moon is: where Nūr's own sky has it (moonAt) when the real moon is known, else at the
/// design's [x], [y].
(double, double) _moonXY(double W, double H, double x, double y) {
  final m = _real;
  if (m == null) return (x, y);
  final (o, _) = moonAt(Size(W, H), 0, m.moon.altitude, rtl: m.rtl);
  return (o.dx, o.dy);
}

/// The moon: its real phase and tilt, drawn as on Nūr's own sky (paintMoon), when known; else the
/// design's full disc, or its crescent ([dx], [dy]).
void _moon(_C c, double x, double y, double r, Color col, [double? dx, double? dy]) {
  if (_real case final m?) return paintMoon(c.k, Offset(x, y), r, 0, m.moon, color: col);
  dx == null ? _disc(c, x, y, r, col) : _crescent(c, x, y, r, dx, dy!, col);
}

/// Only the moon's lit part from here on (until restore), when the real moon is known.
void _clipLit(_C c, double x, double y, double r) {
  if (_real case final m?) c.k.clipPath(moonLitPath(Offset(x, y), r, m.moon));
}

class _Star {
  _Star(this.x, this.y, this.s, this.a, this.p, this.f);
  final double x, y, s, a, p, f;
}

List<_Star> _mkStars(double Function() r, int n, double y0, double y1) => [
  for (var i = 0; i < n; i++)
    _Star(r(), y0 + (y1 - y0) * pow(r(), 1.3), pow(r(), 3) * 1.6 + 0.35, 0.35 + r() * 0.65, r() * _tau, 0.6 + r() * 2.2),
];

/// Twinkling stars. [at]: where a star is (else its x and y on the screen); [alpha]: all of them
/// fainter (reflections).
void _stars(
  _C c,
  double W,
  double H,
  List<_Star> list,
  double t, {
  double Function(_Star s)? fade,
  Offset Function(_Star s)? at,
  double alpha = 1,
}) {
  final k = W / 360;
  final paint = Paint()..blendMode = c.blend;
  for (final s in list) {
    var a = s.a * alpha * (0.7 + 0.3 * sin(t * s.f + s.p));
    if (fade != null) a *= fade(s);
    if (a <= 0.02) continue;
    paint.color = Color.fromRGBO(255, 255, 255, _clamp(a * c.globalAlpha));
    final o = at?.call(s) ?? Offset(s.x * W, s.y * H);
    final rr = max(0.35, s.s * k);
    if (rr < 0.9) {
      c.k.drawRect(Rect.fromLTRB(o.dx - rr, o.dy - rr, o.dx + rr, o.dy + rr), paint);
    } else {
      c.k.drawCircle(o, rr, paint);
    }
  }
}

double _hillY(double W, double H, double b, double amp, double f, double ph, double x) =>
    H * (b - amp * (sin(x / W * f * _tau + ph) * 0.6 + sin(x / W * f * 2.3 * _tau + ph * 1.7) * 0.4));

void _hill(_C c, double W, double H, double b, double amp, double f, double ph, Color col, [Color? rim]) {
  c.beginPath();
  c.moveTo(0, H);
  for (double x = 0; x <= W + 4; x += 4) {
    c.lineTo(x, _hillY(W, H, b, amp, f, ph, x));
  }
  c.lineTo(W, H);
  c.closePath();
  c.fillStyle = col;
  c.fill();
  if (rim != null) {
    c.beginPath();
    for (double x = 0; x <= W + 4; x += 4) {
      c.lineTo(x, _hillY(W, H, b, amp, f, ph, x));
    }
    c.strokeStyle = rim;
    c.lineWidth = max(1, W / 360);
    c.stroke();
  }
}

typedef _Pts = List<(double, double)>;

double _yAt(_Pts pts, double x) {
  for (var i = 0; i < pts.length - 1; i++) {
    final (x0, y0) = pts[i];
    final (x1, y1) = pts[i + 1];
    if (x <= x1) {
      final u = (1 - cos(_clamp((x - x0) / (x1 - x0)) * pi)) / 2;
      return y0 + (y1 - y0) * u;
    }
  }
  return pts.last.$2;
}

void _dune(_C c, double W, double H, _Pts pts, Color col, [Color? rim]) {
  void line() {
    for (double x = 0; x <= W + 3; x += 3) {
      c.lineTo(x, _yAt(pts, x / W) * H);
    }
  }

  c.beginPath();
  c.moveTo(0, H);
  line();
  c.lineTo(W, H);
  c.closePath();
  c.fillStyle = col;
  c.fill();
  if (rim != null) {
    c.beginPath();
    line();
    c.strokeStyle = rim;
    c.lineWidth = max(1, W / 300);
    c.stroke();
  }
}

/// A mountain line by midpoint displacement: 2^levels + 1 heights from -1 to 1.
List<double> _md(double Function() r, int levels, double rough) {
  var a = <double>[0, 0];
  var amp = 1.0;
  for (var l = 0; l < levels; l++) {
    final b = <double>[];
    for (var i = 0; i < a.length - 1; i++) {
      b
        ..add(a[i])
        ..add((a[i] + a[i + 1]) / 2 + (r() * 2 - 1) * amp);
    }
    b.add(a.last);
    a = b;
    amp *= rough;
  }
  final m = a.map((v) => v.abs()).reduce(max);
  final d = m == 0 ? 1 : m;
  return [for (final v in a) v / d];
}

void _ridge(_C c, double W, double H, List<double> arr, double b, double amp, Color col) {
  c.beginPath();
  c.moveTo(0, H);
  for (var i = 0; i < arr.length; i++) {
    c.lineTo(i / (arr.length - 1) * W, H * (b - amp * (arr[i] * 0.5 + 0.5)));
  }
  c.lineTo(W, H);
  c.closePath();
  c.fillStyle = col;
  c.fill();
}

void _person(_C c, double x, double y, double s, Color col) {
  c.strokeStyle = col;
  c.fillStyle = col;
  c.lineWidth = 1.6 * s;
  _disc(c, x, y - 15 * s, 1.8 * s, col);
  c.beginPath();
  c.moveTo(x, y - 13 * s);
  c.lineTo(x, y - 6 * s);
  c.moveTo(x, y - 6 * s);
  c.lineTo(x - 2.2 * s, y);
  c.moveTo(x, y - 6 * s);
  c.lineTo(x + 2.4 * s, y);
  c.moveTo(x, y - 11.5 * s);
  c.lineTo(x - 2 * s, y - 7.5 * s);
  c.moveTo(x, y - 11.5 * s);
  c.lineTo(x + 2.2 * s, y - 8 * s);
  c.stroke();
}

void _camel(_C c, double x, double y, double s, Color col) {
  c.fillStyle = col;
  c.strokeStyle = col;
  c.lineWidth = 1.6 * s;
  c.beginPath();
  for (final dx in const [-5.5, -3.5, 3.5, 5.5]) {
    c.moveTo(x + dx * s, y);
    c.lineTo(x + dx * 0.8 * s, y - 11 * s);
  }
  c.stroke();
  c.beginPath();
  c.ellipse(x, y - 13 * s, 8 * s, 4 * s, 0, 0, _tau);
  c.fill();
  c.beginPath();
  c.ellipse(x - 1 * s, y - 16.5 * s, 4.2 * s, 3.6 * s, 0, 0, _tau);
  c.fill();
  c.lineWidth = 2.2 * s;
  c.beginPath();
  c.moveTo(x + 6.5 * s, y - 14 * s);
  c.quadTo(x + 9 * s, y - 15 * s, x + 10.5 * s, y - 20 * s);
  c.stroke();
  c.beginPath();
  c.ellipse(x + 12 * s, y - 20.5 * s, 2.6 * s, 1.4 * s, 0.2, 0, _tau);
  c.fill();
}

class _Dash {
  _Dash(this.o, this.w, this.p);
  final double o, w, p;
}

List<_Dash> _dashes(double Function() r, int n) => [for (var i = 0; i < n; i++) _Dash(r() * 2 - 1, 0.4 + r() * 0.6, r() * _tau)];

/// Light laid on water: dashes widening and fading towards the viewer.
/// Light laid on water: dashes from [top] towards [bottom], as far as [reach] (0 to 1) of the way.
void _shimmer(
  _C c,
  List<_Dash> list,
  double t,
  double x,
  double top,
  double bottom,
  double spread,
  double maxW,
  Color col,
  double alpha, [
  double reach = 1,
]) {
  c.fillStyle = col;
  for (var j = 0; j < list.length; j++) {
    final s = list[j];
    final v = j / list.length, y = top + pow(v, 1.5) * (bottom - top);
    if (v > reach) break;
    final w = maxW * (0.1 + 0.9 * v) * s.w * (0.7 + 0.3 * sin(t * 1.4 + s.p));
    c.globalAlpha = alpha * (1 - v * 0.7) * (0.55 + 0.45 * sin(t * 2 + s.p)) * _clamp((reach - v) / 0.08 + 0.15);
    c.fillRect(x + s.o * spread * (0.3 + v) - w / 2, y, w, max(1, 1.4 + v * 1.6));
  }
  c.globalAlpha = 1;
}

class _Blob {
  _Blob(this.x, this.y, this.v, this.r);
  final double x, y, v, r;
}

List<_Blob> _blobs(double Function() r, int n) => [for (var i = 0; i < n; i++) _Blob(r() * 1.2, r(), 0.5 + r(), 0.3 + r() * 0.3)];

void _fog(_C c, double W, double H, List<_Blob> list, double y0, double y1, double t, double a, [_Rgb rgb = (190, 210, 235)]) {
  for (final b in list) {
    final x = (_mod(b.x + t * 0.006 * b.v, 1.4) - 0.2) * W, y = H * (y0 + (y1 - y0) * b.y);
    c.save();
    c.translate(x, y);
    c.scale(1, 0.16);
    _glow(c, 0, 0, b.r * W, rgb, a);
    c.restore();
  }
}

List<T> _slice<T>(List<T> l, int from, int to) => l.sublist(min(from, l.length), min(to, l.length));

/// The same drawing again, upside down below [h], fainter: reflections in still water.
void _mirror(_C c, double W, double H, double h, double alpha, void Function() draw) {
  c.save();
  c.beginPath();
  c.rect(0, h, W, H - h);
  c.clip();
  c.globalAlpha = alpha;
  c.translate(0, 2 * h);
  c.scale(1, -1);
  draw();
  c.restore();
}

// Small things some scenes are made of.
class _Bl {
  _Bl(this.u, this.o, this.r, this.a, this.flag);
  final double u, o, r, a;
  final bool flag;
}

class _Tree {
  _Tree(this.x, this.h);
  final double x, h;
}

class _Win {
  _Win(this.x, this.y, this.h, this.p, this.f);
  final double x, y, h, p, f;
}

class _Bird {
  _Bird(this.x, this.y, this.s, this.p, this.v);
  final double x, y, s, p, v;
}

class _Reed {
  _Reed(this.x, this.h, this.b, this.p, this.head);
  final double x, h, b, p;
  final bool head;
}

class _Spot {
  _Spot(this.x, this.y, this.r);
  final double x, y, r;
}

class _Flake {
  _Flake(this.x, this.y, this.s, this.v, this.p);
  final double x, y, s, v, p;
}

class _Spark {
  _Spark(this.p, this.v, this.x);
  final double p, v, x;
}

// ---------------------------------------------------------------------------------------------
// The skies, in the design's order.

final List<NightSky> nightSkies = [
  NightSky(
    'moon-path',
    'Moon path',
    'A full moon over a calm sea, and a small sail on the horizon. As you walk, the moon\'s light on the water reaches out to you.',
    (r) => {'st': _mkStars(r, 240, 0, 0.62), 'dash': _dashes(r, 46)},
    (c, W, H, t, d) {
      final k = W / 360, h = H * 0.64, mr = 34 * k;
      final (mx, my) = _moonXY(W, H, W * 0.5, H * 0.4);
      _sky(c, W, H, h, [(0, _h(0x070b22)), (0.6, _h(0x1a2452)), (1, _h(0x3a4a8a))]);
      _glow(c, mx, my, W * 0.8, (150, 170, 255), 0.3);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp(_hypot(s.x * W - mx, s.y * H - my) / (W * 0.4)));
      _glow(c, mx, my, mr * 2.4, (230, 236, 255), 0.35);
      _moon(c, mx, my, mr, _h(0xf4f6ff));
      c.fillStyle = _lg(h, H, [(0, _h(0x28356e)), (0.25, _h(0x18214a)), (1, _h(0x080c22))]);
      c.fillRect(0, h, W, H - h);
      c.strokeStyle = _rgba(170, 190, 255, 0.12);
      c.lineWidth = max(0.7, k * 0.9);
      for (var i = 0; i < 26; i++) {
        final v = i / 26, y = h + pow(v, 1.7) * (H - h);
        c.beginPath();
        for (double x = 0; x <= W + 6; x += 6) {
          c.lineTo(x, y + sin(x / k * 0.05 * (1 - v * 0.6) + i * 1.3 + t * 0.6) * (1 + v * 3) * k);
        }
        c.stroke();
      }
      // The moon's light on the water: a glint on the horizon, reaching the shore as you walk.
      _shimmer(c, d['dash'], t, mx, h + 3 * k, H * 0.97, W * 0.04, W * 0.36, _h(0xe6ecff), 0.8, 0.12 + 0.88 * _byWalk(0, 1));
      final bx = W * 0.8, by = h;
      c.fillStyle = _h(0x0a0f26);
      c.beginPath();
      c.moveTo(bx - 16 * k, by - 2 * k);
      c.lineTo(bx + 16 * k, by - 2 * k);
      c.lineTo(bx + 11 * k, by + 3 * k);
      c.lineTo(bx - 12 * k, by + 3 * k);
      c.fill();
      c.beginPath();
      c.moveTo(bx - 1 * k, by - 4 * k);
      c.lineTo(bx - 1 * k, by - 46 * k);
      c.lineTo(bx + 16 * k, by - 4 * k);
      c.fill();
      c.beginPath();
      c.moveTo(bx - 4 * k, by - 4 * k);
      c.lineTo(bx - 4 * k, by - 36 * k);
      c.lineTo(bx - 14 * k, by - 4 * k);
      c.fill();
    },
  ),
  NightSky(
    'acacia',
    'Acacia',
    'A lone acacia on the savanna under the Milky Way, its band of light crossing the whole sky.',
    (r) => {
      'st': _mkStars(r, 200, 0, 0.75),
      'band': [
        for (var i = 0; i < 700; i++) _Star(r(), _gauss(r) * 0.09, pow(r(), 4) * 1.2 + 0.3, 0.2 + r() * 0.6, r() * _tau, 0.5 + r() * 2),
      ],
      'bl': [for (var i = 0; i < 18; i++) _Bl(r(), _gauss(r) * 0.05, 0.12 + r() * 0.16, 0.5 + r() * 0.5, r() < 0.35)],
    },
    (c, W, H, t, d) {
      final k = W / 360;
      _sky(c, W, H, H, [(0, _h(0x05061a)), (0.5, _h(0x15143a)), (0.72, _h(0x251f4a)), (1, _h(0x120e22))]);
      final ax = W * 1.1, ay = H * 0.26, bx = -W * 0.15, by = H * 0.62, L = _hypot(bx - ax, by - ay);
      final nx = -(by - ay) / L, ny = (bx - ax) / L;
      Offset at(double u, double o) => Offset(ax + (bx - ax) * u + nx * o * W * 2.2, ay + (by - ay) * u + ny * o * W * 2.2);
      c.blend = _plus;
      for (final b in d['bl'] as List<_Bl>) {
        final p = at(b.u, b.o);
        _glow(c, p.dx, p.dy, b.r * W, b.flag ? (200, 140, 220) : (120, 100, 210), 0.1 * b.a * (0.85 + 0.15 * sin(t * 0.4 + b.u * 9)));
      }
      c.blend = _over;
      _stars(c, W, H, d['st'], t);
      _stars(c, W, H, d['band'], t, at: (s) => at(s.x, s.y));
      _hill(c, W, H, 0.7, 0.02, 1.2, 0.4, _h(0x171330), _rgba(190, 170, 255, 0.14));
      _hill(c, W, H, 0.8, 0.02, 0.9, 2.1, _h(0x0e0b1e), _rgba(190, 170, 255, 0.09));
      _hill(c, W, H, 0.9, 0.014, 0.7, 4.0, _h(0x08060f));
      final tx = W * 0.3, ty = _hillY(W, H, 0.7, 0.02, 1.2, 0.4, W * 0.3) + 6 * k, cy = ty - 122 * k, col = _h(0x06050c);
      c.strokeStyle = col;
      c.lineWidth = 7 * k;
      c.beginPath();
      c.moveTo(tx, ty);
      c.quadTo(tx + 5 * k, ty - 50 * k, tx, ty - 92 * k);
      c.stroke();
      c.lineWidth = 3.4 * k;
      for (final dx in const [-120, -75, -30, 15, 65, 112]) {
        c.beginPath();
        c.moveTo(tx, ty - 90 * k);
        c.quadTo(tx + dx * 0.25 * k, ty - 104 * k, tx + dx * k, cy + 6 * k);
        c.stroke();
      }
      const can = [
        (-60.0, -2.0, 95.0, 13.0),
        (10.0, -9.0, 110.0, 15.0),
        (78.0, 0.0, 80.0, 12.0),
        (-20.0, 6.0, 130.0, 10.0),
        (-115.0, 4.0, 40.0, 8.0),
        (128.0, 6.0, 34.0, 7.0),
      ];
      c.fillStyle = col;
      for (final (dx, dy, rx, ry) in can) {
        c.beginPath();
        c.ellipse(tx + dx * k, cy + dy * k, rx * k, ry * k, 0, 0, _tau);
        c.fill();
      }
      c.strokeStyle = _rgba(225, 215, 255, 0.28);
      c.lineWidth = max(0.7, 0.9 * k);
      for (final (dx, dy, rx, ry) in can) {
        for (final f in const [0.92, 0.6]) {
          c.beginPath();
          c.ellipse(tx + dx * k, cy + (dy + 1.5) * k, rx * f * k, ry * f * k, 0, pi * 1.12, pi * 1.88);
          c.stroke();
        }
      }
    },
  ),
  NightSky(
    'dunes',
    'Dunes',
    'Desert dunes after sunset, a young crescent above and a small caravan walking the far crest.',
    (r) => {'st': _mkStars(r, 200, 0, 0.66)},
    (c, W, H, t, d) {
      final k = W / 360;
      _sky(c, W, H, H, [(0, _h(0x0b0a24)), (0.45, _h(0x241d4c)), (0.64, _h(0x5a4270)), (0.74, _h(0x8a5f78))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.68 - s.y) / 0.22));
      final (mx, my) = _moonXY(W, H, W * 0.76, H * 0.17);
      _glow(c, mx, my, 90 * k, (255, 230, 200), 0.16);
      _moon(c, mx, my, 16 * k, _h(0xfff0dc), -0.4, -0.3);
      const far = [(0.0, .66), (.2, .62), (.42, .655), (.62, .6), (.85, .645), (1.0, .63)];
      _dune(c, W, H, far, _h(0x3a2b52), _rgba(255, 200, 180, 0.2));
      for (final (x, camel) in const [(0.565, true), (0.6, true), (0.635, true), (0.668, false)]) {
        final y = _yAt(far, x) * H + 1;
        camel ? _camel(c, x * W, y, 0.75 * k, _h(0x1a1128)) : _person(c, x * W, y, 0.75 * k, _h(0x1a1128));
      }
      _dune(c, W, H, const [(0.0, .74), (.25, .69), (.5, .73), (.72, .7), (1.0, .75)], _h(0x251b3b), _rgba(255, 200, 180, 0.13));
      _dune(c, W, H, const [(0.0, .86), (.3, .8), (.55, .84), (.8, .79), (1.0, .83)], _h(0x130e21), _rgba(255, 200, 180, 0.08));
    },
  ),
  NightSky(
    'mountain-lake',
    'Mountain lake',
    'Ridge after ridge fading into blue, mist resting between them, and the mountains held again in a still lake.',
    (r) => {
      'st': _mkStars(r, 220, 0, 0.52),
      'rg': [for (var i = 0; i < 4; i++) _md(r, 7, 0.55)],
      'mist': _blobs(r, 7),
      'dash': _dashes(r, 30),
    },
    (c, W, H, t, d) {
      final k = W / 360, h = H * 0.66;
      final rg = d['rg'] as List<List<double>>, mist = d['mist'] as List<_Blob>;
      _sky(c, W, H, h, [(0, _h(0x06101f)), (0.72, _h(0x173058)), (1, _h(0x3b5c8c))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.52 - s.y) / 0.2));
      final (mx, my) = _moonXY(W, H, W * 0.22, H * 0.16);
      _glow(c, mx, my, 80 * k, (200, 215, 255), 0.2);
      _moon(c, mx, my, 13 * k, _h(0xeef2ff), 1.35, 0);
      final cfg = [(0.5, 0.09, _h(0x2a4470)), (0.55, 0.07, _h(0x1d3358)), (0.6, 0.05, _h(0x142744)), (0.655, 0.035, _h(0x0c1a31))];
      for (var i = 0; i < cfg.length; i++) {
        final (b, a, col) = cfg[i];
        _ridge(c, W, H, rg[i], b, a, col);
        if (i < 3) _fog(c, W, H, _slice(mist, i * 2, i * 2 + 3), b - 0.01, b + 0.02, t, 0.16);
      }
      c.fillStyle = _lg(h, H, [(0, _h(0x1b3256)), (1, _h(0x060d1c))]);
      c.fillRect(0, h, W, H - h);
      _mirror(c, W, H, h, 0.35, () {
        _ridge(c, W, H, rg[2], 0.6, 0.05, _h(0x2a4470));
        _ridge(c, W, H, rg[3], 0.655, 0.035, _h(0x1d3358));
      });
      _shimmer(c, d['dash'], t, mx, h + 4 * k, H * 0.95, W * 0.03, W * 0.2, _h(0xdfe8ff), 0.5);
      c.strokeStyle = _rgba(190, 210, 255, 0.08);
      c.lineWidth = 1;
      for (var i = 1; i < 14; i++) {
        final y = h + pow(i / 14, 1.6) * (H - h);
        c.beginPath();
        c.moveTo(0, y);
        c.lineTo(W, y + sin(t * 0.5 + i) * k);
        c.stroke();
      }
    },
  ),
  NightSky(
    'pine-fog',
    'Pine fog',
    'Rows of pines under a large moon, with fog lying between the rows like breath.',
    (r) => {
      'st': _mkStars(r, 140, 0, 0.5),
      'rows': [
        for (var i = 0; i < 3; i++) [for (var j = 0; j < 22 - i * 5; j++) _Tree((j + r() * 0.8) / (22 - i * 5), 0.06 + r() * 0.05)],
      ],
      'fog': _blobs(r, 8),
    },
    (c, W, H, t, d) {
      final k = W / 360;
      final (mx, my) = _moonXY(W, H, W * 0.68, H * 0.22);
      final trees = d['rows'] as List<List<_Tree>>, fog = d['fog'] as List<_Blob>;
      _sky(c, W, H, H, [(0, _h(0x08131e)), (0.55, _h(0x1c3242)), (0.75, _h(0x3a5868))]);
      _glow(c, mx, my, W * 0.7, (200, 225, 235), 0.22);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp(_hypot(s.x * W - mx, s.y * H - my) / (W * 0.35)));
      _glow(c, mx, my, 90 * k, (235, 245, 245), 0.3);
      _moon(c, mx, my, 38 * k, _h(0xeef6f6));
      final rows = [(0.62, 0.8, _h(0x2a4656)), (0.72, 1.15, _h(0x18303e)), (0.85, 1.6, _h(0x0a1820))];
      for (var i = 0; i < rows.length; i++) {
        final (b, sc, col) = rows[i];
        _hill(c, W, H, b, 0.008, 0.8, i * 1.7, col);
        c.fillStyle = col;
        for (final tr in trees[i]) {
          final x = tr.x * W, yb = _hillY(W, H, b, 0.008, 0.8, i * 1.7, x) + 2, h = tr.h * H * sc * 0.75, w = h * 0.42;
          for (var j = 0; j < 3; j++) {
            final ty = yb - h + j * h * 0.27, tw = w * (0.5 + j * 0.3);
            c.beginPath();
            c.moveTo(x, ty);
            c.lineTo(x - tw / 2, ty + h * 0.42);
            c.lineTo(x + tw / 2, ty + h * 0.42);
            c.fill();
          }
        }
        if (i < 2) _fog(c, W, H, _slice(fog, i * 4, i * 4 + 4), b + 0.01, b + 0.05, t, 0.2);
      }
    },
  ),
  NightSky(
    'old-city',
    'Old city',
    'Domes and minarets of an old town against the last afterglow, a thin crescent above. As you walk, its windows light up one by one.',
    (r) {
      // (kind, x, width, height, dome radius)
      const els = [
        ('box', 0.0, .12, .07, 0.0),
        ('box', .1, .08, .1, 0.0),
        ('min', .2, 0.0, .26, 0.0),
        ('dome', .23, .2, .09, .085),
        ('min', .45, 0.0, .3, 0.0),
        ('box', .47, .1, .08, 0.0),
        ('dome', .56, .12, .07, .05),
        ('box', .69, .12, .11, 0.0),
        ('dome', .8, .1, .06, .04),
        ('min', .84, 0.0, .2, 0.0),
        ('box', .9, .12, .085, 0.0),
      ];
      final win = <_Win>[];
      for (final (kind, x, w, h, _) in els) {
        if (kind == 'min') continue;
        for (var i = 0; i < 3; i++) {
          if (r() < 0.75) win.add(_Win(x + 0.015 + r() * (w - 0.03), 0.2 + r() * 0.6, h, r() * _tau, r() < 0.3 ? 0.4 + r() : 0));
        }
      }
      return {'st': _mkStars(r, 150, 0, 0.5), 'els': els, 'win': win};
    },
    (c, W, H, t, d) {
      final k = W / 360, base = H * 0.76, col = _h(0x120e26);
      _sky(c, W, H, base, [(0, _h(0x090c26)), (0.5, _h(0x27265a)), (0.78, _h(0x6a4876)), (1, _h(0xc27a68))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.48 - s.y) / 0.2));
      final (mx, my) = _moonXY(W, H, W * 0.8, H * 0.2);
      _glow(c, mx, my, 70 * k, (255, 230, 210), 0.14);
      _moon(c, mx, my, 12 * k, _h(0xfff0e0), -0.45, -0.25);
      c.fillStyle = col;
      for (final (kind, x, w, h, dr) in d['els'] as List<(String, double, double, double, double)>) {
        final X = x * W, wd = w * W, hh = h * H;
        if (kind == 'box') c.fillRect(X, base - hh, wd, hh + 1);
        if (kind == 'dome') {
          c.fillRect(X, base - hh, wd, hh + 1);
          final cx = X + wd / 2, R = dr * W;
          c.beginPath();
          c.ellipse(cx, base - hh, R, R * 1.05, 0, pi, _tau);
          c.fill();
          c.fillRect(cx - 0.8 * k, base - hh - R * 1.05 - 10 * k, 1.6 * k, 10 * k);
          _disc(c, cx, base - hh - R * 1.05 - 5 * k, 2 * k, col);
        }
        if (kind == 'min') {
          final sw = 8 * k, top = base - hh;
          c.fillRect(X - sw / 2, top + hh * 0.25, sw, hh * 0.75 + 1);
          c.fillRect(X - sw * 0.85, top + hh * 0.23, sw * 1.7, 3 * k);
          c.fillRect(X - sw * 0.38, top + hh * 0.08, sw * 0.76, hh * 0.17);
          c.beginPath();
          c.moveTo(X - sw * 0.5, top + hh * 0.09);
          c.quadTo(X - sw * 0.4, top, X, top - 8 * k);
          c.quadTo(X + sw * 0.4, top, X + sw * 0.5, top + hh * 0.09);
          c.fill();
        }
      }
      for (final w in d['win'] as List<_Win>) {
        // Each window comes on at its own point of the walk (from its random phase): all by the goal.
        final on = _byWalk(w.p / _tau * 0.94);
        if (on <= 0) continue;
        _glow(c, w.x * W + 1.2 * k, base - w.h * H * w.y - 1.3 * k, 9 * k, (255, 196, 120), 0.22 * on);
        c.globalAlpha = on * (w.f != 0 ? 0.55 + 0.45 * sin(t * w.f + w.p) : 0.9);
        c.fillStyle = _h(0xffc478);
        c.fillRect(w.x * W, base - w.h * H * w.y - 3 * k, 2.4 * k, 3.4 * k);
      }
      c.globalAlpha = 1;
      c.fillStyle = _h(0x0b0819);
      c.fillRect(0, base, W, H - base);
      c.fillStyle = _lg(base, H, [(0, _rgba(194, 122, 104, 0.10)), (1, _rgba(194, 122, 104, 0))]);
      c.fillRect(0, base, W, H - base);
    },
  ),
  NightSky(
    'oasis',
    'Oasis',
    'Palms around a still pool among low dunes, the crescent and the stars repeated in the water. As you walk, lanterns come on round the pool.',
    (r) => {'st': _mkStars(r, 240, 0, 0.62), 'dash': _dashes(r, 18), 'pool': _dashes(r, 24)},
    (c, W, H, t, d) {
      final k = W / 360;
      _sky(c, W, H, H * 0.76, [(0, _h(0x06111d)), (0.72, _h(0x123048)), (1, _h(0x23506a))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.66 - s.y) / 0.2));
      final (mx, my) = _moonXY(W, H, W * 0.3, H * 0.18);
      _glow(c, mx, my, 80 * k, (210, 235, 255), 0.16);
      _moon(c, mx, my, 14 * k, _h(0xf2f8ff), -0.42, -0.2);
      _dune(c, W, H, const [(0.0, .7), (.3, .67), (.6, .705), (1.0, .68)], _h(0x123040), _rgba(200, 230, 255, 0.08));
      _dune(c, W, H, const [(0.0, .77), (.5, .755), (1.0, .775)], _h(0x0a1d28));
      final px = W * 0.5, py = H * 0.81, rx = W * 0.36, ry = H * 0.045;
      c.save();
      c.beginPath();
      c.ellipse(px, py, rx, ry, 0, 0, _tau);
      c.fillStyle = _lg(py - ry, py + ry, [(0, _h(0x23506a)), (1, _h(0x0d2738))]);
      c.fill();
      c.clip();
      _shimmer(c, d['dash'], t, mx, py - ry + 2 * k, py + ry, W * 0.02, W * 0.12, _h(0xeaf4ff), 0.7);
      c.fillStyle = _rgba(200, 230, 255, 0.12);
      final pool = d['pool'] as List<_Dash>;
      for (var j = 0; j < pool.length; j++) {
        final s = pool[j];
        c.fillRect(px + s.o * rx * 0.8, py - ry + (j / 24) * 2 * ry, rx * 0.3 * s.w * (0.6 + 0.4 * sin(t + s.p)), 1);
      }
      // Lanterns round the pool, one more lit for each part of the walk, their light in the water.
      for (var i = 0; i < 7; i++) {
        final on = _byWalk(const [0.0, 0.5, 0.25, 0.75, 0.12, 0.62, 0.88][i]);
        if (on <= 0) continue;
        final a = pi * (0.08 + 0.84 * i / 6), lx = px - cos(a) * rx * 0.97, ly = py + sin(a) * ry * 0.9;
        _glow(c, lx, ly + 7 * k, 12 * k, (255, 196, 120), 0.35 * on);
      }
      c.restore();
      for (var i = 0; i < 7; i++) {
        final on = _byWalk(const [0.0, 0.5, 0.25, 0.75, 0.12, 0.62, 0.88][i]);
        if (on <= 0) continue;
        final a = pi * (0.08 + 0.84 * i / 6), lx = px - cos(a) * rx * 0.97, ly = py + sin(a) * ry * 0.9 - 3 * k;
        final flicker = 0.85 + 0.15 * sin(t * 3 + i * 1.7);
        _glow(c, lx, ly, 16 * k, (255, 190, 110), 0.45 * on * flicker);
        _disc(c, lx, ly, 1.8 * k, Color.fromRGBO(255, 222, 160, on));
      }
      c.fillStyle = _h(0x050f16);
      c.fillRect(0, H * 0.86, W, H * 0.14);
      for (final (x, b, hh, lean) in const [(.13, .79, .27, 0.13), (.23, .78, .19, -0.06), (.83, .79, .25, -0.13), (.92, .8, .15, 0.05)]) {
        final X = x * W, Y = b * H, L = hh * H, tx = X + lean * L, ty = Y - L, col = _h(0x06121a);
        c.strokeStyle = col;
        c.lineWidth = 4.5 * k;
        c.beginPath();
        c.moveTo(X, Y);
        c.quadTo(X + lean * L * 0.15, Y - L * 0.5, tx, ty);
        c.stroke();
        c.fillStyle = col;
        for (var i = 0; i < 9; i++) {
          final a = -pi + i * pi / 8 + 0.15 * sin(t * 0.6 + i), F = 40 * k * (0.75 + 0.25 * sin(i * 2.1));
          final ex = tx + cos(a) * F, ey = ty + sin(a) * F * 0.45 + F * 0.42, cx = tx + cos(a) * F * 0.55, cy = ty - F * 0.28;
          c.beginPath();
          c.moveTo(tx, ty);
          c.quadTo(cx, cy - 4 * k, ex, ey);
          c.quadTo(cx, cy + 6 * k, tx, ty + 2 * k);
          c.fill();
        }
      }
    },
  ),
  NightSky(
    'aurora',
    'Aurora',
    'Green light moving over snowy hills, a few pines and one warm window below.',
    (r) => {
      'st': _mkStars(r, 260, 0, 0.7),
      'pines': [for (var i = 0; i < 12; i++) _Tree(0.05 + r() * 0.9, 0.6 + r() * 0.6)],
    },
    (c, W, H, t, d) {
      final k = W / 360;
      _sky(c, W, H, H, [(0, _h(0x030a14)), (0.55, _h(0x0a2030)), (0.72, _h(0x143646))]);
      _stars(c, W, H, d['st'], t);
      // The curtains: each a band rising from a waving line, brightest at its foot where its folds catch
      // the light, fading upwards, and softly just below the foot. One mesh each, its colours blended
      // smoothly between its points: no strips, and no blur (light work for the phone, 30 times a second).
      const n = 48;
      for (final (y, amp, f, ph, len, (red, g, b)) in const [
        (.3, .05, 1.6, 0.0, .17, (80, 255, 170)),
        (.24, .04, 2.3, 2.0, .12, (90, 220, 210)),
        (.36, .03, 1.1, 4.0, .1, (160, 120, 255)),
      ]) {
        final points = Float32List(6 * (n + 1)), colors = Int32List(3 * (n + 1)), corners = Uint16List(12 * n);
        final clear = _rgba(red, g, b, 0).toARGB32();
        for (var j = 0; j <= n; j++) {
          final x = W * j / n;
          final base = H * (y + amp * sin(x / W * f * _tau + ph + t * 0.12));
          final i = 0.5 + 0.5 * sin(x / W * 13 + ph * 3 + t * 0.35), L = H * len * (0.6 + 0.4 * i);
          points.setAll(6 * j, [x, base - L, x, base, x, base + 3 * k]); // its top, its foot, just below
          colors.setAll(3 * j, [clear, _rgba(red, g, b, (0.22 * i + 0.04) * c.globalAlpha).toARGB32(), clear]);
          if (j > 0) {
            final (p, q) = (3 * (j - 1), 3 * j); // this column and the one before, two squares between them
            corners.setAll(12 * (j - 1), [p, q, p + 1, q, q + 1, p + 1, p + 1, q + 1, p + 2, q + 1, q + 2, p + 2]);
          }
        }
        c.k.drawVertices(
          ui.Vertices.raw(VertexMode.triangles, points, colors: colors, indices: corners),
          BlendMode.dst, // the points' own colours
          Paint()..blendMode = _plus,
        );
      }
      _hill(c, W, H, 0.7, 0.03, 0.9, 0.5, _h(0x4d6a85), _rgba(255, 255, 255, 0.18));
      c.fillStyle = _h(0x16283a);
      for (final p in d['pines'] as List<_Tree>) {
        final x = p.x * W, yb = _hillY(W, H, 0.78, 0.03, 0.7, 1.9, x) + 2, h = 34 * k * p.h;
        c.beginPath();
        c.moveTo(x, yb - h);
        c.lineTo(x - h * 0.22, yb);
        c.lineTo(x + h * 0.22, yb);
        c.fill();
      }
      _hill(c, W, H, 0.78, 0.03, 0.7, 1.9, _h(0x34506a), _rgba(255, 255, 255, 0.12));
      final cx = W * 0.66, cy = _hillY(W, H, 0.78, 0.03, 0.7, 1.9, cx) + 3 * k;
      c.fillStyle = _h(0x1a2a3a);
      c.fillRect(cx - 14 * k, cy - 14 * k, 28 * k, 14 * k);
      c.beginPath();
      c.moveTo(cx - 18 * k, cy - 13 * k);
      c.lineTo(cx, cy - 26 * k);
      c.lineTo(cx + 18 * k, cy - 13 * k);
      c.fillStyle = _h(0xdfe8f2);
      c.fill();
      _glow(c, cx + 5 * k, cy - 7 * k, 20 * k, (255, 196, 120), 0.3 + 0.05 * sin(t * 2));
      c.fillStyle = _h(0xffc478);
      c.fillRect(cx + 2 * k, cy - 10 * k, 6 * k, 5 * k);
      _hill(c, W, H, 0.88, 0.025, 0.6, 3.1, _h(0x22384e), _rgba(255, 255, 255, 0.08));
      _glow(c, W * 0.5, H * 0.7, W * 0.8, (80, 255, 170), 0.05);
    },
  ),
  NightSky(
    'first-light',
    'First light',
    'Before sunrise: the horizon warming, the morning star, an old crescent low in the east and birds already up.',
    (r) => {
      'st': _mkStars(r, 160, 0, 0.42),
      'birds': [for (var i = 0; i < 6; i++) _Bird(r(), 0.42 + r() * 0.14, 0.7 + r() * 0.6, r() * _tau, 0.7 + r() * 0.6)],
    },
    (c, W, H, t, d) {
      final k = W / 360;
      _sky(c, W, H, H, [(0, _h(0x0a1230)), (0.4, _h(0x28306c)), (0.56, _h(0x7a5a92)), (0.64, _h(0xe8907a)), (0.69, _h(0xffc68a))]);
      _glow(c, W * 0.6, H * 0.69, W * 0.75, (255, 190, 130), 0.3);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.42 - s.y) / 0.25));
      _glow(c, W * 0.28, H * 0.33, 18 * k, (255, 250, 235), 0.5);
      _disc(c, W * 0.28, H * 0.33, 2.2 * k, _h(0xfffaf0));
      final (mx, my) = _moonXY(W, H, W * 0.68, H * 0.52);
      _moon(c, mx, my, 11 * k, _h(0xfff4e6), -0.12, -0.42);
      _hill(c, W, H, 0.68, 0.02, 0.8, 0.2, _h(0x5a3f63), _rgba(255, 200, 160, 0.22));
      _hill(c, W, H, 0.74, 0.025, 0.7, 1.3, _h(0x3d2b4c), _rgba(255, 190, 150, 0.14));
      for (var i = 1; i < 4; i++) {
        c.beginPath();
        for (double x = 0; x <= W + 4; x += 4) {
          c.lineTo(x, _hillY(W, H, 0.74 + i * 0.018, 0.025, 0.7, 1.3, x));
        }
        c.strokeStyle = _rgba(255, 190, 150, 0.09);
        c.lineWidth = 1;
        c.stroke();
      }
      _hill(c, W, H, 0.82, 0.03, 0.6, 2.4, _h(0x271c36), _rgba(255, 190, 150, 0.1));
      for (var i = 1; i < 4; i++) {
        c.beginPath();
        for (double x = 0; x <= W + 4; x += 4) {
          c.lineTo(x, _hillY(W, H, 0.82 + i * 0.02, 0.03, 0.6, 2.4, x));
        }
        c.strokeStyle = _rgba(255, 190, 150, 0.07);
        c.stroke();
      }
      _hill(c, W, H, 0.92, 0.02, 0.5, 3.5, _h(0x150f20));
      c.strokeStyle = _h(0x2a1d3a);
      c.lineWidth = 1.3 * k;
      for (final b in d['birds'] as List<_Bird>) {
        final x = (_mod(b.x + t * 0.008 * b.v, 1.2) - 0.1) * W, y = b.y * H + sin(t + b.p) * 2 * k;
        final w = 5 * k * b.s, fl = sin(t * 4 * b.v + b.p) * 2 * k;
        c.beginPath();
        c.moveTo(x - w, y - 2 * k + fl);
        c.quadTo(x - w * 0.4, y - w * 0.5, x, y);
        c.quadTo(x + w * 0.4, y - w * 0.5, x + w, y - 2 * k + fl);
        c.stroke();
      }
    },
  ),
  NightSky(
    'reed-lake',
    'Reed lake',
    'A still lake with reeds at its edges, the crescent and every star held again in the water.',
    (r) => {
      'st': _mkStars(r, 230, 0, 0.58),
      'dash': _dashes(r, 30),
      'reeds': [
        for (var i = 0; i < 70; i++)
          () {
            final side = r() < 0.5;
            return _Reed(side ? r() * 0.3 : 0.72 + r() * 0.3, 0.08 + r() * 0.14, r() * 2 - 1, r() * _tau, r() < 0.3);
          }(),
      ],
    },
    (c, W, H, t, d) {
      final k = W / 360, h = H * 0.6;
      final (mx, my) = _moonXY(W, H, W * 0.66, H * 0.2);
      _sky(c, W, H, h, [(0, _h(0x050b1c)), (0.7, _h(0x142650)), (1, _h(0x29417a))]);
      _stars(c, W, H, d['st'], t);
      _glow(c, mx, my, 80 * k, (210, 225, 255), 0.18);
      _moon(c, mx, my, 15 * k, _h(0xf2f6ff), -0.42, -0.22);
      _hill(c, W, H, 0.6, 0.006, 2.2, 0.3, _h(0x0a1430));
      c.fillStyle = _lg(h, H, [(0, _h(0x1b2f5e)), (1, _h(0x040817))]);
      c.fillRect(0, H * 0.606, W, H);
      _stars(c, W, H, d['st'], t, alpha: 0.32, at: (s) => Offset((s.x + sin(t * 0.8 + s.p) * 0.002) * W, (2 * 0.606 - s.y) * H));
      _shimmer(c, d['dash'], t, mx, H * 0.62, H * 0.95, W * 0.03, W * 0.16, _h(0xe6eeff), 0.35);
      c.strokeStyle = _rgba(180, 200, 255, 0.07);
      c.lineWidth = 1;
      for (var i = 1; i < 12; i++) {
        final y = H * 0.606 + pow(i / 12, 1.6) * (H - H * 0.606);
        c.beginPath();
        c.moveTo(0, y);
        c.lineTo(W, y + sin(t * 0.4 + i) * k);
        c.stroke();
      }
      c.strokeStyle = _h(0x02050c);
      c.fillStyle = _h(0x02050c);
      c.lineWidth = max(1, 1.5 * k);
      for (final q in d['reeds'] as List<_Reed>) {
        final x = q.x * W, y = H + 2, L = q.h * H, sw = (q.b * 10 + 3 * sin(t * 0.7 + q.p)) * k;
        c.beginPath();
        c.moveTo(x, y);
        c.quadTo(x + sw * 0.2, y - L * 0.6, x + sw, y - L);
        c.stroke();
        if (q.head) {
          c.beginPath();
          c.ellipse(x + sw * 0.94, y - L * 0.92, 2.2 * k, 7 * k, sw / L, 0, _tau);
          c.fill();
        }
      }
    },
  ),
  NightSky(
    'open-plain',
    'Open plain',
    'A low horizon and a sky that takes everything, the Milky Way arching from one edge of the land to the other.',
    (r) => {
      'st': _mkStars(r, 260, 0, 0.84),
      'band': [
        for (var i = 0; i < 800; i++) _Star(r(), _gauss(r) * 0.07, pow(r(), 4) * 1.2 + 0.3, 0.2 + r() * 0.6, r() * _tau, 0.5 + r() * 2),
      ],
      'bl': [for (var i = 0; i < 22; i++) _Bl(r(), _gauss(r) * 0.035, 0.09 + r() * 0.12, 1, r() < 0.3)],
    },
    (c, W, H, t, d) {
      const hz = 0.86;
      _sky(c, W, H, H * hz, [(0, _h(0x03040e)), (0.6, _h(0x0f1430)), (0.95, _h(0x1f2448)), (1, _h(0x2d2f55))]);
      c.fillStyle = _lg(H * 0.76, H * hz, [(0, _rgba(90, 150, 130, 0)), (1, _rgba(90, 150, 130, 0.1))]);
      c.fillRect(0, H * 0.76, W, H * (hz - 0.76));
      Offset at(double u, double o) {
        final a = pi * (1.02 + 0.96 * u), rr = 1 + o * 2;
        return Offset(W * 0.5 + cos(a) * W * 0.62 * rr, H * hz + sin(a) * H * 0.64 * rr);
      }

      c.blend = _plus;
      for (final b in d['bl'] as List<_Bl>) {
        final p = at(b.u, b.o);
        _glow(c, p.dx, p.dy, b.r * W, b.flag ? (210, 170, 200) : (150, 150, 230), 0.09);
      }
      c.blend = _over;
      _stars(c, W, H, d['st'], t);
      _stars(c, W, H, d['band'], t, at: (s) => at(s.x, s.y));
      _hill(c, W, H, hz, 0.006, 1.5, 0.2, _h(0x0a0b16), _rgba(200, 200, 255, 0.12));
      _hill(c, W, H, 0.93, 0.005, 1.1, 2.4, _h(0x05060c));
    },
  ),
  NightSky(
    'quiet-bay',
    'Quiet bay',
    'A sheltered bay just after sunset, two headlands, a low crescent and the last warm light on the water.',
    (r) => {'st': _mkStars(r, 110, 0, 0.42), 'dash': _dashes(r, 30), 'warm': _dashes(r, 22)},
    (c, W, H, t, d) {
      final k = W / 360, h = H * 0.64;
      final (mx, my) = _moonXY(W, H, W * 0.6, H * 0.43);
      _sky(c, W, H, h, [(0, _h(0x0a1630)), (0.55, _h(0x1d3a5c)), (0.85, _h(0x3f6f80)), (1, _h(0xd99a6a))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.44 - s.y) / 0.2));
      _glow(c, mx, my, 50 * k, (255, 230, 200), 0.16);
      _moon(c, mx, my, 10 * k, _h(0xfff3e4), -0.45, -0.3);
      void head(_Pts pts, Color col) {
        c.beginPath();
        c.moveTo(pts.first.$1 * W, h);
        for (var x = pts.first.$1; x <= pts.last.$1 + 0.001; x += 0.005) {
          c.lineTo(x * W, _yAt(pts, x) * H);
        }
        c.lineTo(pts.last.$1 * W, h);
        c.closePath();
        c.fillStyle = col;
        c.fill();
      }

      void draw() {
        head(const [(0.18, .64), (.3, .615), (.45, .64)], _h(0x1a2c44));
        head(const [(0.0, .5), (.12, .52), (.25, .58), (.4, .64)], _h(0x0b1626));
        head(const [(.66, .64), (.8, .58), (.92, .55), (1.0, .54)], _h(0x0b1626));
      }

      draw();
      c.fillStyle = _lg(h, H, [(0, _h(0x2c5468)), (1, _h(0x07101c))]);
      c.fillRect(0, h, W, H - h);
      _mirror(c, W, H, h, 0.5, draw);
      _shimmer(c, d['warm'], t, W * 0.55, h + 2 * k, H * 0.8, W * 0.08, W * 0.3, _h(0xf0b088), 0.3);
      _shimmer(c, d['dash'], t, mx, h + 4 * k, H * 0.95, W * 0.02, W * 0.1, _h(0xfff3e4), 0.45);
    },
  ),
  NightSky(
    'highlands',
    'Highlands',
    'Soft ridges folding into the distance in violet light, mist in the valleys and the moon rising between them.',
    (r) => {'st': _mkStars(r, 200, 0, 0.5), 'mist': _blobs(r, 10)},
    (c, W, H, t, d) {
      final k = W / 360;
      final (mx, my) = _moonXY(W, H, W * 0.62, H * 0.52);
      final mist = d['mist'] as List<_Blob>;
      _sky(c, W, H, H, [(0, _h(0x0c0a1e)), (0.5, _h(0x2a2148)), (0.68, _h(0x5a4270))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.52 - s.y) / 0.2));
      _glow(c, mx, my, W * 0.5, (230, 210, 255), 0.2);
      _moon(c, mx, my, 26 * k, _h(0xf6eeff));
      final hills = [
        (0.56, 0.03, 0.9, 0.4, _h(0x4a3a66)),
        (0.62, 0.035, 0.7, 1.6, _h(0x3a2d55)),
        (0.69, 0.035, 0.8, 2.7, _h(0x2c2244)),
        (0.77, 0.04, 0.6, 3.6, _h(0x1e1732)),
        (0.87, 0.03, 0.5, 4.8, _h(0x110d1e)),
      ];
      for (var i = 0; i < hills.length; i++) {
        final (b, a, f, ph, col) = hills[i];
        _hill(c, W, H, b, a, f, ph, col, i < 2 ? _rgba(240, 220, 255, 0.12) : null);
        if (i < 4) _fog(c, W, H, _slice(mist, i * 2, i * 2 + 3), b + 0.02, b + 0.05, t, 0.13, (210, 190, 240));
      }
    },
  ),
  NightSky(
    'cypress-ridge',
    'Cypress ridge',
    'Tall cypresses along a ridge, two of them standing dark against a large bright moon.',
    (r) => {
      'st': _mkStars(r, 190, 0, 0.66),
      'maria': [for (var i = 0; i < 5; i++) _Spot((r() * 2 - 1) * 0.5, (r() * 2 - 1) * 0.5, 0.12 + r() * 0.2)],
    },
    (c, W, H, t, d) {
      final k = W / 360, mr = 54 * k;
      final (mx, my) = _moonXY(W, H, W * 0.55, H * 0.46);
      _sky(c, W, H, H, [(0, _h(0x070a1c)), (0.6, _h(0x1c2448)), (0.74, _h(0x3a3f66))]);
      _glow(c, mx, my, W * 0.8, (200, 205, 240), 0.18);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp(_hypot(s.x * W - mx, s.y * H - my) / (W * 0.4)));
      _glow(c, mx, my, mr * 2, (245, 243, 235), 0.3);
      _moon(c, mx, my, mr, _h(0xf3f1ea));
      c.save();
      _clipLit(c, mx, my, mr);
      for (final m in d['maria'] as List<_Spot>) {
        _disc(c, mx + m.x * mr, my + m.y * mr, m.r * mr, _rgba(170, 170, 185, 0.14));
      }
      c.restore();
      double by(double x) => _hillY(W, H, 0.7, 0.03, 0.6, 0.8, x) + 3 * k;
      for (final (x, hh) in const [(.14, 120), (.19, 150), (.24, 105), (.5, 165), (.57, 140), (.81, 130), (.87, 160), (.92, 110)]) {
        final X = x * W, yb = by(X), h = hh * k, w = h * 0.13;
        c.beginPath();
        c.moveTo(X - w * 0.4, yb);
        c.bezierTo(X - w * 1.1, yb - h * 0.45, X - w * 0.5, yb - h * 0.85, X, yb - h);
        c.bezierTo(X + w * 0.5, yb - h * 0.85, X + w * 1.1, yb - h * 0.45, X + w * 0.4, yb);
        c.fillStyle = _h(0x0b0e1c);
        c.fill();
      }
      _hill(c, W, H, 0.7, 0.03, 0.6, 0.8, _h(0x0b0e1c), _rgba(220, 225, 255, 0.12));
      _hill(c, W, H, 0.87, 0.025, 0.5, 2.3, _h(0x05070f));
    },
  ),
  NightSky(
    'karst-islands',
    'Karst islands',
    'Tall rounded rock islands rising out of calm water, mist lying between them under a soft moon.',
    (r) => {'st': _mkStars(r, 190, 0, 0.55), 'mist': _blobs(r, 8), 'dash': _dashes(r, 26)},
    (c, W, H, t, d) {
      final k = W / 360, h = H * 0.66;
      final (mx, my) = _moonXY(W, H, W * 0.3, H * 0.2);
      final mist = d['mist'] as List<_Blob>;
      _sky(c, W, H, h, [(0, _h(0x071018)), (0.6, _h(0x163042)), (1, _h(0x2e5468))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.56 - s.y) / 0.2));
      _glow(c, mx, my, 90 * k, (210, 235, 240), 0.2);
      _moon(c, mx, my, 17 * k, _h(0xeef8f8));
      void tower(double x, double w, double hh) {
        final X = x * W, wd = w * W, T = hh * H;
        c.moveTo(X - wd / 2, h);
        c.bezierTo(X - wd * 0.58, h - T * 0.6, X - wd * 0.36, h - T, X, h - T);
        c.bezierTo(X + wd * 0.36, h - T, X + wd * 0.58, h - T * 0.6, X + wd / 2, h);
      }

      final layers = [
        (_h(0x2a4a5c), const [(.08, .08, .1), (.42, .1, .13), (.62, .07, .09), (.95, .09, .11)]),
        (_h(0x183444), const [(.22, .12, .2), (.52, .09, .14), (.78, .13, .22)]),
        (_h(0x0a1822), const [(.04, .16, .3), (.9, .18, .34)]),
      ];
      void drawAll({bool reflected = false}) {
        for (var i = 0; i < layers.length; i++) {
          final (col, ts) = layers[i];
          c.beginPath();
          for (final (x, w, hh) in ts) {
            tower(x, w, hh);
          }
          c.fillStyle = col;
          c.fill();
          if (i < 2 && !reflected) _fog(c, W, H, _slice(mist, i * 3, i * 3 + 3), 0.6 + i * 0.02, 0.66, t, 0.18, (190, 220, 230));
        }
      }

      drawAll();
      c.fillStyle = _lg(h, H, [(0, _h(0x1f4054)), (1, _h(0x050c14))]);
      c.fillRect(0, h, W, H - h);
      _mirror(c, W, H, h, 0.4, () => drawAll(reflected: true));
      _shimmer(c, d['dash'], t, mx, h + 3 * k, H * 0.95, W * 0.03, W * 0.14, _h(0xe6f4f4), 0.45);
    },
  ),
  NightSky(
    'salt-flat',
    'Salt flat',
    'A white salt plain after rain, a perfect mirror: the sky above and the same sky below, one person standing between them.',
    (r) => {'st': _mkStars(r, 300, 0, 0.6), 'rg': _md(r, 7, 0.5)},
    (c, W, H, t, d) {
      final k = W / 360, h = H * 0.62;
      final rg = d['rg'] as List<double>;
      _sky(c, W, H, h, [(0, _h(0x050816)), (0.7, _h(0x18204a)), (1, _h(0x33407a))]);
      _stars(c, W, H, d['st'], t);
      c.fillStyle = _lg(h, H, [(0, _h(0x33407a)), (0.3, _h(0x18204a)), (1, _h(0x050816))]);
      c.fillRect(0, h, W, H - h);
      _stars(c, W, H, d['st'], t, alpha: 0.55, at: (s) => Offset(s.x * W, (2 * 0.62 - s.y) * H));
      c.save();
      c.beginPath();
      c.rect(0, 0, W, h);
      c.clip();
      _ridge(c, W, H, rg, 0.625, 0.03, _h(0x0b1030));
      c.restore();
      _mirror(c, W, H, h, 0.6, () => _ridge(c, W, H, rg, 0.625, 0.03, _h(0x0b1030)));
      c.fillStyle = _rgba(220, 230, 255, 0.18);
      c.fillRect(0, h - 0.5, W, 1);
      final px = W * 0.5, py = H * 0.79;
      _person(c, px, py, 1.5 * k, _h(0x070a1a));
      c.save();
      c.globalAlpha = 0.4;
      c.translate(0, 2 * py);
      c.scale(1, -1);
      _person(c, px, py, 1.5 * k, _h(0x070a1a));
      c.restore();
    },
  ),
  NightSky(
    'fjord',
    'Fjord',
    'Steep walls closing in on deep water, and at the far end the long northern twilight that never quite goes.',
    (r) => {'st': _mkStars(r, 120, 0, 0.4), 'dash': _dashes(r, 30)},
    (c, W, H, t, d) {
      final k = W / 360, h = H * 0.62;
      _sky(c, W, H, h, [(0, _h(0x0a1428)), (0.55, _h(0x24406a)), (0.85, _h(0x6f86a8)), (1, _h(0xd8b49a))]);
      _stars(c, W, H, d['st'], t, fade: (s) => _clamp((0.42 - s.y) / 0.2));
      void walls() {
        c.beginPath();
        c.moveTo(W * 0.2, h);
        c.bezierTo(W * 0.3, H * 0.5, W * 0.36, H * 0.52, W * 0.46, h);
        c.moveTo(W * 0.5, h);
        c.bezierTo(W * 0.6, H * 0.48, W * 0.7, H * 0.5, W * 0.84, h);
        c.fillStyle = _h(0x3a5274);
        c.fill();
        c.beginPath();
        c.moveTo(0, H * 0.3);
        c.bezierTo(W * 0.14, H * 0.32, W * 0.2, H * 0.48, W * 0.4, h);
        c.lineTo(0, h);
        c.moveTo(W, H * 0.26);
        c.bezierTo(W * 0.84, H * 0.3, W * 0.78, H * 0.46, W * 0.58, h);
        c.lineTo(W, h);
        c.fillStyle = _h(0x1e3150);
        c.fill();
        c.beginPath();
        c.moveTo(0, H * 0.12);
        c.bezierTo(W * 0.1, H * 0.2, W * 0.12, H * 0.45, W * 0.3, h);
        c.lineTo(0, h);
        c.moveTo(W, H * 0.08);
        c.bezierTo(W * 0.9, H * 0.18, W * 0.88, H * 0.44, W * 0.7, h);
        c.lineTo(W, h);
        c.fillStyle = _h(0x0c1626);
        c.fill();
      }

      walls();
      c.fillStyle = _lg(h, H, [(0, _h(0x8c8a98)), (0.15, _h(0x3a4c6c)), (1, _h(0x060c18))]);
      c.fillRect(0, h, W, H - h);
      _mirror(c, W, H, h, 0.7, walls);
      _shimmer(c, d['dash'], t, W * 0.5, h + 2 * k, H * 0.95, W * 0.03, W * 0.18, _h(0xf0d2b8), 0.4);
    },
  ),
  NightSky(
    'snowfall',
    'Snowfall',
    'A winter forest under low cloud, snow on every branch and more of it falling quietly.',
    (r) => {
      'flakes': [for (var i = 0; i < 170; i++) _Flake(r(), r(), 0.4 + pow(r(), 2) * 1.6, 0.6 + r() * 0.8, r() * _tau)],
      'rows': [
        for (var i = 0; i < 2; i++) [for (var j = 0; j < 16 - i * 6; j++) _Tree((j + r() * 0.8) / (16 - i * 6), 0.7 + r() * 0.5)],
      ],
    },
    (c, W, H, t, d) {
      final k = W / 360;
      final rows = d['rows'] as List<List<_Tree>>;
      _sky(c, W, H, H, [(0, _h(0x0b1420)), (0.6, _h(0x22344a)), (0.76, _h(0x3a5068))]);
      _glow(c, W * 0.3, H * 0.2, W * 0.55, (200, 215, 235), 0.16);
      _hill(c, W, H, 0.68, 0.02, 0.8, 0.3, _h(0x8aa0b8), _rgba(255, 255, 255, 0.3));
      void pine(double x, double yb, double h, Color col) {
        for (var j = 0; j < 3; j++) {
          final ty = yb - h + j * h * 0.27, tw = h * 0.42 * (0.5 + j * 0.3);
          c.fillStyle = col;
          c.beginPath();
          c.moveTo(x, ty);
          c.lineTo(x - tw / 2, ty + h * 0.42);
          c.lineTo(x + tw / 2, ty + h * 0.42);
          c.fill();
          c.fillStyle = _rgba(235, 242, 250, 0.75);
          c.beginPath();
          c.moveTo(x, ty);
          c.lineTo(x - tw * 0.16, ty + h * 0.12);
          c.lineTo(x + tw * 0.16, ty + h * 0.12);
          c.fill();
        }
      }

      for (final p in rows[0]) {
        final x = p.x * W;
        pine(x, _hillY(W, H, 0.75, 0.02, 0.7, 1.4, x) + 2, 50 * k * p.h, _h(0x1b2a3a));
      }
      _hill(c, W, H, 0.75, 0.02, 0.7, 1.4, _h(0x6f86a0), _rgba(255, 255, 255, 0.25));
      for (final p in rows[1]) {
        final x = p.x * W;
        pine(x, _hillY(W, H, 0.87, 0.02, 0.6, 2.5, x) + 2, 95 * k * p.h, _h(0x122030));
      }
      _hill(c, W, H, 0.87, 0.02, 0.6, 2.5, _h(0x9fb2c6), _rgba(255, 255, 255, 0.35));
      c.fillStyle = _h(0xffffff);
      for (final f in d['flakes'] as List<_Flake>) {
        final y = _mod(f.y + t * 0.03 * f.v, 1) * H, x = _mod(f.x + 0.02 * sin(t * 0.7 * f.v + f.p), 1) * W;
        c.globalAlpha = 0.5 + 0.4 * (f.s / 2);
        c.beginPath();
        c.circle(x, y, f.s * max(0.6, k));
        c.fill();
      }
      c.globalAlpha = 1;
    },
  ),
  NightSky(
    'night-camp',
    'Night camp',
    'One tent glowing from inside on a quiet hillside, a small fire with sparks rising into the stars.',
    (r) => {
      'st': _mkStars(r, 250, 0, 0.62),
      'mt': _md(r, 7, 0.55),
      'sp': [for (var i = 0; i < 18; i++) _Spark(r(), 0.7 + r() * 0.6, r() * 2 - 1)],
    },
    (c, W, H, t, d) {
      final k = W / 360;
      _sky(c, W, H, H, [(0, _h(0x060a18)), (0.6, _h(0x182040)), (0.72, _h(0x2a2f4e))]);
      _stars(c, W, H, d['st'], t);
      _ridge(c, W, H, d['mt'], 0.64, 0.1, _h(0x1b2140));
      _hill(c, W, H, 0.72, 0.02, 0.8, 0.6, _h(0x11162a), _rgba(200, 210, 255, 0.08));
      _hill(c, W, H, 0.84, 0.02, 0.6, 2.0, _h(0x0a0d1a));
      final tx = W * 0.4, ty = _hillY(W, H, 0.84, 0.02, 0.6, 2.0, tx) + 3 * k;
      _glow(c, tx, ty - 16 * k, 80 * k, (255, 170, 90), 0.22);
      c.beginPath();
      c.moveTo(tx - 36 * k, ty);
      c.lineTo(tx, ty - 44 * k);
      c.lineTo(tx + 36 * k, ty);
      c.closePath();
      c.fillStyle = _lg(ty - 44 * k, ty, [(0, _h(0xd98c48)), (1, _h(0xa85e2a))]);
      c.fill();
      c.beginPath();
      c.moveTo(tx - 9 * k, ty);
      c.lineTo(tx, ty - 26 * k);
      c.lineTo(tx + 9 * k, ty);
      c.fillStyle = _h(0xffcf7a);
      c.fill();
      final fx = W * 0.62, fy = _hillY(W, H, 0.84, 0.02, 0.6, 2.0, fx) + 4 * k, fl = 0.85 + 0.15 * sin(t * 9) * sin(t * 5.3);
      _glow(c, fx, fy - 6 * k, 60 * k * fl, (255, 140, 60), 0.4);
      c.strokeStyle = _h(0x140c08);
      c.lineWidth = 3 * k;
      c.beginPath();
      c.moveTo(fx - 10 * k, fy);
      c.lineTo(fx + 8 * k, fy - 4 * k);
      c.moveTo(fx + 10 * k, fy);
      c.lineTo(fx - 8 * k, fy - 4 * k);
      c.stroke();
      for (final (dx, hh, col) in [(0.0, 18.0, _h(0xff8a3a)), (-3.0, 12.0, _h(0xffb04a)), (3.0, 10.0, _h(0xffd27a))]) {
        final h = hh * k * fl * (0.9 + 0.1 * sin(t * 11 + dx));
        c.beginPath();
        c.moveTo(fx + dx * k - 4 * k, fy - 3 * k);
        c.quadTo(fx + dx * k - 3 * k, fy - h * 0.6, fx + dx * k, fy - h);
        c.quadTo(fx + dx * k + 3 * k, fy - h * 0.6, fx + dx * k + 4 * k, fy - 3 * k);
        c.fillStyle = col;
        c.fill();
      }
      for (final s in d['sp'] as List<_Spark>) {
        final u = _mod(t * 0.25 * s.v + s.p, 1);
        c.globalAlpha = 1 - u;
        _disc(c, fx + sin(u * 6 + s.p * 9) * 6 * k + s.x * 6 * k, fy - 10 * k - u * 90 * k, max(0.6, 1.1 * k), _h(0xffcf7a));
      }
      c.globalAlpha = 1;
    },
  ),
];
