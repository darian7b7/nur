// Signs: hold the moon, the sun, the hills or the sky, and a verse about it comes up; let go and it
// goes. Today's sign for each, taking turns by the Islamic day.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../clock.dart';
import '../core/signs.dart';
import 'sky.dart';
import 'theme.dart';
import 'words.dart';

/// What is at [at] on a sky of [size]: the moon or the sun (a little around them too), the hills, or
/// the sky (the stars while it is dark); nothing on the path below the hills.
SignTarget? signTargetFor(Offset at, Size size, {required double light, required double sun, double? moonAltitude, bool rtl = false}) {
  final (moon, moonR) = moonAt(size, light, moonAltitude, rtl: rtl);
  if ((at - moon).distance <= moonR * 1.4) return SignTarget.moon;
  if (sunAt(size, sun) case (final c, final r) when (at - c).distance <= r * 1.4) return SignTarget.sun;
  final horizon = horizonY(size);
  final h = size.height;
  if (at.dy > horizon - h * 0.03 && at.dy < horizon + h * 0.18) return SignTarget.mountains;
  if (at.dy >= horizon + h * 0.18) return null;
  return light < 0.4 ? SignTarget.stars : SignTarget.sky;
}

/// Over [child]: a long press anywhere asks [signTargetFor] what is there and shows its sign.
class SignGestureLayer extends StatefulWidget {
  const SignGestureLayer({
    super.key,
    required this.child,
    required this.light,
    required this.sun,
    this.moonAltitude,
    this.maghrib,
  });

  final Widget child;
  final double light;
  final double sun;
  final double? moonAltitude;

  /// When the Islamic day turns (the signs change then).
  final DateTime? maghrib;

  @override
  State<SignGestureLayer> createState() => _SignGestureLayerState();
}

class _SignGestureLayerState extends State<SignGestureLayer> {
  Sign? _sign;

  void _press(Offset at, Size size) {
    final target = signTargetFor(
      at,
      size,
      light: widget.light,
      sun: widget.sun,
      moonAltitude: widget.moonAltitude,
      rtl: Directionality.of(context) == TextDirection.rtl,
    );
    if (target == null) return;
    HapticFeedback.lightImpact();
    setState(() => _sign = signFor(target, Clock.now(), widget.maghrib));
  }

  void _release() => setState(() => _sign = null);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      return Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: RawGestureDetector(
              behavior: HitTestBehavior.translucent,
              gestures: {
                LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                  () => LongPressGestureRecognizer(duration: const Duration(milliseconds: 700)),
                  (r) => r
                    ..onLongPressStart = ((d) => _press(d.localPosition, size))
                    ..onLongPressEnd = ((_) => _release())
                    ..onLongPressCancel = _release,
                ),
              },
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _sign == null ? 0 : 1,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _SignOverlay(sign: _sign, light: widget.light),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Keeps the last sign while it fades out.
class _SignOverlay extends StatefulWidget {
  const _SignOverlay({required this.sign, required this.light});

  final Sign? sign;
  final double light;

  @override
  State<_SignOverlay> createState() => _SignOverlayState();
}

class _SignOverlayState extends State<_SignOverlay> {
  late Sign? _last = widget.sign;

  @override
  void didUpdateWidget(_SignOverlay old) {
    super.didUpdateWidget(old);
    _last = widget.sign ?? _last;
  }

  @override
  Widget build(BuildContext context) {
    final sign = _last;
    return sign == null ? const SizedBox.shrink() : _SignCard(sign: sign, light: widget.light, shown: widget.sign != null);
  }
}

/// The screen dimmed, and the sign rising at the bottom: "A SIGN", the verse, its meaning, its source.
class _SignCard extends StatelessWidget {
  const _SignCard({required this.sign, required this.light, required this.shown});

  final Sign sign;
  final double light;
  final bool shown;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final ink = inkOn(light), muted = mutedOn(light);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.22), Colors.black.withValues(alpha: 0.38)],
        ),
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedSlide(
          offset: shown ? Offset.zero : const Offset(0, 0.08),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Glass(
                  progress: light,
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.l.aSign.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.5),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        sign.arabic,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(color: ink, fontSize: 22, height: 2, fontFamily: 'AmiriQuran'),
                      ),
                      const SizedBox(height: 14),
                      if (lang != 'ar') ...[
                        Text(
                          sign.translationIn(lang),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: ink, fontSize: 16, height: 1.45),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Text(
                        '${sign.surahName} · ${sign.surah}:${sign.ayah}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
