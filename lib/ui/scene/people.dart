import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'wave_pool.dart';

/// Swimmers and floaters on the water, ported from the mockups' `people()`.
/// Positions are fractions of the lane: 0 is the left end, 1 the right.

const skinTones = [Color(0xFFF6D7B8), Color(0xFFE9B98F), Color(0xFFD49A6A), Color(0xFFA86B45), Color(0xFF7A4A2A), Color(0xFF5A3520)];
const _bright = [
  Color(0xFFE5484D), Color(0xFFFFD23F), Color(0xFFFFFFFF), Color(0xFF2F6BFF), Color(0xFF14B8A6),
  Color(0xFFFF7AB6), Color(0xFFFF8A00), Color(0xFF7C3AED), Color(0xFF22C55E), Color(0xFF111827),
];
const ringColours = [
  Color(0xFFFF5A5F), Color(0xFFFFD23F), Color(0xFF2F6BFF), Color(0xFF14B8A6), Color(0xFFFF7AB6),
  Color(0xFFFF8A00), Color(0xFF7C3AED), Color(0xFFFFFFFF), Color(0xFF22C55E),
];
const matColours = [Color(0xFFFF7AB6), Color(0xFF14B8A6), Color(0xFFFFD23F), Color(0xFF60A5FA), Color(0xFFA78BFA), Color(0xFFFB923C), Color(0xFFF87171)];
const _arm = [Color(0xFFFF8A00), Color(0xFFFF5A5F), Color(0xFFFFD23F), Color(0xFF22C55E), Color(0xFF3B82F6), Color(0xFFEC4899)];
const hairColours = [Color(0xFF2B1B10), Color(0xFF7A4A1E), Color(0xFFC9A227), Color(0xFF1A1A1A), Color(0xFFB5532A), Color(0xFFE8D8B0)];
const _shades = Color(0xFF1A1A1A);

const maxPeople = 9;

class Swimmer {
  const Swimmer({required this.skin, required this.cap, required this.lapSeconds, required this.phase,
      required this.strokeSeconds, required this.strokePhase, required this.bobSeconds});
  final Color skin, cap;

  /// One lap goes there and back.
  final double lapSeconds;

  /// Where in the lap the swimmer starts, 0–1.
  final double phase;
  final double strokeSeconds, strokePhase, bobSeconds;
}

enum FloaterKind { ring, lounger, kid }

class Floater {
  const Floater({required this.kind, required this.skin, required this.suit, required this.hair, required this.ring,
      required this.mat, required this.arm, required this.shades, required this.waypoints, required this.seconds,
      required this.phase, required this.bobSeconds});
  final FloaterKind kind;
  final Color skin, suit, hair, ring, mat, arm;
  final bool shades;

  /// Five stops, visited in turn and back to the first.
  final List<double> waypoints;

  /// One full cycle through the stops.
  final double seconds;
  final double phase, bobSeconds;
}

/// A small fish crossing under the surface, from just off one side to just off the other.
class Fish {
  const Fish({required this.tail, required this.body, required this.depth, required this.seconds, required this.phase,
      required this.facingRight, required this.scale, required this.wiggleSeconds, required this.opacity});
  final Color tail, body;

  /// How far down the water it swims, 0 at the surface and 1 at the bottom.
  final double depth;

  /// One crossing.
  final double seconds;
  final double phase;
  final bool facingRight;
  final double scale, wiggleSeconds, opacity;

  static const width = 24.0, height = 12.0;
}

class People {
  const People({required this.swimmers, required this.floaters, this.fish = const []});
  final List<Swimmer> swimmers;
  final List<Floater> floaters;
  final List<Fish> fish;

  bool get isEmpty => swimmers.isEmpty && floaters.isEmpty && fish.isEmpty;
}

/// Tail and body colours, from the mockups.
const _fishColours = [
  (Color(0xFFF4C96B), Color(0xFFF6D587)), (Color(0xFFE8856A), Color(0xFFF29E84)), (Color(0xFF7DE0DD), Color(0xFF9EEBE8)),
  (Color(0xFFF28DB2), Color(0xFFFFB3CC)), (Color(0xFFA99BF0), Color(0xFFC3B8FF)), (Color(0xFFFFA552), Color(0xFFFFC285)),
];
const fishEye = Color(0xFF062D4F);

/// mulberry32, seeded per person as in the mockups: random numbers in 0–1.
double Function() seededRandom(int base, int i) {
  const m = 0xFFFFFFFF;
  var t = (base + (i + 1) * 2654435761) & m;
  return () {
    t = (t + 0x6D2B79F5) & m;
    var r = ((t ^ (t >> 15)) * (1 | t)) & m;
    r = (r ^ ((r + ((r ^ (r >> 7)) * (61 | r))) & m)) & m;
    return ((r ^ (r >> 14)) & m) / 4294967296;
  };
}

/// One of [a], chosen by [r].
T pick<T>(double Function() r, List<T> a) => a[(r() * a.length).floor()];

People generatePeople({required int seed, required int swimmers, required int floaters, int fish = 0}) {
  final base = seed & 0xFFFFFFFF;
  final nSwim = swimmers.clamp(0, maxPeople), nFloat = floaters.clamp(0, maxPeople), nFish = fish.clamp(0, maxPeople);
  return People(
    swimmers: [for (var i = 0; i < nSwim; i++) _swimmer(seededRandom(base, i))],
    floaters: [for (var i = 0; i < nFloat; i++) _floater(seededRandom(base, 100 + i))],
    fish: [for (var i = 0; i < nFish; i++) _fish(seededRandom(base, 200 + i))],
  );
}

Fish _fish(double Function() r) {
  final back = r() < 0.5, seconds = 16 + r() * 14, scale = 0.75 + r() * 0.45;
  final (tail, body) = pick(r, _fishColours);
  return Fish(
      tail: tail, body: body, depth: 0.15 + r() * 0.5, seconds: seconds, phase: r(), facingRight: !back,
      scale: scale, wiggleSeconds: 1.1 + r() * 0.8, opacity: 0.7 + r() * 0.25);
}

/// The fish's left edge at [t] in water [width] px wide: it starts 30 px off
/// one side and swims at an even pace to 6 px past the other.
double fishAt(Fish f, double t, {required double width}) {
  final u = _frac(t / f.seconds + f.phase);
  final span = width + 36;
  return f.facingRight ? -30 + u * span : width + 6 - u * span;
}

Swimmer _swimmer(double Function() r) {
  final stroke = 1 + r() * 0.4, strokePhase = r() * stroke, lap = 14 + r() * 16;
  final cap = pick(r, _bright), skin = pick(r, skinTones);
  final phase = r();
  return Swimmer(skin: skin, cap: cap, lapSeconds: lap, phase: phase, strokeSeconds: stroke,
      strokePhase: strokePhase, bobSeconds: 1 + r() * 0.4);
}

Floater _floater(double Function() r) {
  final k = r();
  final kind = k < 0.45 ? FloaterKind.ring : k < 0.72 ? FloaterKind.lounger : FloaterKind.kid;
  final at = [for (var j = 0; j < 5; j++) r() * 0.86];
  // Pace by the longest leg so a floater never outruns the slowest swimmer.
  var longest = 0.0;
  for (var j = 0; j < 5; j++) {
    longest = math.max(longest, (at[(j + 1) % 5] - at[j]).abs());
  }
  final seconds = math.max(20.0, 5 * longest * (60 + r() * 30));
  final phase = r();
  final bob = kind == FloaterKind.kid ? 0.8 + r() * 0.4 : 3 + r() * 1.6;
  return Floater(
    kind: kind, waypoints: at, seconds: seconds, phase: phase, bobSeconds: bob,
    skin: pick(r, skinTones), suit: pick(r, _bright), ring: pick(r, ringColours), mat: pick(r, matColours),
    arm: pick(r, _arm), hair: pick(r, hairColours), shades: r() < 0.5,
  );
}

double _frac(double v) => v - v.floorToDouble();

/// CSS ease-in-out (cubic-bezier(.42, 0, .58, 1)), solved exactly: Flutter's
/// Cubic stops at 0.001, and that jitter shows up as speed between frames.
double cssEaseInOut(double u) {
  if (u <= 0) return 0;
  if (u >= 1) return 1;
  double bx(double t) => 3 * (1 - t) * (1 - t) * t * 0.42 + 3 * (1 - t) * t * t * 0.58 + t * t * t;
  double dx(double t) => 3 * (1 - t) * (1 - t) * 0.42 + 6 * (1 - t) * t * 0.16 + 3 * t * t * 0.42;
  var t = u;
  for (var i = 0; i < 8; i++) {
    t = (t - (bx(t) - u) / dx(t)).clamp(0.0, 1.0);
  }
  return 3 * (1 - t) * t * t + t * t * t;
}

({double x, bool facingRight}) swimmerAt(Swimmer s, double t) {
  final u = _frac(t / s.lapSeconds + s.phase);
  return u < 0.5 ? (x: u * 2, facingRight: true) : (x: 2 - u * 2, facingRight: false);
}

({double x, bool facingRight}) floaterAt(Floater f, double t) {
  final u = _frac(t / f.seconds + f.phase) * 5;
  final leg = u.floor().clamp(0, 4);
  final from = f.waypoints[leg], to = f.waypoints[(leg + 1) % 5];
  final e = cssEaseInOut((u - leg).clamp(0.0, 1.0));
  return (x: from + (to - from) * e, facingRight: to >= from);
}

/// Draws everyone on the water. The surface is the bottom edge of the canvas;
/// the lane runs from [laneStart] to [laneEnd] of the width (8% to 92% in Deep).
/// While a [wave] plays ([waveT] s in), everyone rides it: lifted by its height
/// where they are and tipped with its slope, about their bottom centre.
class PeoplePainter extends CustomPainter {
  PeoplePainter(this.people, this.t, this.waterColor,
      {this.laneStart = 0.08, this.laneEnd = 0.92, this.wave, this.waveT});
  final People people;
  final double t;
  final Color waterColor;
  final WavePool? wave;
  final double? waveT;

  /// Where the lane starts and ends, as fractions of the width.
  final double laneStart, laneEnd;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, surface = size.height;
    final a = w * laneStart, span = w * (laneEnd - laneStart);
    for (final s in people.swimmers) {
      final p = swimmerAt(s, t);
      final bob = -1.5 * _wave(t / s.bobSeconds);
      _figure(canvas, Offset(a + p.x * (span - 20), surface - 12 + bob), const Size(20, 12), p.facingRight, 0,
          (c) => _drawSwimmer(c, s));
    }
    for (final f in people.floaters) {
      final p = floaterAt(f, t);
      final (fw, fh, sink) = switch (f.kind) {
        FloaterKind.ring => (28.0, 19.0, 5.0),
        FloaterKind.lounger => (40.0, 13.0, 4.0),
        FloaterKind.kid => (20.0, 15.0, 4.0),
      };
      final phase = _wave(t / f.bobSeconds);
      final kid = f.kind == FloaterKind.kid;
      final dy = (kid ? -2.0 : -1.5) * phase;
      final tilt = kid ? 0.0 : (-3 + 6 * phase) * math.pi / 180;
      _figure(canvas, Offset(a + p.x * span, surface + sink - fh + dy), Size(fw, fh), p.facingRight, tilt,
          (c) => switch (f.kind) {
                FloaterKind.ring => _drawRing(c, f),
                FloaterKind.lounger => _drawLounger(c, f),
                FloaterKind.kid => _drawKid(c, f),
              });
    }
  }

  /// 0 → 1 → 0 once per period, eased like CSS ease-in-out.
  static double _wave(double cycles) {
    final u = _frac(cycles) * 2;
    return cssEaseInOut(u <= 1 ? u : 2 - u);
  }

  void _figure(Canvas canvas, Offset at, Size box, bool right, double tilt, void Function(Canvas) draw) {
    canvas.save();
    final pool = wave;
    if (pool != null && pool.playing(waveT)) {
      final x = at.dx + box.width / 2;
      final pivot = Offset(x, at.dy + box.height);
      canvas.translate(pivot.dx, pivot.dy - pool.heightAt(x, waveT!));
      canvas.rotate(pool.tiltAt(x, waveT!));
      canvas.translate(-pivot.dx, -pivot.dy);
    }
    canvas.translate(at.dx + box.width / 2, at.dy + box.height / 2);
    if (!right) canvas.scale(-1, 1);
    if (tilt != 0) canvas.rotate(tilt);
    canvas.translate(-box.width / 2, -box.height / 2);
    draw(canvas);
    canvas.restore();
  }

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _line(Color c, double width) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  /// The top half of a circle (cap or hair).
  static Path _dome(double cx, double cy, double r) => Path()
    ..moveTo(cx - r, cy)
    ..arcToPoint(Offset(cx + r, cy), radius: Radius.circular(r))
    ..close();

  void _water(Canvas c, double y, double w, double h) =>
      c.drawRect(Rect.fromLTWH(0, y, w, h), _fill(waterColor.withValues(alpha: 0.6)));

  void _drawSwimmer(Canvas c, Swimmer s) {
    c.drawPath(
        Path()
          ..moveTo(1, 8.6)
          ..quadraticBezierTo(4, 6.6, 7, 8.6)
          ..quadraticBezierTo(10, 10.6, 13, 8.6),
        _line(const Color(0xCCFFFFFF), 1.3));
    for (final offset in [0.0, s.strokeSeconds / 2]) {
      final p = _frac((t + s.strokePhase + offset) / s.strokeSeconds);
      if (p >= 0.45) continue; // the arm is under water
      final angle = (-70 + 135 * (p / 0.45)) * math.pi / 180;
      c.save();
      c.translate(12, 8);
      c.rotate(angle);
      c.drawLine(Offset.zero, const Offset(0, -5.4), _line(s.skin, 1.8));
      c.restore();
    }
    c.drawCircle(const Offset(15.5, 7.6), 2.7, _fill(s.skin));
    c.drawPath(_dome(15.5, 7.4, 2.7), _fill(s.cap));
  }

  void _drawRing(Canvas c, Floater f) {
    final legs = _line(f.skin, 1.9);
    c.drawLine(const Offset(18, 12.5), const Offset(25.5, 9.6), legs);
    c.drawLine(const Offset(18.6, 13.4), const Offset(26.2, 11.6), legs);
    c.drawOval(Rect.fromCenter(center: const Offset(14, 14), width: 22, height: 9.2), _fill(f.ring));
    c.drawPath(
        Path()
          ..moveTo(4, 12.6)
          ..quadraticBezierTo(14, 8.6, 24, 12.6),
        _line(const Color(0xB3FFFFFF), 1.1));
    c.drawOval(Rect.fromCenter(center: const Offset(14, 13.4), width: 11.2, height: 4), _fill(const Color(0x40000000)));
    c.save();
    c.translate(13, 10);
    c.rotate(-14 * math.pi / 180);
    c.translate(-13, -10);
    c.drawRRect(RRect.fromLTRBR(10.4, 6.6, 16.4, 14, const Radius.circular(2.6)), _fill(f.suit));
    c.restore();
    c.drawPath(
        Path()
          ..moveTo(10.8, 8.4)
          ..quadraticBezierTo(6.5, 9.8, 4.6, 12.2)
          ..moveTo(16, 8.4)
          ..quadraticBezierTo(20, 9.6, 22.6, 11.8),
        _line(f.skin, 1.7));
    c.drawCircle(const Offset(12.2, 4.6), 2.7, _fill(f.skin));
    c.drawPath(_dome(12.2, 4, 2.7), _fill(f.hair));
    if (f.shades) c.drawRRect(RRect.fromLTRBR(10.6, 3.8, 14, 4.9, const Radius.circular(0.5)), _fill(_shades));
    _water(c, 14.6, 28, 6);
  }

  void _drawLounger(Canvas c, Floater f) {
    c.drawRRect(RRect.fromLTRBR(2, 7.2, 36, 11.6, const Radius.circular(2.2)), _fill(f.mat));
    c.drawLine(const Offset(4, 8), const Offset(34, 8), _line(const Color(0x8CFFFFFF), 1));
    c.drawRRect(RRect.fromLTRBR(29.5, 5.6, 36, 8.6, const Radius.circular(1.5)), _fill(const Color(0x99FFFFFF)));
    final legs = _line(f.skin, 1.8);
    c.drawLine(const Offset(13, 6.4), const Offset(4.5, 6.8), legs);
    c.drawLine(const Offset(13, 7.1), const Offset(5, 7.6), legs);
    c.drawRRect(RRect.fromLTRBR(12, 4.6, 30, 7.8, const Radius.circular(1.6)), _fill(f.suit));
    c.drawPath(
        Path()
          ..moveTo(29.5, 4.6)
          ..quadraticBezierTo(31, 1.2, 33.6, 2.4),
        _line(f.skin, 1.6));
    c.drawCircle(const Offset(32.6, 4.4), 2.4, _fill(f.skin));
    c.drawPath(_dome(32.6, 4, 2.4), _fill(f.hair));
    if (f.shades) c.drawRRect(RRect.fromLTRBR(31.4, 3.6, 34.4, 4.6, const Radius.circular(0.5)), _fill(_shades));
    _water(c, 10.8, 40, 4);
  }

  void _drawKid(Canvas c, Floater f) {
    c.drawLine(const Offset(3, 10.6), const Offset(17, 10.6), _line(f.skin, 2));
    c.drawRRect(RRect.fromLTRBR(1.4, 8, 6, 13.4, const Radius.circular(2.2)), _fill(f.arm));
    c.drawRRect(RRect.fromLTRBR(14, 8, 18.6, 13.4, const Radius.circular(2.2)), _fill(f.arm));
    final band = _line(const Color(0xBFFFFFFF), 0.9);
    c.drawLine(const Offset(2, 9.6), const Offset(5.4, 9.6), band);
    c.drawLine(const Offset(14.6, 9.6), const Offset(18, 9.6), band);
    c.drawCircle(const Offset(10, 6.4), 3, _fill(f.skin));
    c.drawPath(_dome(10, 5.6, 3), _fill(f.hair));
    _water(c, 11.4, 20, 5);
  }

  @override
  bool shouldRepaint(PeoplePainter old) =>
      old.t != t || old.people != people || old.waterColor != waterColor || old.laneStart != laneStart || old.laneEnd != laneEnd ||
      old.wave != wave || old.waveT != waveT;
}

/// Everyone's fish, drawn in the water body: the canvas's top edge is the surface.
/// While a [wave] plays, a fish a trough would leave in the air swims lower.
class FishPainter extends CustomPainter {
  FishPainter(this.fish, this.t, {this.wave, this.waveT});
  final List<Fish> fish;
  final double t;
  final WavePool? wave;
  final double? waveT;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= 0) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final f in fish) {
      final x = fishAt(f, t, width: size.width);
      final w = Fish.width * f.scale;
      var y = f.depth * size.height - 2 * PeoplePainter._wave(t / f.wiggleSeconds);
      final pool = wave;
      if (pool != null && pool.playing(waveT)) y = math.max(y, 2 - pool.heightAt(x + w / 2, waveT!));
      canvas.save();
      canvas.translate(x, y);
      if (!f.facingRight) {
        canvas.translate(w, 0);
        canvas.scale(-1, 1);
      }
      canvas.scale(f.scale);
      final a = f.opacity;
      canvas.drawPath(
          Path()
            ..moveTo(2, 6)
            ..lineTo(7, 2.5)
            ..lineTo(7, 9.5)
            ..close(),
          Paint()..color = f.tail.withValues(alpha: a));
      canvas.drawOval(Rect.fromCenter(center: const Offset(14, 6), width: 15, height: 8), Paint()..color = f.body.withValues(alpha: a));
      canvas.drawCircle(const Offset(18, 5.2), 1, Paint()..color = fishEye.withValues(alpha: a));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FishPainter old) => old.t != t || old.fish != fish || old.wave != wave || old.waveT != waveT;
}
