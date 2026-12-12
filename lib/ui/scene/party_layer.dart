import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/sip_theme.dart';
import 'party.dart';
import 'party_toys.dart';
import 'people.dart';
import 'scene_clock.dart';
import 'wave_pool.dart';

/// The party over a look's water: lights, everyone on their toys, the beach
/// ball and the disco ball, drawn by one painter on the scene clock. It fills
/// its parent; [surface] is the water's surface, px from the top.
class PartyLayer extends StatefulWidget {
  const PartyLayer({super.key, required this.party, required this.placement, required this.people,
      required this.surface, this.wave});
  final Party party;
  final PartyPlacement placement;
  final People people;
  final double surface;

  /// The wave pool, if this water has one: while it plays, everyone on a toy rides it.
  final WavePool? wave;

  @override
  State<PartyLayer> createState() => _PartyLayerState();
}

class _PartyLayerState extends State<PartyLayer> {
  late List<PartyGuest> _guests = _invite();
  late BeachBallRally _rally = BeachBallRally(widget.party.seed);

  List<PartyGuest> _invite() => partyGuests(widget.people, seed: widget.party.seed, kinds: widget.placement.kinds);

  @override
  void didUpdateWidget(PartyLayer old) {
    super.didUpdateWidget(old);
    if (old.people != widget.people || old.party.seed != widget.party.seed || old.placement != widget.placement) {
      _guests = _invite();
    }
    if (old.party.seed != widget.party.seed || old.party.burstStart != widget.party.burstStart) {
      _rally = BeachBallRally(widget.party.seed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = SipTheme.of(context);
    final cord = theme.text.withValues(alpha: theme.isDark ? .55 : .85);
    return LayoutBuilder(builder: (context, box) {
      final size = box.biggest;
      return SceneTimeBuilder(builder: (context, t) {
        final frame = partyFrame(widget.placement,
            size: size, surface: widget.surface, guests: _guests, elapsed: widget.party.elapsedAt(t), rally: _rally);
        return WaveTimeBuilder(
            builder: (context, wt) => CustomPaint(
                size: size,
                painter: PartyPainter(widget.party, frame, widget.placement, cord, wave: widget.wave, waveT: wt)));
      });
    });
  }
}

/// Paints one [PartyFrame]. While a [wave] plays ([waveT] s in), everyone on
/// a toy, their splashes and the beach ball ride it, as the swimmers do.
class PartyPainter extends CustomPainter {
  PartyPainter(this.party, this.frame, this.placement, this.cord, {this.wave, this.waveT});
  final Party party;
  final PartyFrame frame;
  final PartyPlacement placement;
  final WavePool? wave;
  final double? waveT;

  /// The disco ball's cord where it leaves the top.
  final Color cord;

  static const _ink = Color(0xFF0B1B33);

  @override
  void paint(Canvas canvas, Size size) {
    _glow(canvas);
    for (final b in frame.beams) {
      _beam(canvas, b);
    }
    for (final s in frame.spots) {
      canvas.drawCircle(
          s.centre,
          s.size / 2,
          Paint()
            ..shader = RadialGradient(colors: [s.colour, s.colour.withValues(alpha: 0)], stops: const [0, .72])
                .createShader(Rect.fromCircle(center: s.centre, radius: s.size / 2))
            ..color = Color.fromRGBO(0, 0, 0, s.opacity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5));
    }
    for (final g in frame.guests) {
      _guest(canvas, g);
    }
    for (final s in frame.splashes) {
      _splash(canvas, s);
    }
    if (frame.ball case final ball?) _beachBall(canvas, ball);
    _disco(canvas);
  }

  void _glow(Canvas canvas) {
    final d = frame.disco, r = placement.discoSize * 112 / 68 / 2, c = d.centre;
    final box = Rect.fromCircle(center: c, radius: r);
    canvas.saveLayer(
        box.inflate(12),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, d.glowOpacity)
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = SweepGradient(
            colors: const [
              Color(0xFFFF4D8D), Color(0xFFFFB020), Color(0xFFFFE14D), Color(0xFF3DDC84), Color(0xFF36C5F0),
              Color(0xFF8B5CF6), Color(0xFFFF4D8D),
            ],
            transform: GradientRotation(d.glowTurn),
          ).createShader(box));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const RadialGradient(
            colors: [Color(0xFF000000), Color(0xFF000000), Color.fromRGBO(0, 0, 0, .55), Color(0x00000000)],
            stops: [0, .18, .40, .70],
          ).createShader(box));
    canvas.restore();
  }

  void _beam(Canvas canvas, BeamFrame b) {
    canvas.save();
    canvas.translate(b.from.dx, b.from.dy);
    canvas.rotate(b.angle);
    final w = b.width, l = b.length;
    final shape = Path()
      ..moveTo(-w * .07, 0)
      ..lineTo(w * .07, 0)
      ..lineTo(w / 2, l)
      ..lineTo(-w / 2, l)
      ..close();
    canvas.drawPath(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [b.bright, b.faded, b.faded.withValues(alpha: 0)],
            stops: const [0, .4, 1],
          ).createShader(Rect.fromLTWH(-w / 2, 0, w, l))
          ..color = Color.fromRGBO(0, 0, 0, b.opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
    canvas.restore();
  }

  void _guest(Canvas canvas, GuestFrame g) {
    final swimmer = g.asSwimmer;
    final box = swimmer ? partySwimmerSize : toySize(g.guest.kind);
    final k = swimmer ? 1.5 : placement.toyScale;
    final w = box.width * k, h = box.height * k;
    canvas.save();
    _ride(canvas, Offset(g.x, g.bottom));
    canvas.translate(g.x, g.bottom - h / 2);
    if (!g.facingRight) canvas.scale(-1, 1);
    canvas.rotate(g.tilt);
    canvas.translate(-w / 2, -h / 2);
    canvas.scale(k);
    if (swimmer) {
      paintPartySwimmer(canvas, g.guest, outlined: placement.outlined);
    } else {
      paintToy(canvas, g.guest, outlined: placement.outlined);
    }
    canvas.restore();
  }

  /// Lifts and tips what follows about [pivot] on the surface, as the wave pool says.
  void _ride(Canvas canvas, Offset pivot) {
    final pool = wave;
    if (pool == null || !pool.playing(waveT)) return;
    canvas.translate(pivot.dx, pivot.dy - pool.heightAt(pivot.dx, waveT!));
    canvas.rotate(pool.tiltAt(pivot.dx, waveT!));
    canvas.translate(-pivot.dx, -pivot.dy);
  }

  void _splash(Canvas canvas, SplashFrame s) {
    final u = s.progress, a = 1 - u, rise = math.sin(u * math.pi), side = s.flip ? -1 : 1;
    const k = 48 / 38;
    canvas.save();
    _ride(canvas, Offset(s.x, s.surface));
    canvas.translate(s.x - 19 * k, s.surface + 2 - 18 * k);
    canvas.scale(k);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(19, 15), width: 2 * (6 + u * 14), height: 6.4),
        Paint()
          ..color = Color.fromRGBO(255, 255, 255, a)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6);
    for (final (c, r, colour) in [
      (Offset(12 - u * 9, 14 - rise * 12), 2.3, const Color(0xFFFFFFFF)),
      (Offset(25 + u * 9, 14 - rise * 10), 1.9, const Color(0xFFFFD23F)),
      (Offset(19 + side * (2 + u * 5), 13 - rise * 14), 2.0, const Color(0xFF82AEFA)),
    ]) {
      canvas.drawCircle(c, r, Paint()..color = colour.withValues(alpha: a));
      if (placement.outlined) {
        canvas.drawCircle(
            c,
            r,
            Paint()
              ..color = _ink.withValues(alpha: a)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1);
      }
    }
    canvas.restore();
  }

  static final _ballBlue = svgPath('M9 1 A8 8 0 0 0 9 17 A4.4 8 0 0 1 9 1 Z');
  static final _ballRed = svgPath('M9 1 A8 8 0 0 1 9 17 A4.4 8 0 0 0 9 1 Z');
  static final _ballYellow = svgPath('M9 1 A1.6 8 0 0 0 9 17 A1.6 8 0 0 0 9 1 Z');

  void _beachBall(Canvas canvas, BallFrame b) {
    final c = b.rect.center, k = b.rect.width / 18;
    final fading = b.opacity < 1;
    if (fading) canvas.saveLayer(b.rect.inflate(4), Paint()..color = Color.fromRGBO(0, 0, 0, b.opacity));
    canvas.save();
    final pool = wave;
    if (pool != null && pool.playing(waveT)) canvas.translate(0, -pool.heightAt(c.dx, waveT!));
    canvas.translate(c.dx, c.dy);
    canvas.scale(1 + .16 * b.squash, 1 - .16 * b.squash);
    canvas.rotate(b.angle);
    canvas.scale(k);
    canvas.translate(-9, -9);
    canvas.drawCircle(const Offset(9, 9), 8, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(_ballBlue, Paint()..color = const Color(0xFF1E6FE0));
    canvas.drawPath(_ballRed, Paint()..color = const Color(0xFFF0433A));
    canvas.drawPath(_ballYellow, Paint()..color = const Color(0xFFFFC928));
    final cap = Rect.fromCenter(center: const Offset(9, 2.3), width: 4.2, height: 2.2);
    canvas.drawOval(cap, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawOval(
        cap,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = .5);
    canvas.save();
    canvas.translate(5.6, 5.6);
    canvas.rotate(-40 * math.pi / 180);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 3.4, height: 1.8),
        Paint()..color = const Color.fromRGBO(255, 255, 255, .55));
    canvas.restore();
    canvas.drawCircle(
        const Offset(9, 9),
        8,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    canvas.restore();
    if (fading) canvas.restore();
  }

  static final _sparkles = [
    (svgPath('M13.5 13.2 l0.9 2.3 l2.3 0.9 l-2.3 0.9 l-0.9 2.3 l-0.9 -2.3 l-2.3 -0.9 l2.3 -0.9 Z'), const Offset(13.5, 16.4), 1.0),
    (svgPath('M26.5 25 l0.6 1.5 l1.5 0.6 l-1.5 0.6 l-0.6 1.5 l-0.6 -1.5 l-1.5 -0.6 l1.5 -0.6 Z'), const Offset(26.5, 27.1), .9),
  ];

  void _disco(Canvas canvas) {
    final d = frame.disco, rect = d.rect, k = rect.width / 40;
    // The cord, from the top of the scene to the hanger.
    if (rect.top > 0) {
      final cordRect = Rect.fromLTWH(rect.center.dx - 1, 0, 2, rect.top + 1);
      canvas.drawRect(
          cordRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [cord, const Color(0xFF8A97A6)],
            ).createShader(cordRect));
    }
    // Its pink and blue glow.
    final c = d.centre, r = 15 * k;
    canvas.drawCircle(c, r + 2, Paint()
      ..color = const Color.fromRGBO(255, 77, 141, .55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    canvas.drawCircle(c, r + 2, Paint()
      ..color = const Color.fromRGBO(54, 197, 240, .45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));

    canvas.save();
    canvas.translate(rect.left, rect.top);
    canvas.scale(k);
    const metal = Color(0xFF8A97A6);
    canvas.drawLine(const Offset(20, 0), const Offset(20, 5), Paint()
      ..color = metal
      ..strokeWidth = .8);
    canvas.drawRRect(RRect.fromLTRBR(18, 4.2, 22, 6.6, const Radius.circular(.6)), Paint()..color = metal);
    canvas.drawCircle(const Offset(20, 21), 15, Paint()..color = const Color(0xFF2B1846));
    final colours = discoFacetColours(d.hue);
    final seam = Paint()
      ..color = const Color(0xFF1A1030)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .35;
    for (var i = 0; i < discoFacets.length; i++) {
      canvas.drawPath(discoFacets[i], Paint()..color = colours[i]);
      canvas.drawPath(discoFacets[i], seam);
    }
    for (final (i, (band, column)) in discoGlintFacets.indexed) {
      final a = d.glints[i];
      if (a > 0) canvas.drawPath(discoFacets[band * 14 + column], Paint()..color = Color.fromRGBO(255, 255, 255, a));
    }
    canvas.drawCircle(const Offset(20, 21), 15, Paint()
      ..color = const Color(0xFF1B2A3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8);
    for (final (i, (star, origin, alpha)) in _sparkles.indexed) {
      final (opacity, scale) = d.sparkles[i];
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.scale(scale);
      canvas.translate(-origin.dx, -origin.dy);
      canvas.drawPath(star, Paint()..color = Color.fromRGBO(255, 255, 255, opacity * alpha));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PartyPainter old) =>
      old.frame != frame || old.placement != placement || old.cord != cord || old.party != party ||
      old.wave != wave || old.waveT != waveT;
}
