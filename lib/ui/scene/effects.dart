import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import 'people.dart' show cssEaseInOut;
import 'wave_pool.dart';

/// The splash, ripple, bubbles or swell that plays when a drink is added,
/// ported from the mockups' `particles()` and their gdt-* keyframes.

enum ParticleShape { swell, sheen, fizz, plink, wavelet, ring, bubble, drop, crown, drip, jet, jetDrop }

/// One moving piece. [start] is measured from the water's surface: x from the
/// left edge, y upward (negative is under water); it is the piece's bottom
/// centre, except a bubble's bottom left and a ring's centre. [travel] holds the
/// keyframes' --dx and --rise, in CSS pixels (y down).
class Particle {
  const Particle({required this.shape, required this.start, this.travel = Offset.zero, required this.size,
      this.delay = 0, required this.duration, required this.color});
  final ParticleShape shape;
  final Offset start, travel;
  final Size size;
  final double delay, duration;
  final Color color;
}

/// Where a particle is at one moment: a CSS-style translate (y down), a scale,
/// an opacity, and for rings the current size.
class ParticleFrame {
  const ParticleFrame({this.shift = Offset.zero, this.sx = 1, this.sy = 1, required this.opacity, this.size, this.slide = 0});
  final Offset shift;
  final double sx, sy, opacity;
  final Size? size;

  /// How far the swell's wave pattern has slid, in px.
  final double slide;
}

typedef _Ease = double Function(double);
double _linear(double u) => u;
double _easeOut(double u) => _bezier(0, 0, 0.58, 1, u);
double _easeIn(double u) => _bezier(0.42, 0, 1, 1, u);
_Ease _cubic(double x1, double y1, double x2, double y2) => (u) => _bezier(x1, y1, x2, y2, u);

/// cubic-bezier(x1, y1, x2, y2) at u, solved by Newton's method with a bisection fallback.
double _bezier(double x1, double y1, double x2, double y2, double u) {
  if (u <= 0) return 0;
  if (u >= 1) return 1;
  double f(double a, double b, double t) => 3 * (1 - t) * (1 - t) * t * a + 3 * (1 - t) * t * t * b + t * t * t;
  double d(double a, double b, double t) => 3 * (1 - t) * (1 - t) * a + 6 * (1 - t) * t * (b - a) + 3 * t * t * (1 - b);
  var t = u;
  for (var i = 0; i < 8; i++) {
    final slope = d(x1, x2, t);
    if (slope.abs() < 1e-6) break;
    t = (t - (f(x1, x2, t) - u) / slope).clamp(0.0, 1.0);
  }
  if ((f(x1, x2, t) - u).abs() > 1e-5) {
    var lo = 0.0, hi = 1.0;
    for (var i = 0; i < 40; i++) {
      t = (lo + hi) / 2;
      if (f(x1, x2, t) < u) {
        lo = t;
      } else {
        hi = t;
      }
    }
  }
  return f(y1, y2, t);
}

/// A property's keyframes: (offset, value) pairs, eased segment by segment.
double _kf(double p, List<(double, double)> keys, _Ease ease, [List<_Ease>? perSegment]) {
  if (p <= keys.first.$1) return keys.first.$2;
  for (var j = 0; j < keys.length - 1; j++) {
    final (t0, v0) = keys[j];
    final (t1, v1) = keys[j + 1];
    if (p <= t1) {
      final e = perSegment != null && j < perSegment.length ? perSegment[j] : ease;
      return v0 + (v1 - v0) * e((p - t0) / (t1 - t0));
    }
  }
  return keys.last.$2;
}

ParticleFrame frameOf(Particle p, double t) {
  final u = ((t - p.delay) / p.duration).clamp(0.0, 1.0);
  final dx = p.travel.dx, rise = p.travel.dy;
  switch (p.shape) {
    case ParticleShape.plink:
      final s = _kf(u, [(0, .6), (.3, 1), (1, 1.6)], _easeOut);
      return ParticleFrame(
          shift: Offset(0, _kf(u, [(0, -14), (.3, 0), (1, 0)], _easeOut)),
          sx: s, sy: s, opacity: _kf(u, [(0, 0), (.3, 1), (1, 0)], _easeOut));
    case ParticleShape.wavelet:
      return ParticleFrame(
          shift: Offset(_kf(u, [(0, 0), (.15, dx * .15), (1, dx)], _easeOut), 0),
          sx: _kf(u, [(0, .4), (.15, 1), (1, 1.4)], _easeOut),
          sy: _kf(u, [(0, .2), (.15, 1), (1, .15)], _easeOut),
          opacity: _kf(u, [(0, 0), (.15, 1), (1, 0)], _easeOut));
    case ParticleShape.ring:
      final e = _cubic(.2, .7, .3, 1);
      return ParticleFrame(
          size: Size(_kf(u, [(0, 6), (1, dx)], e), _kf(u, [(0, 2), (1, rise)], e)),
          opacity: _kf(u, [(0, 0), (.1, 1), (1, 0)], e));
    case ParticleShape.bubble:
      final s = _kf(u, [(0, .5), (.25, .7), (.5, .85), (.75, .95), (.92, 1.1), (1, 1.4)], _linear);
      return ParticleFrame(
          shift: Offset(_kf(u, [(0, 0), (.25, dx), (.5, -.6 * dx), (.75, .5 * dx), (.92, 0), (1, 0)], _linear),
              _kf(u, [(0, 0), (.25, .12 * rise), (.5, .33 * rise), (.75, .62 * rise), (.92, rise), (1, rise)], _linear)),
          sx: s, sy: s, opacity: _kf(u, [(0, 0), (.08, 1), (.92, 1), (1, 0)], _linear));
    case ParticleShape.drop:
      return ParticleFrame(
          shift: Offset(0, _kf(u, [(0, -250), (.82, 0), (1, 12)], _linear, [_easeIn, _easeOut])),
          sx: _kf(u, [(0, 1), (.82, 1), (1, .55)], _linear, [_easeIn, _easeOut]),
          sy: _kf(u, [(0, 1), (.82, 1), (1, .25)], _linear, [_easeIn, _easeOut]),
          opacity: _kf(u, [(0, 1), (.82, 1), (1, 0)], _linear, [_easeIn, _easeOut]));
    case ParticleShape.crown:
      final e = _cubic(.2, .8, .3, 1);
      return ParticleFrame(
          sx: _kf(u, [(0, .3), (.45, 1), (.75, 1.15), (1, 1.25)], e),
          sy: _kf(u, [(0, 0), (.45, 1), (.75, .6), (1, 0)], e),
          opacity: _kf(u, [(0, 1), (.45, 1), (.75, .9), (1, 0)], e));
    case ParticleShape.drip:
      final segs = [_cubic(.3, .6, .6, 1), _cubic(.4, 0, .7, .4)];
      final s = _kf(u, [(0, .6), (.5, 1), (1, .7)], _linear, segs);
      return ParticleFrame(
          shift: Offset(_kf(u, [(0, 0), (.5, .55 * dx), (1, dx)], _linear, segs),
              _kf(u, [(0, 0), (.5, rise), (1, 4)], _linear, segs)),
          sx: s, sy: s, opacity: _kf(u, [(0, 0), (.06, 1), (.9, 1), (1, 0)], _linear));
    case ParticleShape.jet:
      return ParticleFrame(sy: _kf(u, [(0, 0), (.5, 1), (1, 0)], cssEaseInOut), opacity: u >= 1 ? 0 : 1);
    case ParticleShape.jetDrop:
      return ParticleFrame(
          shift: Offset(0, _kf(u, [(0, -26), (.45, -46), (1, 2)], _linear, [_easeOut, _easeIn])),
          opacity: _kf(u, [(0, 0), (.1, 1), (1, 0)], _linear));
    case ParticleShape.swell:
      return ParticleFrame(
          sy: _kf(u, [(0, 0), (.28, 1), (.52, .35), (.72, .65), (1, 0)], cssEaseInOut),
          opacity: u >= 1 ? 0 : 1,
          slide: -96 * u);
    case ParticleShape.sheen:
      return ParticleFrame(
          shift: Offset(0, _kf(u, [(0, 0), (1, 80)], _easeOut)), opacity: _kf(u, [(0, 0), (.25, 1), (1, 0)], _easeOut));
    case ParticleShape.fizz:
      final s = _kf(u, [(0, .2), (.3, 1), (1, .4)], _easeOut);
      return ParticleFrame(
          shift: Offset(0, _kf(u, [(0, 0), (.3, -8), (1, -18)], _easeOut)),
          sx: s, sy: s, opacity: _kf(u, [(0, 0), (.3, 1), (1, 0)], _easeOut));
  }
}

const _white = Color(0xFFFFFFFF);

/// One burst of [e]. [width] is the water's width, [depth] how far the surface
/// sits above the bottom; [seed] (the burst count) moves where a ripple lands.
List<Particle> burst(WaterEffect e,
    {required double width, required double depth, required double scale, required int seed, required Color water, required Color foam}) {
  final ps = <Particle>[];
  final s = scale;
  final bx = (50 + ((((seed * 7) % 5) + 5) % 5 - 2) * 5) / 100 * width;
  void ring(double x, double d, double w) => ps.add(Particle(
      shape: ParticleShape.ring, start: Offset(x, -12), travel: Offset(w, (w / 6.5).roundToDouble()),
      size: const Size(6, 2), delay: d, duration: 1.4, color: _white.withValues(alpha: .65)));
  void wavelet(double x, double dx, double d, double w, double h) => ps.add(Particle(
      shape: ParticleShape.wavelet, start: Offset(x, -2), travel: Offset(dx, 0), size: Size(w, h),
      delay: d, duration: 1.1, color: water));

  switch (e) {
    case WaterEffect.still || WaterEffect.wavePool:
      // Wave pool moves the water's surface itself (see WavePool); it has no particles.
      break;
    case WaterEffect.ripple:
      // One drop plinks in; crested wavelets run out both ways, rings spread underneath.
      ps.add(Particle(shape: ParticleShape.plink, start: Offset(bx, 2), size: const Size(6, 6), duration: .5,
          color: _white.withValues(alpha: .95)));
      wavelet(bx, 0, .05, 30, 10);
      for (final (d, h) in [(.1, 9.0), (.32, 6.0), (.54, 4.0)]) {
        wavelet(bx, -110 * s, d, 34, h);
        wavelet(bx, 110 * s, d, 34, h);
      }
      for (final (i, d) in [.05, .25, .45, .65].indexed) {
        ring(bx, d, ((170 - i * 30) * s).roundToDouble());
      }
    case WaterEffect.bubbles:
      // Two streams and a few strays; they wobble, grow and speed up as they rise,
      // then pop just under the surface.
      const span = 86 - 12;
      for (var i = 0; i < 16; i++) {
        final src = i % 3 == 2 ? 12 + ((i * 41) % span) : 12 + span * (i % 3 == 0 ? 0.3 : 0.7) + ((i * 13) % 7) - 3;
        final sz = (3 + ((i * 5) % 9)).toDouble();
        final top = depth - 2 - sz / 2;
        final bottom = top < 6 ? top : 6.0;
        ps.add(Particle(
          shape: ParticleShape.bubble,
          start: Offset(src / 100 * width, bottom - depth),
          travel: Offset(((((i * 7) % 9) - 4) * 2).toDouble(), -(top - bottom)),
          size: Size(sz, sz),
          delay: ((i * 5) % 8) * 0.09,
          // The mockup's slowest late bubble ran to 2.25 s; cap it so every burst ends by 2.2 s.
          duration: math.min(1.75 - sz * 0.05 + ((i * 3) % 5) * 0.08, EffectLayer.seconds - ((i * 5) % 8) * 0.09),
          color: _white,
        ));
      }
    case WaterEffect.splash:
      final mid = width / 2;
      ps.add(Particle(shape: ParticleShape.drop, start: Offset(mid, 0), size: const Size(14, 18), duration: .55, color: foam));
      // The drop throws up a crown, droplets arc out and fall back, a jet rebounds, rings spread.
      ps.add(Particle(shape: ParticleShape.crown, start: Offset(mid, -3), size: Size((64 * s).roundToDouble(), 30),
          delay: .43, duration: .65, color: water));
      const drips = [(-1, 54, 7), (1, 50, 7), (-1, 34, 5), (1, 30, 5), (-1, 72, 4), (1, 76, 4), (-1, 20, 6), (1, 18, 6), (-1, 92, 3), (1, 88, 3)];
      for (final (i, (side, reach, sz)) in drips.indexed) {
        ps.add(Particle(
          shape: ParticleShape.drip,
          start: Offset(mid, 0),
          travel: Offset((side * reach * s).roundToDouble(), -(26 + ((i * 17) % 30)).toDouble()),
          size: Size(sz.toDouble(), sz.toDouble()),
          delay: 0.44 + (i % 4) * 0.02,
          duration: 0.6 + (i % 3) * 0.08,
          color: foam,
        ));
      }
      ps.add(Particle(shape: ParticleShape.jet, start: Offset(mid, -3), size: const Size(7, 30), delay: .85, duration: .55, color: water));
      ps.add(Particle(shape: ParticleShape.jetDrop, start: Offset(mid, 0), size: const Size(7, 7), delay: 1.05, duration: .75, color: foam));
      for (final (i, d) in [.47, .7].indexed) {
        ring(mid, d, ((150 - i * 40) * s).roundToDouble());
      }
    case WaterEffect.tide:
      // A foam-crested swell comes in, surges twice and settles, with spray and light washing down.
      ps.add(Particle(shape: ParticleShape.swell, start: Offset(width / 2, -4), size: Size(width, 20), delay: .25, duration: 1.8, color: water));
      ps.add(Particle(shape: ParticleShape.sheen, start: Offset(width / 2, -48), size: Size(width, 48), delay: .3, duration: 1.5,
          color: _white.withValues(alpha: .32)));
      for (final (i, x) in [9, 22, 37, 51, 64, 78, 91].indexed) {
        ps.add(Particle(shape: ParticleShape.fizz, start: Offset(x / 100 * width, 10), size: const Size(4, 4),
            delay: 0.5 + ((i * 3) % 7) * 0.05, duration: .8, color: _white.withValues(alpha: .95)));
      }
  }
  return ps;
}

/// How long [e] plays after a drink, in seconds.
double effectSeconds(WaterEffect e) => switch (e) {
      WaterEffect.wavePool => WavePool.totalSeconds,
      _ => EffectLayer.seconds,
    };

/// Plays one burst each time [burstCount] goes up. [surface] is how far the
/// water's surface sits above the bottom of this layer.
class EffectLayer extends StatefulWidget {
  const EffectLayer({super.key, required this.burstCount, required this.effect, required this.surface,
      required this.water, required this.foam, this.scale = 1});
  final int burstCount;
  final WaterEffect effect;
  final double surface, scale;
  final Color water, foam;

  static const seconds = 2.2;

  @override
  State<EffectLayer> createState() => _EffectLayerState();
}

class _EffectLayerState extends State<EffectLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this)
    ..addListener(() => setState(() {}))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() => _playing = false);
    });
  bool _playing = false;

  @override
  void didUpdateWidget(EffectLayer old) {
    super.didUpdateWidget(old);
    final particles = widget.effect != WaterEffect.still && widget.effect != WaterEffect.wavePool;
    if (widget.burstCount > old.burstCount && particles && !MediaQuery.disableAnimationsOf(context)) {
      _playing = true;
      _c.duration = Duration(microseconds: (effectSeconds(widget.effect) * 1e6).round());
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_playing) return const SizedBox.expand();
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        final particles = burst(widget.effect,
            width: box.maxWidth, depth: widget.surface, scale: widget.scale, seed: widget.burstCount,
            water: widget.water, foam: widget.foam);
        return CustomPaint(
            size: Size.infinite,
            painter: EffectPainter(particles, _c.value * effectSeconds(widget.effect), surface: widget.surface));
      }),
    );
  }
}

class EffectPainter extends CustomPainter {
  EffectPainter(this.particles, this.t, {required this.surface});
  final List<Particle> particles;
  final double t, surface;

  @override
  void paint(Canvas canvas, Size size) {
    final surfaceY = size.height - surface;
    for (final p in particles) {
      final f = frameOf(p, t);
      if (f.opacity <= 0.001) continue;
      final x = p.start.dx, yBottom = surfaceY - p.start.dy;
      final w = p.size.width, h = p.size.height;
      final Rect box = switch (p.shape) {
        ParticleShape.ring => Rect.fromCenter(center: Offset(x, yBottom), width: f.size!.width, height: f.size!.height),
        ParticleShape.bubble => Rect.fromLTWH(x, yBottom - h, w, h),
        ParticleShape.swell || ParticleShape.sheen => Rect.fromLTWH(0, yBottom - h, w, h),
        _ => Rect.fromLTWH(x - w / 2, yBottom - h, w, h),
      };
      final fromBottom = switch (p.shape) {
        ParticleShape.wavelet || ParticleShape.crown || ParticleShape.jet || ParticleShape.swell => true,
        _ => false,
      };
      final origin = fromBottom ? box.bottomCenter : box.center;
      canvas.save();
      canvas.translate(f.shift.dx, f.shift.dy);
      canvas.translate(origin.dx, origin.dy);
      canvas.scale(f.sx, f.sy);
      canvas.translate(-origin.dx, -origin.dy);
      _draw(canvas, p, f, box);
      canvas.restore();
    }
  }

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round;

  void _draw(Canvas c, Particle p, ParticleFrame f, Rect box) {
    Color fade(Color x) => x.withValues(alpha: x.a * f.opacity);
    final crest = fade(_white.withValues(alpha: .9));
    switch (p.shape) {
      case ParticleShape.plink || ParticleShape.fizz || ParticleShape.drip || ParticleShape.jetDrop:
        c.drawOval(box, _fill(fade(p.color)));
      case ParticleShape.drop:
        c.drawOval(box, _fill(fade(p.color)));
      case ParticleShape.ring:
        c.drawOval(box, _stroke(fade(p.color), 1.5));
      case ParticleShape.bubble:
        c.drawOval(
            box,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.36, -0.44),
                radius: 0.75,
                colors: [
                  fade(_white.withValues(alpha: .95)), fade(_white.withValues(alpha: .95)),
                  fade(_white.withValues(alpha: .18)), fade(_white.withValues(alpha: .06)), fade(_white.withValues(alpha: .35)),
                ],
                stops: const [0, .14, .26, .62, 1],
              ).createShader(box));
        c.drawOval(box, _stroke(fade(_white.withValues(alpha: .75)), 1));
      case ParticleShape.wavelet:
        final path = _scaled(box, 36, 10, (q) => q
          ..moveTo(0, 10)
          ..cubicTo(9, 10, 11, 1, 18, 1)
          ..cubicTo(25, 1, 27, 10, 36, 10));
        c.drawPath(Path.from(path)..close(), _fill(fade(p.color)));
        c.drawPath(path, _stroke(crest, 1.4));
      case ParticleShape.crown:
        final path = _scaled(box, 64, 30, (q) => q
          ..moveTo(2, 30)
          ..cubicTo(8, 28, 10, 18, 12, 10)
          ..lineTo(14, 3)
          ..lineTo(17, 11)
          ..cubicTo(19, 16, 22, 18, 24, 14)
          ..lineTo(27, 4)
          ..lineTo(30, 13)
          ..cubicTo(31, 16, 33, 16, 34, 13)
          ..lineTo(37, 4)
          ..lineTo(40, 14)
          ..cubicTo(42, 18, 45, 16, 47, 11)
          ..lineTo(50, 3)
          ..lineTo(52, 10)
          ..cubicTo(54, 18, 56, 28, 62, 30));
        c.drawPath(Path.from(path)..close(), _fill(fade(p.color)));
        c.drawPath(path, _stroke(crest, 1.4));
        final kx = box.width / 64, ky = box.height / 30;
        for (final (cx, cy, r) in [(14.0, 1.8, 1.7), (27.0, 2.4, 1.5), (37.0, 2.4, 1.5), (50.0, 1.8, 1.7)]) {
          c.drawCircle(Offset(box.left + cx * kx, box.top + cy * ky), r, _fill(fade(const Color(0xFFA8EEF9))));
        }
      case ParticleShape.jet:
        c.drawRRect(
            RRect.fromRectAndCorners(box, topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [fade(_white.withValues(alpha: .95)), fade(p.color), fade(p.color)],
                stops: const [0, .45, 1],
              ).createShader(box));
      case ParticleShape.swell:
        c.save();
        c.clipRect(box);
        c.drawRect(Rect.fromLTRB(box.left, box.top + 9, box.right, box.bottom), _fill(fade(p.color)));
        final crestPath = Path(), body = Path();
        for (var x0 = box.left + f.slide % 48 - 48; x0 < box.right + 48; x0 += 48) {
          crestPath
            ..moveTo(x0, box.top + 5)
            ..quadraticBezierTo(x0 + 12, box.top, x0 + 24, box.top + 5)
            ..quadraticBezierTo(x0 + 36, box.top + 10, x0 + 48, box.top + 5);
          body.addPath(
              Path()
                ..moveTo(x0, box.top + 5)
                ..quadraticBezierTo(x0 + 12, box.top, x0 + 24, box.top + 5)
                ..quadraticBezierTo(x0 + 36, box.top + 10, x0 + 48, box.top + 5)
                ..lineTo(x0 + 48, box.top + 10)
                ..lineTo(x0, box.top + 10)
                ..close(),
              Offset.zero);
        }
        c.drawPath(body, _fill(fade(p.color)));
        c.drawPath(crestPath, _stroke(crest, 1.6));
        c.restore();
      case ParticleShape.sheen:
        c.drawRect(
            box,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [fade(_white.withValues(alpha: 0)), fade(p.color), fade(_white.withValues(alpha: 0))],
                stops: const [0, .35, 1],
              ).createShader(box));
    }
  }

  /// A path drawn in a w×h viewBox, stretched to fill [box].
  static Path _scaled(Rect box, double w, double h, void Function(Path) build) {
    final p = Path();
    build(p);
    final m = Matrix4.identity()
      ..translateByDouble(box.left, box.top, 0, 1)
      ..scaleByDouble(box.width / w, box.height / h, 1, 1);
    return p.transform(m.storage);
  }

  @override
  bool shouldRepaint(EffectPainter old) => old.t != t || old.particles != particles || old.surface != surface;
}
