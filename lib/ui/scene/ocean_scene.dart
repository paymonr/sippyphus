import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../../domain/marks.dart';
import '../../domain/units.dart';
import '../theme/sip_theme.dart';
import 'party.dart';
import 'people.dart';
import 'scene_clock.dart';
import 'wave_pool.dart';
import 'waves.dart';

/// 0 at the start of a [seconds]-long loop, 1 halfway, back to 0: an
/// ease-in-out swing, like the mockup's two-keyframe CSS animations.
double _swing(double t, double seconds, {double delay = 0}) =>
    (1 - math.cos(((t - delay) / seconds) * 2 * math.pi)) / 2;

/// The lighthouse beacon's `oceanBeacon` pulse at [t] seconds.
({double opacity, double scale}) oceanBeaconPulse(double t) {
  final u = _swing(t, 3.4);
  return (opacity: .35 + .5 * u, scale: .94 + .14 * u);
}

/// The scenery's own colours: by day from the OceanToday mockup, by night a
/// moonlit version of the same coast.
class OceanColours {
  const OceanColours._({
    required this.beacon,
    required this.beaconRadius,
    required this.rock,
    required this.rockInk,
    required this.rockLight,
    required this.rockShade,
    required this.wall,
    required this.roof,
    required this.lamp,
    required this.surf,
    required this.gulls,
    required this.band,
    required this.bandEdge,
    required this.dunes,
    required this.kelp,
    required this.coral,
    required this.sail,
    required this.jib,
    required this.pennant,
    required this.mast,
    required this.boatInk,
    required this.stripe,
  });

  final Color beacon;
  final double beaconRadius;
  final Color rock, rockInk, rockLight, rockShade, wall, roof, lamp, surf;
  final List<Color> gulls;

  /// The distant sea at the horizon, top to bottom, and its top edge.
  final List<Color> band;
  final Color bandEdge;
  final List<Color> dunes, kelp, coral;
  final Color sail, jib, pennant, mast, boatInk, stripe;

  static const day = OceanColours._(
    beacon: Color.fromRGBO(255, 232, 150, .55),
    beaconRadius: 13,
    rock: Color(0xFF7F9097),
    rockInk: Color(0xFF3F6172),
    rockLight: Color(0xFFB3C1C5),
    rockShade: Color(0xFF65767D),
    wall: Color(0xFFF3EEE4),
    roof: Color(0xFFC9705F),
    lamp: Color(0xFFFFF2B2),
    surf: Color(0xFFFFFFFF),
    gulls: [Color(0xFF355C6E), Color(0xFF456C7E), Color(0xFF4A7285)],
    band: [Color(0xFF86C3D2), Color(0xFFA5D4DC), Color.fromRGBO(214, 236, 234, .6), Color.fromRGBO(237, 245, 238, 0)],
    bandEdge: Color.fromRGBO(122, 174, 188, .48),
    dunes: [Color(0xE0C7AD77), Color(0xFFDFC896)],
    kelp: [Color(0xFF1E7B6B), Color(0xFF2D9982)],
    coral: [Color(0xFFE07A66), Color(0xFFE89B7C)],
    sail: Color(0xFFFAF6EE),
    jib: Color(0xFFE67E66),
    pennant: Color(0xFFF4C96B),
    mast: Color(0xFF5A402E),
    boatInk: Color(0xFF12324A),
    stripe: Color(0xFF0E8A9A),
  );

  static const night = OceanColours._(
    beacon: Color.fromRGBO(255, 226, 140, .9),
    beaconRadius: 20,
    rock: Color(0xFF3B4A55),
    rockInk: Color(0xFF1B3042),
    rockLight: Color(0xFF5E707B),
    rockShade: Color(0xFF2E3B45),
    wall: Color(0xFFC9C6BC),
    roof: Color(0xFF8E4E42),
    lamp: Color(0xFFFFE58A),
    surf: Color(0xB3D8E6EE),
    gulls: [Color(0xFFA9C0CF), Color(0xFF9BB4C4), Color(0xFF8FAABB)],
    band: [Color(0xFF1A4A66), Color(0xFF235673), Color.fromRGBO(40, 78, 104, .6), Color.fromRGBO(29, 53, 80, 0)],
    bandEdge: Color.fromRGBO(140, 190, 215, .35),
    dunes: [Color(0xE06E6247), Color(0xFF85775A)],
    kelp: [Color(0xFF165E52), Color(0xFF1F7464)],
    coral: [Color(0xFFA65A4C), Color(0xFFB07260)],
    sail: Color(0xFFC9CCD0),
    jib: Color(0xFFA85A4A),
    pennant: Color(0xFFC9A35A),
    mast: Color(0xFF3E2C20),
    boatInk: Color(0xFF06182A),
    stripe: Color(0xFF2E8C99),
  );
}

/// Ocean: a seaside drawn full-screen behind Today's cards. The sea fills
/// from the bottom (the goal is high tide); a lighthouse stands on a rock in
/// the distant sea, gulls drift, a sailboat rides the surface and kelp sways
/// on the seabed. Depth marks stand at the right edge. The percentage is not
/// part of the scene: Today pins its buoy under the Daily intake card.
class OceanScene extends StatelessWidget {
  const OceanScene({
    super.key,
    required this.fraction,
    required this.goalMl,
    required this.unit,
    required this.people,
    required this.effect,
    required this.burstCount,
    this.party = Party.off,
  });
  final double fraction;
  final int goalMl;
  final VolumeUnit unit;
  final People people;
  final WaterEffect effect;
  final int burstCount;

  /// The goal's been met: the pool party is on.
  final Party party;

  /// The water never drops below [base] px or rises above [headroom] px from the top.
  static const base = 72.0, headroom = 80.0;

  /// Marks under the water, and above it (by day).
  static const markUnder = Color(0xFFD8F1F2), markAbove = Color(0xFF244F5E);

  /// The mockup's visible height (844 less its 72 px bar); the sky's features scale from it.
  static const _mockHeight = 772.0, _mockWidth = 390.0;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final dark = t.isDark;
    final c = dark ? OceanColours.night : OceanColours.day;
    final level = PartyPlacement.ocean.levelFor(fraction.clamp(0.0, 1.0), party);
    final still = effect == WaterEffect.still;
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight, w = box.maxWidth;
        final ky = h / _mockHeight, kx = w / _mockWidth;
        double surfaceFor(double l) => WavesPainter.surfaceHeight(h, l, base: base, headroom: headroom);
        final horizon = 322 * ky;
        final pool = WaveStyle.ocean.wavePool(w, burstCount);
        // The boat's middle, for riding the wave pool.
        const boatX = 54 + 26.0;
        return ClipRect(
          child: WavePoolPlayer(
            burstCount: burstCount,
            effect: effect,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(decoration: BoxDecoration(gradient: t.background)),
                ),
                if (dark) const Positioned.fill(child: CustomPaint(painter: _StarsPainter())),
                Positioned(
                  left: 32 * kx - 39,
                  top: 226 * ky - 39,
                  width: 156,
                  height: 156,
                  child: dark ? const _Moon(key: ValueKey('ocean-moon')) : const _Sun(key: ValueKey('ocean-sun')),
                ),
                Positioned(
                  key: const ValueKey('ocean-horizon'),
                  left: 0,
                  right: 0,
                  top: horizon,
                  height: 96,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: c.band,
                        stops: const [0, .45, .8, 1],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: horizon,
                  height: 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.bandEdge)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          c.bandEdge.withValues(alpha: c.bandEdge.a * .54),
                          c.bandEdge.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 264 * ky,
                  width: 100,
                  height: 80,
                  child: SceneTimeBuilder(
                    builder: (context, time) => CustomPaint(
                      key: const ValueKey('ocean-lighthouse'),
                      painter: _LighthousePainter(c, oceanBeaconPulse(time)),
                    ),
                  ),
                ),
                for (final g in _gulls)
                  Positioned(
                    left: g.left * kx,
                    top: g.top * ky,
                    width: g.size.width,
                    height: g.size.height,
                    child: SceneTimeBuilder(
                      builder: (context, time) {
                        final u = _swing(time, g.seconds, delay: g.delay);
                        return Opacity(
                          opacity: g.opacity,
                          child: Transform.translate(
                            offset: Offset(g.dx * u, g.dy * u),
                            child: Transform.rotate(
                              angle: (g.fromDeg + (g.toDeg - g.fromDeg) * u) * math.pi / 180,
                              child: CustomPaint(
                                key: ValueKey('ocean-gull-${_gulls.indexOf(g)}'),
                                painter: _GullPainter(c.gulls[_gulls.indexOf(g)], g.stroke),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                Positioned.fill(
                  child: WaterLayers(
                    level: level,
                    base: base,
                    headroom: headroom,
                    style: WaveStyle.ocean,
                    people: people,
                    effect: effect,
                    burstCount: burstCount,
                    party: party,
                    partyPlacement: PartyPlacement.ocean,
                    laneStart: .06,
                    laneEnd: .88,
                    floor: SceneTimeBuilder(
                      key: const ValueKey('ocean-seabed'),
                      builder: (context, time) => CustomPaint(painter: _SeabedPainter(c, time)),
                    ),
                  ),
                ),
                GlidingLevel(
                  level: level,
                  effect: effect,
                  builder: (context, shown) => Positioned(
                    left: 54,
                    bottom: surfaceFor(shown) - 5,
                    width: 52,
                    height: 44,
                    child: WaveTimeBuilder(
                      builder: (context, wt) {
                        final ride = pool.playing(wt);
                        return Transform(
                          key: const ValueKey('ocean-boat-ride'),
                          alignment: Alignment.bottomCenter,
                          transform: Matrix4.translationValues(0, ride ? -pool.heightAt(boatX, wt!) : 0, 0)
                            ..rotateZ(ride ? pool.tiltAt(boatX, wt!) : 0),
                          child: SceneTimeBuilder(
                            builder: (context, time) {
                              final u = still ? 0.0 : _swing(time, 3.8);
                              return Transform.translate(
                                offset: Offset(0, -4 * u),
                                child: Transform.rotate(
                                  alignment: Alignment.bottomCenter,
                                  angle: (-2.8 + 5.8 * u) * math.pi / 180,
                                  child: CustomPaint(key: const ValueKey('ocean-boat'), painter: _BoatPainter(c)),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
                for (final ml in poolMarksMl(goalMl, unit))
                  GlidingLevel(
                    level: level,
                    builder: (context, shown) => Positioned(
                      right: 14,
                      bottom: surfaceFor(ml / goalMl),
                      child: _Mark(label: markLabel(ml, unit), under: ml / goalMl <= shown, dark: dark),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Gull {
  const _Gull(
    this.left,
    this.top,
    this.size,
    this.stroke,
    this.opacity,
    this.seconds,
    this.delay,
    this.dx,
    this.dy,
    this.fromDeg,
    this.toDeg,
  );
  final double left, top;
  final Size size;
  final double stroke, opacity, seconds, delay, dx, dy, fromDeg, toDeg;
}

/// The mockup's gulls: `oceanGullA` drifts right and up, `oceanGullB` left and up.
const _gulls = [
  _Gull(112, 244, Size(26, 12), 1.6, 1, 9, 0, 28, -7, -2, 3),
  _Gull(224, 266, Size(20, 10), 1.5, 1, 11, -3, -24, -5, 2, -2.5),
  _Gull(162, 280, Size(16, 8), 1.4, .75, 13, -6, 28, -7, -2, 3),
];

class _Mark extends StatelessWidget {
  const _Mark({required this.label, required this.under, required this.dark});
  final String label;
  final bool under, dark;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final colour = under ? OceanScene.markUnder : (dark ? const Color(0xFFC9DCE4) : OceanScene.markAbove);
    final tick = under ? const Color(0xFFFFFFFF) : (dark ? const Color(0xFFF3A08A) : const Color(0xFFB4462F));
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            textScaler: TextScaler.noScaling,
            style: t
                .body(9.5, weight: FontWeight.w800, color: colour)
                .copyWith(
                  letterSpacing: .3,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  shadows: under
                      ? const [Shadow(offset: Offset(0, 1), blurRadius: 2, color: Color.fromRGBO(6, 45, 79, .65))]
                      : null,
                ),
          ),
          const SizedBox(width: 4),
          Container(
            width: 8,
            height: 2,
            decoration: BoxDecoration(color: tick, borderRadius: BorderRadius.circular(1)),
          ),
        ],
      ),
    );
  }
}

/// A soft sun glow; the box is twice the mockup's 78 px so the glow can spread.
class _Sun extends StatelessWidget {
  const _Sun({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox.square(
      dimension: 78,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            // CSS sizes a circle's gradient to the box's corner: half the side times √2.
            radius: .707,
            colors: [
              Color.fromRGBO(255, 244, 200, .95),
              Color.fromRGBO(255, 244, 200, .95),
              Color.fromRGBO(252, 222, 146, .5),
              Color.fromRGBO(252, 222, 146, 0),
            ],
            stops: [0, .34, .56, 1],
          ),
        ),
      ),
    ),
  );
}

/// A pale moon with a faint halo, where the sun is by day.
class _Moon extends StatelessWidget {
  const _Moon({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox.square(
      dimension: 78,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            radius: .707,
            colors: [
              Color(0xFFEEF0E4),
              Color(0xFFEEF0E4),
              Color.fromRGBO(206, 222, 242, .3),
              Color.fromRGBO(206, 222, 242, 0),
            ],
            stops: [0, .2, .26, 1],
          ),
        ),
      ),
    ),
  );
}

class _StarsPainter extends CustomPainter {
  const _StarsPainter();

  static const _stars = [
    (.08, .05, 1.1),
    (.22, .12, .8),
    (.31, .04, 1.0),
    (.45, .09, .7),
    (.58, .03, 1.2),
    (.67, .14, .8),
    (.79, .07, 1.0),
    (.92, .11, .8),
    (.15, .2, .7),
    (.52, .19, .9),
    (.72, .24, .7),
    (.88, .2, 1.0),
    (.38, .26, .7),
    (.04, .3, .8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color.fromRGBO(255, 255, 255, .6);
    for (final (x, y, r) in _stars) {
      canvas.drawCircle(Offset(x * size.width, y * size.height), r, p);
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => false;
}

Paint _fill(Color c) => Paint()..color = c;
Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The mockup's 100×80 lighthouse, keeper's hut and rock, path for path.
class _LighthousePainter extends CustomPainter {
  _LighthousePainter(this.c, this.pulse);
  final OceanColours c;
  final ({double opacity, double scale}) pulse;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(62, 9);
    canvas.scale(pulse.scale);
    canvas.drawCircle(
      Offset.zero,
      c.beaconRadius,
      _fill(c.beacon.withValues(alpha: c.beacon.a * pulse.opacity))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.restore();

    final rock = Path()
      ..moveTo(0, 72)
      ..quadraticBezierTo(8, 66, 18, 67)
      ..quadraticBezierTo(24, 58, 34, 58)
      ..quadraticBezierTo(40, 50, 50, 51)
      ..quadraticBezierTo(56, 44, 66, 46)
      ..quadraticBezierTo(76, 44, 82, 52)
      ..quadraticBezierTo(90, 55, 94, 63)
      ..quadraticBezierTo(99, 67, 100, 72)
      ..lineTo(100, 80)
      ..lineTo(0, 80)
      ..close();
    canvas.drawPath(rock, _fill(c.rock));
    canvas.drawPath(rock, _stroke(c.rockInk, 1));
    canvas.drawPath(
      Path()
        ..moveTo(12, 69)
        ..quadraticBezierTo(20, 63, 28, 66)
        ..moveTo(46, 56)
        ..quadraticBezierTo(54, 50, 62, 53)
        ..moveTo(76, 51)
        ..quadraticBezierTo(84, 53, 88, 60),
      _stroke(c.rockLight, 1.4),
    );
    canvas.drawPath(
      Path()
        ..moveTo(30, 80)
        ..quadraticBezierTo(34, 70, 44, 70)
        ..quadraticBezierTo(54, 69, 58, 80)
        ..close(),
      _fill(c.rockShade),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 81), width: 108, height: 8),
      _fill(const Color(0xFF2F5566).withValues(alpha: .22)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-2, 80)
        ..quadraticBezierTo(50, 76, 102, 80),
      _stroke(c.surf.withValues(alpha: c.surf.a * .8), 1.6),
    );

    // The keeper's hut.
    final ink = _stroke(c.rockInk, 1);
    const hut = Rect.fromLTRB(38, 47, 50, 56);
    canvas.drawRect(hut, _fill(c.wall));
    canvas.drawRect(hut, ink);
    final roof = Path()
      ..moveTo(36.5, 47.5)
      ..lineTo(44, 41.5)
      ..lineTo(51.5, 47.5)
      ..close();
    canvas.drawPath(roof, _fill(c.roof));
    canvas.drawPath(roof, ink);
    canvas.drawRect(const Rect.fromLTWH(42.5, 50.5, 3, 5.5), _fill(c.rockInk));

    // The tower, its bands, gallery, lamp room and cap.
    final tower = Path()
      ..moveTo(54.5, 52)
      ..lineTo(57.5, 16)
      ..lineTo(66.5, 16)
      ..lineTo(69.5, 52)
      ..close();
    canvas.drawPath(tower, _fill(c.wall));
    Path band(double y0, double y1, double l0, double r0, double l1, double r1) => Path()
      ..moveTo(l0, y0)
      ..lineTo(r0, y0)
      ..lineTo(r1, y1)
      ..lineTo(l1, y1)
      ..close();
    final bands = Path()
      ..addPath(band(30.4, 37.6, 56.3, 67.7, 55.7, 68.3), Offset.zero)
      ..addPath(band(44.8, 52, 55.1, 68.9, 54.5, 69.5), Offset.zero)
      ..addPath(band(16, 23.2, 57.5, 66.5, 56.9, 67.1), Offset.zero);
    canvas.drawPath(bands, _fill(c.roof));
    canvas.drawPath(tower, ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(54.5, 13.5, 15, 2.8), const Radius.circular(1)),
      _fill(c.rockInk),
    );
    const lamp = Rect.fromLTWH(58.5, 6.5, 7, 7);
    canvas.drawRect(lamp, _fill(c.lamp));
    canvas.drawRect(lamp, ink);
    final cap = Path()
      ..moveTo(57, 7)
      ..lineTo(62, 2)
      ..lineTo(67, 7)
      ..close();
    canvas.drawPath(cap, _fill(c.roof));
    canvas.drawPath(cap, ink);

    canvas.drawPath(
      Path()
        ..moveTo(-4, 73)
        ..quadraticBezierTo(2, 69, 8, 73)
        ..moveTo(90, 70)
        ..quadraticBezierTo(95, 66, 101, 70)
        ..moveTo(20, 76)
        ..quadraticBezierTo(25, 73, 30, 76),
      _stroke(c.surf.withValues(alpha: c.surf.a * .85), 1.4),
    );
  }

  @override
  bool shouldRepaint(_LighthousePainter old) => old.c != c || old.pulse != pulse;
}

/// A gull: two arcs, drawn from the mockup's 26×12 view box.
class _GullPainter extends CustomPainter {
  _GullPainter(this.colour, this.stroke);
  final Color colour;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 26, size.height / 12);
    canvas.drawPath(
      Path()
        ..moveTo(1, 8)
        ..quadraticBezierTo(6.5, 2, 13, 6.5)
        ..quadraticBezierTo(19.5, 2, 25, 8),
      _stroke(colour, stroke),
    );
  }

  @override
  bool shouldRepaint(_GullPainter old) => old.colour != colour || old.stroke != stroke;
}

/// The mockup's 52×44 sailboat.
class _BoatPainter extends CustomPainter {
  _BoatPainter(this.c);
  final OceanColours c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(const Offset(25, 6), const Offset(25, 31), _stroke(c.mast, 2));
    void shape(List<Offset> points, Color fill, double ink) {
      final p = Path()..addPolygon(points, true);
      canvas.drawPath(p, _fill(fill));
      if (ink > 0) canvas.drawPath(p, _stroke(c.boatInk, ink));
    }

    shape(const [Offset(25, 7), Offset(43, 29), Offset(25, 29)], c.sail, 1.3);
    shape(const [Offset(23, 12), Offset(10, 29), Offset(23, 29)], c.jib, 1.3);
    shape(const [Offset(25, 6), Offset(33, 9), Offset(25, 11)], c.pennant, 0);
    shape(const [Offset(6, 31), Offset(46, 31), Offset(40, 40), Offset(12, 40)], c.sail, 1.5);
    canvas.drawLine(const Offset(9, 35.5), const Offset(43, 35.5), _stroke(c.stripe, 2)..strokeCap = StrokeCap.butt);
  }

  @override
  bool shouldRepaint(_BoatPainter old) => old.c != c;
}

/// Sand dunes, swaying kelp and coral, from the mockup's 390×84 seabed,
/// standing on the bottom of its box. The dunes stretch to the width; the
/// kelp and coral keep their size and stay near their edges.
class _SeabedPainter extends CustomPainter {
  _SeabedPainter(this.c, this.t);
  final OceanColours c;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.save();
    canvas.translate(0, size.height - 84);
    canvas.save();
    canvas.scale(w / 390, 1);
    canvas.drawPath(
      Path()
        ..moveTo(0, 44)
        ..quadraticBezierTo(95, 24, 195, 40)
        ..quadraticBezierTo(295, 56, 390, 32)
        ..lineTo(390, 84)
        ..lineTo(0, 84)
        ..close(),
      _fill(c.dunes[0]),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 54)
        ..quadraticBezierTo(110, 38, 220, 52)
        ..quadraticBezierTo(330, 66, 390, 46)
        ..lineTo(390, 84)
        ..lineTo(0, 84)
        ..close(),
      _fill(c.dunes[1]),
    );
    canvas.restore();

    void sway(Offset pivot, double seconds, double delay, void Function() draw) {
      final u = _swing(t, seconds, delay: delay);
      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate((-4 + 9 * u) * math.pi / 180);
      canvas.translate(-pivot.dx, -pivot.dy);
      draw();
      canvas.restore();
    }

    sway(const Offset(18, 66), 5.5, 0, () {
      canvas.drawPath(
        Path()
          ..moveTo(18, 66)
          ..quadraticBezierTo(10, 44, 19, 24)
          ..quadraticBezierTo(25, 12, 16, 2),
        _stroke(c.kelp[0], 3.6),
      );
      canvas.drawPath(
        Path()
          ..moveTo(26, 68)
          ..quadraticBezierTo(34, 50, 26, 32)
          ..quadraticBezierTo(21, 20, 29, 10),
        _stroke(c.kelp[1], 2.8),
      );
    });
    canvas.drawPath(
      Path()
        ..moveTo(44, 62)
        ..lineTo(44, 46)
        ..moveTo(44, 54)
        ..lineTo(36, 46)
        ..moveTo(44, 52)
        ..lineTo(52, 44)
        ..moveTo(52, 62)
        ..lineTo(52, 50),
      _stroke(c.coral[0], 3.2),
    );

    // The right-hand kelp and coral, kept by the right edge.
    canvas.translate(w - 390, 0);
    sway(const Offset(364, 62), 6.2, -2, () {
      canvas.drawPath(
        Path()
          ..moveTo(364, 62)
          ..quadraticBezierTo(356, 42, 366, 24)
          ..quadraticBezierTo(372, 14, 363, 4),
        _stroke(c.kelp[0], 3.4),
      );
    });
    canvas.drawPath(
      Path()
        ..moveTo(336, 60)
        ..lineTo(336, 47)
        ..moveTo(336, 53)
        ..lineTo(329, 46)
        ..moveTo(336, 52)
        ..lineTo(343, 45),
      _stroke(c.coral[1], 3),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SeabedPainter old) => old.c != c || old.t != t;
}
