import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../../domain/units.dart';
import '../theme/sip_theme.dart';
import 'party.dart';
import 'people.dart';
import 'scene_clock.dart';
import 'waves.dart';

/// Hill: someone pushes a boulder up a slope toward a flag that reads the goal.
/// A lake sits at the foot with the swimmers in it. Drawn on the mockup's
/// 390 × 242 design, stretched across the real width.
class HillScene extends StatelessWidget {
  const HillScene({super.key, required this.fraction, required this.goalMl, required this.unit,
      required this.people, required this.effect, required this.burstCount, this.party = Party.off});
  final double fraction;
  final int goalMl;
  final VolumeUnit unit;
  final People people;
  final WaterEffect effect;
  final int burstCount;

  /// The goal's been met: the pool party is on.
  final Party party;

  static const height = 242.0, lake = 38.0;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final dark = t.isDark;
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, box) {
        final geo = HillGeometry(box.maxWidth);
        final flagTop = geo.flagY - 32;
        return ClipRect(
          child: Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: dark
                        ? const [Color.fromRGBO(28, 23, 19, 0), Color.fromRGBO(61, 44, 17, .55), Color.fromRGBO(71, 51, 17, .75)]
                        : const [Color.fromRGBO(244, 235, 221, 0), Color.fromRGBO(235, 216, 189, .55), Color.fromRGBO(226, 204, 172, .75)],
                    stops: const [0, .68, 1],
                  ),
                ),
              ),
            ),
            // The sun by day, the moon by night.
            Positioned(
              left: 72 * geo.k - 40,
              top: 14,
              child: Container(
                key: ValueKey(dark ? 'hill-moon' : 'hill-sun'),
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (dark ? const Color(0xFFE9E4D6) : const Color(0xFFF2D7BC)).withValues(alpha: .35)),
                alignment: Alignment.center,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: dark ? const Color(0xFFF1ECDF) : const Color(0xFFF1CFAF)),
                ),
              ),
            ),
            Positioned.fill(
              child: SceneTimeBuilder(
                builder: (context, time) => HillProgress(
                  progress: fraction,
                  geometry: geo,
                  flagTime: effect == WaterEffect.still ? 0 : time,
                ),
              ),
            ),
            Positioned(
              right: box.maxWidth - 374 * geo.k,
              top: flagTop - 9 - 14,
              child: Text(formatVolume(goalMl, unit),
                  style: t.body(12, weight: FontWeight.w600, color: t.muted)),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: height,
              child: WaterLayers(
                level: 0,
                base: lake,
                style: WaveStyle.hill,
                people: people,
                effect: effect,
                burstCount: burstCount, party: party, partyPlacement: PartyPlacement.hill,
                laneStart: .04,
                laneEnd: .96,
              ),
            ),
          ]),
        );
      }),
    );
  }
}

/// The slope, worked out once per width.
class HillGeometry {
  HillGeometry(this.width) : k = width / 390 {
    final hill = Path()..moveTo(0, HillScene.height);
    for (var x = 0.0; x <= 390; x += 5) {
      hill.lineTo(x * k, _y(x));
    }
    this.hill = hill
      ..lineTo(width, HillScene.height)
      ..close();
    contour = Path()..moveTo(110 * k, _y(110) + 34);
    for (var x = 115.0; x <= 390; x += 5) {
      contour.lineTo(x * k, _y(x) + 34);
    }
    ridge = Path()..moveTo(40 * k, _y(40));
    for (var x = 45.0; x <= 390; x += 5) {
      ridge.lineTo(x * k, _y(x));
    }
    // The boulder's centre rides one radius off the slope; the red trail runs along it.
    track = Path();
    ridgeTrack = Path();
    var first = true;
    for (var x = 58.0; x <= _x1 + 0.01; x += 3) {
      final dy = _yAt(x * k + 0.5) - _yAt(x * k - 0.5), n = math.sqrt(dy * dy + 1);
      final p = Offset(x * k + _r * dy / n, _yAt(x * k) - _r / n), q = Offset(x * k, _yAt(x * k));
      if (first) {
        track.moveTo(p.dx, p.dy);
        ridgeTrack.moveTo(q.dx, q.dy);
        first = false;
      } else {
        track.lineTo(p.dx, p.dy);
        ridgeTrack.lineTo(q.dx, q.dy);
      }
    }
    trackMetric = track.computeMetrics().first;
    ridgeMetric = ridgeTrack.computeMetrics().first;
    flagY = _y(348);
  }

  final double width, k;
  late final Path hill, contour, ridge, track, ridgeTrack;
  late final ui.PathMetric trackMetric, ridgeMetric;

  /// [contour] as 5 px dashes every 10 px, cut once rather than every frame.
  late final Path dashedContour = () {
    final dashes = Path();
    for (final m in contour.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        dashes.addPath(m.extractPath(d, d + 5), Offset.zero);
      }
    }
    return dashes;
  }();
  late final double flagY;

  static const _x0 = 14.0, _x1 = 316.0, _base = 208.0, _top = 56.0, _r = 17.0;

  /// Height of the slope at design x: a smooth rise to the summit, then a short fall.
  static double _y(double x) {
    if (x >= _x1) return _top + (x - _x1) * (x - _x1) * 0.009;
    final u = math.max(0.0, (x - _x0) / (_x1 - _x0));
    return _base - (_base - _top) * (u * u * u * (u * (u * 6 - 15) + 10));
  }

  double _yAt(double realX) => _y(realX / k);

  Offset boulderAt(double p) => trackMetric.getTangentForOffset(trackMetric.length * p.clamp(0.0, 1.0))!.position;

  /// How far the boulder has turned at [p], in radians.
  double spinAt(double p) => trackMetric.length * p.clamp(0.0, 1.0) / _r;

  double get trackLength => trackMetric.length;

  /// Height of the ground at real x.
  double groundAt(double x) => _yAt(x);

  /// Between drinks, at [t] seconds: for 70% of a 2.6 s beat the boulder is shoved
  /// up to 5 px while the feet step ([gait], px either way), then it slides back
  /// and the feet skid.
  static ({double creep, double gait}) struggle(double t) {
    final ph = (t % 2.6) / 2.6;
    double io(double x) => x * x * (3 - 2 * x);
    if (ph < .7) return (creep: 5 * io(ph / .7), gait: 2.2 * math.sin(t * 7.5));
    return (creep: 5 * (1 - io((ph - .7) / .3)), gait: 0.0);
  }

  /// The person pushing the boulder at [p]: hands on its back, body leaning into
  /// the slope, both feet on the ground ([stride] moves them, px). Where the hill
  /// is too steep for the legs to reach, the hands slide lower on the boulder.
  PusherPose pusherAt(double p, {double stride = 0}) {
    final tan = trackMetric.getTangentForOffset(trackMetric.length * p.clamp(0.0, 1.0))!;
    final c = tan.position, dir = tan.vector / tan.vector.distance;
    final tx = dir.dx, ty = dir.dy, nx = ty, ny = -tx;
    final a = math.min(math.atan2(-ty, tx) + .698, 1.396), ca = math.cos(a), sa = math.sin(a);
    ({Offset hands, Offset shoulder, Offset hip}) build(double b) {
      final hands = c + Offset(-tx * math.cos(b) - nx * math.sin(b), -ty * math.cos(b) - ny * math.sin(b)) * 15;
      final shoulder = Offset(hands.dx - 7.5 * ca, hands.dy + 7.5 * sa - 1.5);
      return (hands: hands, shoulder: shoulder, hip: Offset(shoulder.dx - 12 * ca, shoulder.dy + 12 * sa));
    }

    double reach(double b) {
      final hip = build(b).hip;
      return Offset(5, _yAt(hip.dx - 5) - hip.dy).distance;
    }

    var b = 0.0;
    if (reach(0) > 14) {
      var lo = 0.0, hi = 1.3;
      for (var i = 0; i < 30; i++) {
        final m = (lo + hi) / 2;
        if (reach(m) > 14) {
          lo = m;
        } else {
          hi = m;
        }
      }
      b = hi;
    }
    final body = build(b), hip = body.hip, shoulder = body.shoulder;
    final backX = hip.dx - 5 + stride, frontX = hip.dx + 3 - stride;
    final backFoot = Offset(backX, _yAt(backX)), frontFoot = Offset(frontX, _yAt(frontX));
    return PusherPose(
      backFoot: backFoot,
      backKnee: _knee(hip, backFoot),
      frontFoot: frontFoot,
      frontKnee: _knee(hip, frontFoot),
      hip: hip,
      shoulder: shoulder,
      hands: body.hands,
      otherHand: body.hands + const Offset(.6, 2.2),
      head: shoulder + Offset(4.2 * ca - 2.6 * sa, -4.2 * sa - 2.6 * ca),
    );
  }

  /// At the goal: standing beside the boulder, arms up ([lift] raises them, px).
  PusherPose summitPose({double lift = 0}) {
    final x = boulderAt(1).dx - 25, ground = _yAt(x);
    final back = Offset(x - 3, _yAt(x - 3)), front = Offset(x + 3, _yAt(x + 3)), hip = Offset(x, ground - 13);
    return PusherPose(
      backFoot: back,
      backKnee: (hip + back) / 2,
      frontFoot: front,
      frontKnee: (hip + front) / 2,
      hip: hip,
      shoulder: Offset(x, ground - 23),
      hands: Offset(x - 6, ground - 33 - lift),
      otherHand: Offset(x + 6, ground - 33 - lift),
      head: Offset(x, ground - 29),
      cheering: true,
    );
  }

  /// A leg of two 7 px bones from [hip] to [foot], the knee bent forward.
  static Offset _knee(Offset hip, Offset foot) {
    final d = (foot - hip).distance;
    if (d == 0) return hip;
    final v = (foot - hip) / d, h = d >= 14 ? 0.0 : math.sqrt(49 - d * d / 4);
    return (hip + foot) / 2 + Offset(v.dy * h, -v.dx * h);
  }
}

/// Where the person on the hill has their joints, in scene pixels.
class PusherPose {
  const PusherPose({required this.backFoot, required this.backKnee, required this.frontFoot, required this.frontKnee,
      required this.hip, required this.shoulder, required this.hands, required this.otherHand, required this.head,
      this.cheering = false});
  final Offset backFoot, backKnee, frontFoot, frontKnee, hip, shoulder, hands, otherHand, head;
  final bool cheering;
}

/// The slope, the trail, the flag, the boulder at [progress] (clamped to 0–1) and
/// the person pushing it. The boulder rolls to a new position over 1.2 s with them
/// walking behind; between drinks they shove it a little and it slips back; at the
/// goal they cheer. [flagTime] is the scene's clock, 0 when nothing moves.
class HillProgress extends StatelessWidget {
  HillProgress({super.key, required double progress, required this.geometry, this.flagTime = 0})
      : progress = progress.clamp(0.0, 1.0);
  final double progress;
  final HillGeometry geometry;
  final double flagTime;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: progress),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 1200),
      curve: const Cubic(.3, .7, .2, 1),
      builder: (context, p, _) {
        final t0 = flagTime, rolling = (p - progress).abs() > 1e-4;
        var shown = p, stride = 0.0;
        if (rolling) {
          stride = 2.6 * math.sin(t0 * 10.5);
        } else if (progress < 1) {
          final s = HillGeometry.struggle(t0);
          shown = math.min(1.0, p + s.creep / geometry.trackLength);
          stride = s.gait;
        }
        final pose = !rolling && progress >= 1
            ? geometry.summitPose(lift: (1 - math.cos(t0 / 1.4 * 2 * math.pi)))
            : geometry.pusherAt(shown, stride: stride);
        return CustomPaint(painter: HillPainter(geometry, shown, flagTime, t, pose));
      },
    );
  }
}

class HillPainter extends CustomPainter {
  HillPainter(this.g, this.p, this.flagTime, this.theme, this.pose);
  final HillGeometry g;
  final double p, flagTime;
  final SipTheme theme;
  final PusherPose pose;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = theme.isDark;
    final k = g.k;
    Paint fill(Color c) => Paint()..color = c;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // The far hills.
    canvas.drawPath(
        Path()
          ..moveTo(0, 242)
          ..lineTo(0, 162)
          ..cubicTo(58 * k, 144, 114 * k, 146, 168 * k, 162)
          ..cubicTo(222 * k, 178, 254 * k, 176, 298 * k, 168)
          ..lineTo(390 * k, 152)
          ..lineTo(390 * k, 242)
          ..close(),
        fill(dark ? const Color(0xFF3E2E14) : const Color(0xFFE8D6BC)));
    canvas.drawPath(g.hill, fill(dark ? const Color(0xFF523A12) : const Color(0xFFD8BF9B)));
    final contour = dark ? const Color(0xFF674B1F) : const Color(0xFFC9AD86);
    canvas.drawPath(g.dashedContour, stroke(contour.withValues(alpha: .75), 1.4)..strokeCap = StrokeCap.butt);
    canvas.drawPath(g.ridge, stroke(dark ? const Color(0xFF8E6D44) : const Color(0xFFB0926E), 2.5));
    if (p > 0) canvas.drawPath(g.ridgeMetric.extractPath(0, g.ridgeMetric.length * p), stroke(theme.primary, 3.5));

    // The flag at the summit, waving gently.
    final fx = 348 * k, fy = g.flagY, top = fy - 32;
    canvas.drawLine(Offset(fx, fy), Offset(fx, top), stroke(dark ? const Color(0xFFE6D6CA) : const Color(0xFF3F342C), 2.2));
    final wave = flagTime == 0 ? 0.0 : (1 - math.cos(flagTime / 3.2 * 2 * math.pi)) / 2;
    canvas.save();
    canvas.translate(fx, top);
    canvas.transform((Matrix4.identity()
          ..setEntry(1, 0, math.tan(-3 * math.pi / 180 * wave))
          ..setEntry(0, 0, 1 - .04 * wave))
        .storage);
    canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(20, 6)
          ..lineTo(0, 12)
          ..close(),
        fill(theme.primary));
    canvas.restore();

    // Quarter marks along the trail.
    final pending = dark ? const Color(0xFFB18F66) : const Color(0xFF9C7F5C);
    for (final v in [.25, .5, .75]) {
      final c = g.ridgeMetric.getTangentForOffset(g.ridgeMetric.length * v)!.position;
      canvas.drawCircle(c, 3.5, fill(p >= v ? theme.primary : pending));
      canvas.drawCircle(c, 2.75, stroke(theme.background.colors.first, 1.5));
    }

    // The person, behind the boulder (and behind the lake at the shore).
    final legs = dark ? const Color(0xFFE5D8CE) : const Color(0xFF3F342C);
    final skin = dark ? const Color(0xFFC68B5E) : const Color(0xFFB97A4E);
    for (final (knee, foot) in [(pose.backKnee, pose.backFoot), (pose.frontKnee, pose.frontFoot)]) {
      canvas.drawPath(
          Path()
            ..moveTo(pose.hip.dx, pose.hip.dy)
            ..lineTo(knee.dx, knee.dy)
            ..lineTo(foot.dx, foot.dy),
          stroke(legs, 2.6));
    }
    canvas.drawLine(pose.hip, pose.shoulder, stroke(dark ? const Color(0xFF6FA4DA) : const Color(0xFF2B6CB0), 4.6));
    final arm = stroke(skin, 1.9);
    canvas.drawLine(pose.shoulder, pose.hands, arm);
    canvas.drawLine(pose.cheering ? pose.shoulder : pose.shoulder + const Offset(0, 1.2), pose.otherHand, arm);
    canvas.drawCircle(pose.head, 3.4, fill(skin));
    canvas.drawArc(Rect.fromCircle(center: pose.head, radius: 3.4), math.pi, math.pi, true,
        fill(dark ? const Color(0xFF2A1E15) : const Color(0xFF2E2620)));

    // The boulder.
    final at = g.boulderAt(p);
    canvas.drawCircle(at + const Offset(0, 3), 16,
        fill(dark ? const Color.fromRGBO(0, 0, 0, .56) : const Color.fromRGBO(31, 25, 20, .22))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(g.spinAt(p));
    canvas.translate(-17, -17);
    final line = dark ? const Color(0xFFE5D8CE) : const Color(0xFF3A312A);
    canvas.drawCircle(const Offset(17, 17), 15.5, fill(dark ? const Color(0xFFBDAB9C) : const Color(0xFF7C6E62)));
    canvas.drawCircle(const Offset(17, 17), 15.5, stroke(line, 2));
    canvas.drawPath(
        Path()
          ..moveTo(17, 1.5)
          ..arcToPoint(const Offset(4, 25), radius: const Radius.circular(15.5), clockwise: false)
          ..arcToPoint(const Offset(17, 1.5), radius: const Radius.circular(14))
          ..close(),
        fill((dark ? const Color(0xFF9C8B7B) : const Color(0xFF958679)).withValues(alpha: .55)));
    canvas.drawPath(
        Path()
          ..moveTo(8, 12)
          ..cubicTo(12, 13, 14, 16, 14.5, 20)
          ..moveTo(20, 7)
          ..cubicTo(19, 10, 20, 12, 23, 14)
          ..moveTo(19, 25)
          ..cubicTo(21, 23, 24, 23, 26, 24),
        stroke(line, 1.6));
    canvas.drawCircle(const Offset(11.5, 10.5), 2.8, fill(dark ? const Color(0xFF7D6D5F) : const Color(0xFFA6978A)));
    canvas.restore();
  }

  @override
  bool shouldRepaint(HillPainter old) => old.p != p || old.flagTime != flagTime || old.g != g || old.theme != theme;
}
