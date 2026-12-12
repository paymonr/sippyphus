import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'party_toys.dart';
import 'people.dart';

/// The pool party once the day's goal is met, ported from the *TodayParty
/// mockups: a burst when a drink reaches the goal, then the party for the
/// rest of the day.

/// How long the burst plays before the party settles.
const partyBurstSeconds = 3.6;

/// What Today's numbers changing means for the party.
enum PartyCue { off, party, burst }

/// [after] is today's total over the goal now, [before] what it was (null when
/// Today has only just opened), [drank] whether a drink was logged in between.
PartyCue partyCue({double? before, required double after, bool drank = false}) {
  if (!(after >= 1)) return PartyCue.off;
  if (drank && before != null && before < 1) return PartyCue.burst;
  return PartyCue.party;
}

enum PartyPhase { burst, party }

/// Whether the party is on and, if a drink just started it, the scene time
/// (seconds on the scene clock) its burst began.
@immutable
class Party {
  const Party({required this.on, this.burstStart, this.seed = 0});
  static const off = Party(on: false);

  final bool on;
  final double? burstStart;

  /// Picks the guests' toy colours and who the beach ball goes to.
  final int seed;

  /// Seconds into the party at scene time [t]. Without a burst the party is
  /// already settled, but it keeps moving with the clock.
  double elapsedAt(double t) {
    final start = burstStart;
    return start == null ? _settled + t : math.max(0, t - start);
  }

  static const _settled = 4.5;

  PartyPhase phaseAt(double t) => elapsedAt(t) < partyBurstSeconds ? PartyPhase.burst : PartyPhase.party;

  @override
  bool operator ==(Object other) =>
      other is Party && other.on == on && other.burstStart == burstStart && other.seed == seed;

  @override
  int get hashCode => Object.hash(on, burstStart, seed);
}

/// Where a look puts its party, in the scene's pixels. Each look passes one
/// to its [WaterLayers]; a new look adds its own constant.
@immutable
class PartyPlacement {
  const PartyPlacement({
    required this.name,
    required this.kinds,
    required this.discoX,
    required this.discoSize,
    required this.discoRest,
    required this.glowOpacity,
    this.beamColours,
    required this.beamWidth,
    required this.beamLength,
    required this.spotDistance,
    required this.spotSize,
    required this.beamOpacity,
    required this.spotOpacity,
    required this.sweep,
    required this.peopleFrom,
    required this.peopleTo,
    required this.peopleMin,
    required this.peopleMax,
    this.drift = 3.5,
    required this.jump,
    required this.stagger,
    this.sink = 7,
    required this.toyScale,
    this.outlined = false,
    required this.beachBall,
    required this.ballLift,
    this.partyFill = 1,
  });

  final String name;

  /// The toys handed out, in turn, swimmers first.
  final List<ToyKind> kinds;

  /// The disco ball's cord, as a fraction of the width; the ball's size; and
  /// where its top comes to rest, px from the top. It drops from just above.
  final double discoX, discoSize, discoRest;

  /// The rainbow glow behind the ball: (during the burst, at the party).
  final (double, double) glowOpacity;

  /// Each beam's (bright, faded, spot) colours; null for rainbow beams whose hue cycles.
  final List<(Color, Color, Color)>? beamColours;

  /// Beam width and length, the spots' distance from the ball and size: (base, step).
  /// Beam i adds `step * (i % 3)` (widths, distances, sizes) or `step * (i % 2)` (lengths).
  final (double, double) beamWidth, beamLength, spotDistance, spotSize;

  /// (during the burst, at the party).
  final (double, double) beamOpacity, spotOpacity, sweep;

  /// Where people float, as percentages of the width: spread from..to, then
  /// drifting [drift] either way within min..max.
  final double peopleFrom, peopleTo, peopleMin, peopleMax, drift;

  /// How high people leap onto their toys (px).
  final double jump;

  /// (first leap at s, then every s, for every n people) in the burst.
  final (double, double, int) stagger;

  /// How far a toy's bottom sits under the surface (px).
  final double sink;

  /// Toys are drawn at this scale, with dark outlines when [outlined] (Pool's look).
  final double toyScale;
  final bool outlined;

  /// The beach ball's size, and how high it flies above the surface between hits (px).
  final double beachBall, ballLift;

  /// At the party the water sits no higher than this (0–1 of the look's own
  /// range), as in the party mockups, so the ball and the toys have room.
  final double partyFill;

  /// The water level a look draws for [level] while [party] is on or off.
  double levelFor(double level, Party party) => party.on ? math.min(level, partyFill) : level;

  @override
  String toString() => 'PartyPlacement.$name';

  static const _poolBeams = [
    (Color.fromRGBO(255, 210, 63, .88), Color.fromRGBO(255, 224, 112, .42), Color(0xFFFFD23F)),
    (Color.fromRGBO(255, 90, 95, .82), Color.fromRGBO(255, 140, 145, .36), Color(0xFFFF5A5F)),
    (Color.fromRGBO(20, 184, 166, .82), Color.fromRGBO(94, 234, 212, .38), Color(0xFF14B8A6)),
    (Color.fromRGBO(59, 130, 246, .80), Color.fromRGBO(130, 174, 250, .40), Color(0xFF3B82F6)),
    (Color.fromRGBO(255, 138, 0, .82), Color.fromRGBO(255, 190, 92, .38), Color(0xFFFF8A00)),
    (Color.fromRGBO(255, 122, 182, .80), Color.fromRGBO(255, 180, 214, .36), Color(0xFFFF7AB6)),
  ];

  /// Pool: the whole screen. The ball hangs in the gap below Today's first card, the
  /// water settling just under it.
  static const pool = PartyPlacement(
    name: 'pool',
    kinds: [
      ToyKind.doughnut, ToyKind.flamingo, ToyKind.pizza, ToyKind.crocodile, ToyKind.twinLounger, ToyKind.watermelon,
      ToyKind.boat, ToyKind.unicorn, ToyKind.turtle, ToyKind.clamshell, ToyKind.pineapple, ToyKind.starfish,
      ToyKind.swan, ToyKind.duck, ToyKind.whale, ToyKind.tube, ToyKind.lounger,
    ],
    discoX: .5, discoSize: 68, discoRest: 318, glowOpacity: (.65, .32),
    beamColours: _poolBeams,
    beamWidth: (64, 14), beamLength: (310, 80), spotDistance: (110, 48), spotSize: (16, 7),
    beamOpacity: (.28, .13), spotOpacity: (.42, .20), sweep: (24, 6.4),
    peopleFrom: 11, peopleTo: 81, peopleMin: 10, peopleMax: 82, jump: 32, stagger: (.2, .13, 5),
    toyScale: 1.6, outlined: true, beachBall: 17, ballLift: 20, partyFill: .42,
  );

  /// Beaker: inside the tank, the ball hanging just under its rim, rainbow beams.
  static const deep = PartyPlacement(
    name: 'deep',
    kinds: [
      ToyKind.flamingo, ToyKind.doughnut, ToyKind.watermelon, ToyKind.unicorn, ToyKind.crocodile, ToyKind.clamshell,
      ToyKind.pizza, ToyKind.turtle, ToyKind.swan, ToyKind.pineapple, ToyKind.starfish, ToyKind.boat,
      ToyKind.twinLounger, ToyKind.duck, ToyKind.whale, ToyKind.tube, ToyKind.lounger,
    ],
    discoX: .5, discoSize: 58, discoRest: 4, glowOpacity: (.65, .34),
    beamWidth: (34, 8), beamLength: (175, 35), spotDistance: (72, 34), spotSize: (11, 5),
    beamOpacity: (.34, .16), spotOpacity: (.50, .24), sweep: (24, 6.5),
    peopleFrom: 15, peopleTo: 85, peopleMin: 14, peopleMax: 86, jump: 28, stagger: (.2, .14, 4),
    toyScale: 1.5, beachBall: 15, ballLift: 22, partyFill: .49,
  );

  /// Hill: the ball hangs over the lake at the foot of the hill; everyone floats in the lake.
  static const hill = PartyPlacement(
    name: 'hill',
    kinds: [
      ToyKind.swan, ToyKind.pizza, ToyKind.turtle, ToyKind.pineapple, ToyKind.boat, ToyKind.starfish,
      ToyKind.twinLounger, ToyKind.flamingo, ToyKind.doughnut, ToyKind.watermelon, ToyKind.unicorn,
      ToyKind.crocodile, ToyKind.clamshell, ToyKind.duck, ToyKind.whale, ToyKind.tube, ToyKind.lounger,
    ],
    discoX: .38, discoSize: 64, discoRest: 14, glowOpacity: (.62, .30),
    beamColours: [
      (Color.fromRGBO(224, 159, 62, .85), Color.fromRGBO(244, 211, 94, .40), Color(0xFFE09F3E)),
      (Color.fromRGBO(217, 123, 102, .82), Color.fromRGBO(200, 85, 61, .36), Color(0xFFD97B66)),
      (Color.fromRGBO(77, 139, 122, .80), Color.fromRGBO(111, 164, 218, .36), Color(0xFF4D8B7A)),
      (Color.fromRGBO(43, 108, 176, .78), Color.fromRGBO(111, 164, 218, .38), Color(0xFF2B6CB0)),
      (Color.fromRGBO(244, 211, 94, .85), Color.fromRGBO(224, 159, 62, .38), Color(0xFFF4D35E)),
      (Color.fromRGBO(200, 85, 61, .78), Color.fromRGBO(217, 123, 102, .36), Color(0xFFC8553D)),
    ],
    beamWidth: (40, 10), beamLength: (195, 40), spotDistance: (88, 38), spotSize: (13, 6),
    beamOpacity: (.32, .15), spotOpacity: (.44, .22), sweep: (23, 6.2),
    peopleFrom: 11, peopleTo: 89, peopleMin: 9, peopleMax: 91, drift: 3.5, jump: 28, stagger: (.22, .13, 4),
    sink: 11, toyScale: 1.5, beachBall: 16, ballLift: 9,
  );

  /// Flask: inside the round flask, the ball hanging from its neck.
  static const flask = PartyPlacement(
    name: 'flask',
    kinds: [
      ToyKind.unicorn, ToyKind.clamshell, ToyKind.starfish, ToyKind.doughnut, ToyKind.swan, ToyKind.pineapple,
      ToyKind.flamingo, ToyKind.watermelon, ToyKind.pizza, ToyKind.turtle, ToyKind.crocodile, ToyKind.boat,
      ToyKind.twinLounger, ToyKind.duck, ToyKind.whale, ToyKind.tube, ToyKind.lounger,
    ],
    discoX: .5, discoSize: 56, discoRest: 4, glowOpacity: (.62, .30),
    beamColours: [
      (Color.fromRGBO(75, 183, 228, .85), Color.fromRGBO(158, 227, 245, .40), Color(0xFF4BB7E4)),
      (Color.fromRGBO(255, 202, 58, .85), Color.fromRGBO(255, 220, 120, .40), Color(0xFFFFCA3A)),
      (Color.fromRGBO(255, 117, 143, .80), Color.fromRGBO(255, 165, 185, .36), Color(0xFFFF758F)),
      (Color.fromRGBO(56, 178, 172, .82), Color.fromRGBO(120, 218, 212, .38), Color(0xFF38B2AC)),
      (Color.fromRGBO(167, 139, 250, .78), Color.fromRGBO(196, 181, 253, .36), Color(0xFFA78BFA)),
      (Color.fromRGBO(6, 106, 142, .72), Color.fromRGBO(75, 183, 228, .36), Color(0xFF066A8E)),
    ],
    beamWidth: (32, 8), beamLength: (165, 30), spotDistance: (66, 28), spotSize: (11, 5),
    beamOpacity: (.32, .15), spotOpacity: (.44, .22), sweep: (24, 6.4),
    peopleFrom: 22, peopleTo: 78, peopleMin: 20, peopleMax: 80, drift: 3, jump: 26, stagger: (.2, .16, 3),
    toyScale: 1.4, beachBall: 15, ballLift: 18, partyFill: .51,
  );

  /// Ocean: Pool's party out at sea (gold and sky-blue beams, no outlines). The %
  /// buoy isn't in the scene, so people spread right; they keep clear of the sailboat on the left.
  static const ocean = PartyPlacement(
    name: 'ocean',
    kinds: [
      ToyKind.doughnut, ToyKind.flamingo, ToyKind.pizza, ToyKind.crocodile, ToyKind.twinLounger, ToyKind.watermelon,
      ToyKind.boat, ToyKind.unicorn, ToyKind.turtle, ToyKind.clamshell, ToyKind.pineapple, ToyKind.starfish,
      ToyKind.swan, ToyKind.duck, ToyKind.whale, ToyKind.tube, ToyKind.lounger,
    ],
    discoX: .5, discoSize: 68, discoRest: 318, glowOpacity: (.65, .32),
    beamColours: [
      (Color.fromRGBO(244, 201, 107, .88), Color.fromRGBO(255, 224, 140, .42), Color(0xFFF4C96B)),
      (Color.fromRGBO(255, 90, 95, .82), Color.fromRGBO(255, 140, 145, .36), Color(0xFFFF5A5F)),
      (Color.fromRGBO(20, 184, 166, .82), Color.fromRGBO(94, 234, 212, .38), Color(0xFF14B8A6)),
      (Color.fromRGBO(56, 189, 248, .80), Color.fromRGBO(125, 211, 252, .40), Color(0xFF38BDF8)),
      (Color.fromRGBO(255, 138, 0, .82), Color.fromRGBO(255, 190, 92, .38), Color(0xFFFF8A00)),
      (Color.fromRGBO(255, 122, 182, .80), Color.fromRGBO(255, 180, 214, .36), Color(0xFFFF7AB6)),
    ],
    beamWidth: (64, 14), beamLength: (310, 80), spotDistance: (110, 48), spotSize: (16, 7),
    beamOpacity: (.28, .13), spotOpacity: (.42, .20), sweep: (24, 6.4),
    peopleFrom: 34, peopleTo: 88, peopleMin: 32, peopleMax: 90, jump: 32, stagger: (.2, .13, 5),
    toyScale: 1.6, beachBall: 17, ballLift: 20, partyFill: .42,
  );

  static const all = [deep, hill, flask, pool, ocean];
}

const _toyColours = [Color(0xFFFFD23F), Color(0xFF14B8A6), Color(0xFFFF5A5F), Color(0xFFFF8A00)];

/// Someone at the party: a swimmer or floater, now on a toy.
@immutable
class PartyGuest {
  const PartyGuest({required this.wasSwimmer, required this.kind, required this.cap, required this.skin,
      required this.suit, required this.ring, required this.mat, required this.toy, required this.hair,
      required this.phase, required this.speed});
  final bool wasSwimmer;
  final ToyKind kind;
  final Color cap, skin, suit, ring, mat, toy, hair;

  /// Where in their drift and bob they start (radians), and how fast they drift.
  final double phase, speed;
}

/// Everyone in the water, swimmers first, each on the next toy in [kinds].
List<PartyGuest> partyGuests(People people, {required int seed, required List<ToyKind> kinds}) {
  final base = seed & 0xFFFFFFFF;
  var k = 0;
  ToyKind next() => kinds[k++ % kinds.length];
  return [
    for (final (i, s) in people.swimmers.indexed)
      () {
        final r = seededRandom(base, 400 + i);
        return PartyGuest(
            wasSwimmer: true, kind: next(), cap: s.cap, skin: s.skin, suit: s.cap, ring: pick(r, ringColours),
            mat: pick(r, matColours), toy: pick(r, _toyColours), hair: pick(r, hairColours),
            phase: r() * 2 * math.pi, speed: 0.35 + r() * 0.22);
      }(),
    for (final (i, f) in people.floaters.indexed)
      () {
        final r = seededRandom(base, 500 + i);
        return PartyGuest(
            wasSwimmer: false, kind: next(), cap: f.suit, skin: f.skin, suit: f.suit, ring: f.ring, mat: f.mat,
            toy: pick(r, _toyColours), hair: f.hair, phase: r() * 2 * math.pi, speed: 0.3 + r() * 0.22);
      }(),
  ];
}

// ---------------------------------------------------------------------------
// One moment of the party, worked out without drawing anything.

/// The disco ball at a moment: where it hangs, its hue shift (degrees), its
/// glow, the eight twinkling facet highlights (opacity 0–1) and the two
/// sparkles (opacity, scale).
@immutable
class DiscoFrame {
  const DiscoFrame({required this.rect, required this.hue, required this.glowOpacity, required this.glowTurn,
      required this.glints, required this.sparkles});
  final Rect rect;
  final double hue, glowOpacity, glowTurn;
  final List<double> glints;
  final List<(double, double)> sparkles;

  /// The middle of the ball itself (the hanger sits above it).
  Offset get centre => Offset(rect.center.dx, rect.top + rect.height * 21 / 40);
}

/// A light beam fanning down from [from], turned [angle] radians from straight down.
@immutable
class BeamFrame {
  const BeamFrame({required this.from, required this.angle, required this.width, required this.length,
      required this.bright, required this.faded, required this.opacity});
  final Offset from;
  final double angle, width, length, opacity;
  final Color bright, faded;
}

@immutable
class SpotFrame {
  const SpotFrame(this.centre, this.size, this.colour, this.opacity);
  final Offset centre;
  final double size, opacity;
  final Color colour;
}

/// Someone on their toy: [x] is the middle, [bottom] the toy's bottom (px from
/// the top), [tilt] radians. Until they leap, swimmers are still swimming.
@immutable
class GuestFrame {
  const GuestFrame({required this.guest, required this.x, required this.bottom, required this.tilt,
      required this.facingRight, required this.asSwimmer});
  final PartyGuest guest;
  final double x, bottom, tilt;
  final bool facingRight, asSwimmer;
}

/// A splash as someone lands on their toy: 0 → 1 over its life.
@immutable
class SplashFrame {
  const SplashFrame({required this.x, required this.surface, required this.progress, required this.flip});
  final double x, surface, progress;
  final bool flip;
}

/// The beach ball: [rect] unsquashed, squashed by [squash] (0–1) as it touches someone.
@immutable
class BallFrame {
  const BallFrame({required this.rect, required this.squash, required this.angle, required this.opacity});
  final Rect rect;
  final double squash, angle, opacity;
}

@immutable
class PartyFrame {
  const PartyFrame({required this.phase, required this.disco, required this.beams, required this.spots,
      required this.guests, required this.splashes, required this.ball, required this.hitter, required this.dip});
  final PartyPhase phase;
  final DiscoFrame disco;
  final List<BeamFrame> beams;
  final List<SpotFrame> spots;
  final List<GuestFrame> guests;
  final List<SplashFrame> splashes;
  final BallFrame? ball;

  /// Who last hit the beach ball (-1 for nobody), and how far they dip, 0–1.
  final int hitter;
  final double dip;
}

/// The party [elapsed] seconds in, in a scene of [size] whose water surface is
/// [surface] px from the top.
PartyFrame partyFrame(PartyPlacement p,
    {required Size size,
    required double surface,
    required List<PartyGuest> guests,
    required double elapsed,
    required BeachBallRally rally}) {
  final e = math.max(0.0, elapsed);
  final burst = e < partyBurstSeconds;
  double pick2((double, double) v) => burst ? v.$1 : v.$2;
  final w = size.width;

  // The disco ball drops in over 1.05 s, easing out.
  final drop = 1 - math.pow(1 - math.min(1.0, e / 1.05), 3).toDouble();
  final from = -p.discoSize - 2;
  final top = from + (p.discoRest - from) * drop;
  final glintSeconds = burst ? 1.05 : 2.8;
  final disco = DiscoFrame(
    rect: Rect.fromLTWH(w * p.discoX - p.discoSize / 2, top, p.discoSize, p.discoSize),
    hue: (e / 6 * 360) % 360,
    glowOpacity: pick2(p.glowOpacity),
    glowTurn: (e / 5) % 1 * 2 * math.pi,
    glints: [for (var k = 0; k < 8; k++) _glint(_frac(e / glintSeconds + k / 8))],
    sparkles: [
      _sparkle(_frac(e / (burst ? .75 : 1.9))),
      _sparkle(_frac((e + (burst ? .4 : 1.0)) / (burst ? .85 : 2.2))),
    ],
  );

  // Beams and spots sweep round from the ball.
  final centre = disco.centre, beams = <BeamFrame>[], spots = <SpotFrame>[];
  for (var i = 0; i < 6; i++) {
    final deg = (i * 60 + e * pick2(p.sweep) + math.sin(e * .4 + i) * 5) % 360;
    final a = deg * math.pi / 180;
    final (bright, faded, spot) = p.beamColours?[i] ?? _rainbowBeam((i * 60 + e * 45) % 360);
    beams.add(BeamFrame(
        from: centre, angle: a, width: p.beamWidth.$1 + p.beamWidth.$2 * (i % 3),
        length: p.beamLength.$1 + p.beamLength.$2 * (i % 2), bright: bright, faded: faded,
        opacity: pick2(p.beamOpacity) * (.86 + (i % 2) * .2)));
    final d = p.spotDistance.$1 + p.spotDistance.$2 * (i % 3);
    spots.add(SpotFrame(centre + Offset(-math.sin(a) * d, math.cos(a) * d), p.spotSize.$1 + p.spotSize.$2 * (i % 3),
        spot, pick2(p.spotOpacity)));
  }

  // Everyone along the water, leaping onto their toys during the burst.
  final n = guests.length, xs = <double>[], frames = <GuestFrame>[], splashes = <SplashFrame>[];
  for (var i = 0; i < n; i++) {
    final g = guests[i];
    final baseX = n == 1 ? (p.peopleFrom + p.peopleTo) / 2 : p.peopleFrom + (p.peopleTo - p.peopleFrom) * i / (n - 1);
    final drift = burst ? 0.0 : math.sin(e * g.speed + g.phase) * p.drift;
    final x = (baseX + drift).clamp(p.peopleMin, p.peopleMax).toDouble();
    xs.add(x);
    var lift = 0.0, tilt = 0.0, swimming = false;
    if (burst) {
      final t0 = p.stagger.$1 + (i % p.stagger.$3) * p.stagger.$2;
      const leap = .9;
      final u = (e - t0) / leap;
      if (u < 0) {
        swimming = g.wasSwimmer;
      } else if (u < 1) {
        lift = math.sin(u * math.pi) * p.jump;
        swimming = g.wasSwimmer && u < .55;
        tilt = math.sin(u * math.pi * 2) * 11;
      } else {
        lift = math.sin((e - t0) * 3.2) * 1.5;
      }
      final su = (e - (t0 + leap * .85)) / .65;
      if (su >= 0 && su <= 1) splashes.add(SplashFrame(x: x / 100 * w, surface: surface, progress: su, flip: i.isOdd));
    } else {
      lift = math.sin(e * 2.1 + g.phase) * 2.2;
      tilt = math.sin(e * 1.4 + g.phase) * 3;
    }
    frames.add(GuestFrame(
        guest: g, x: x / 100 * w, bottom: surface + p.sink - lift, tilt: tilt * math.pi / 180,
        facingRight: math.cos(e * g.speed + g.phase) >= 0, asSwimmer: swimming));
  }

  // The beach ball, hit from person to person.
  BallFrame? ball;
  var hitter = -1, dip = 0.0;
  final bt = e - 2.1;
  if (n > 0 && bt >= 0) {
    final h = rally.hopAt(bt, xs);
    final u = h.u;
    final x = (xs[h.from] + (xs[h.to] - xs[h.from]) * u) / 100 * w;
    final r = p.beachBall / 2;
    final room = math.max(0.0, surface - p.ballLift - p.beachBall);
    final rise = p.ballLift + math.min(h.arc, room) * 4 * u * (1 - u);
    final cy = (surface - rise - r).clamp(r, math.max(r, size.height - r)).toDouble();
    final cx = x.clamp(r, math.max(r, w - r)).toDouble();
    ball = BallFrame(
        rect: Rect.fromCircle(center: Offset(cx, cy), radius: r),
        squash: math.max(0.0, 1 - math.min(u, 1 - u) / .06),
        angle: x * 2.4 * math.pi / 180,
        opacity: ((e - 2.1) / .4).clamp(0.0, 1.0));
    hitter = h.from;
    final k = u / .16;
    if (k < 1) {
      dip = math.sin(k * math.pi);
      final f = frames[hitter];
      frames[hitter] = GuestFrame(
          guest: f.guest, x: f.x, bottom: f.bottom + dip * 3.6, tilt: f.tilt, facingRight: f.facingRight,
          asSwimmer: f.asSwimmer);
    }
  }

  return PartyFrame(
      phase: burst ? PartyPhase.burst : PartyPhase.party, disco: disco, beams: beams, spots: spots,
      guests: frames, splashes: splashes, ball: ball, hitter: hitter, dip: dip);
}

double _frac(double v) => v - v.floorToDouble();

double _smooth(double a, double b, double u) => a + (b - a) * cssEaseInOut(u);

/// The mockups' sipFacet: dark for most of the cycle, a flash at 84%.
double _glint(double u) {
  if (u < .72) return 0;
  if (u < .84) return _smooth(0, .95, (u - .72) / .12);
  if (u < .92) return _smooth(.95, .25, (u - .84) / .08);
  return _smooth(.25, 0, (u - .92) / .08);
}

/// The mockups' sipSparkle: (opacity, scale), dimming and shrinking halfway.
(double, double) _sparkle(double u) {
  final k = u < .5 ? cssEaseInOut(u * 2) : cssEaseInOut((1 - u) * 2);
  return (1 - .78 * k, 1 - .38 * k);
}

(Color, Color, Color) _rainbowBeam(double hue) => (
      HSLColor.fromAHSL(.9, hue, 1, .82).toColor(),
      HSLColor.fromAHSL(.42, hue, 1, .62).toColor(),
      HSLColor.fromAHSL(.92, hue, 1, .88).toColor(),
    );

/// One hit of the beach ball, from one person to another.
class BallHop {
  BallHop(this.from, this.to, this.start, this.end, this.arc);
  final int from, to;
  final double start, end, arc;
  double u = 0;
}

/// Who hits the beach ball to whom, worked out as the party goes on (the
/// mockups' `ballFrame`). Random but repeatable for a seed.
class BeachBallRally {
  BeachBallRally(int seed) : _seed0 = seed.abs() % 2147483646 + 1;
  final int _seed0;
  late int _seed = _seed0;
  final _hops = <BallHop>[];
  int _people = 0;

  double _rnd() {
    _seed = (_seed * 16807) % 2147483647;
    return _seed / 2147483647;
  }

  /// The hop in flight [bt] seconds after the ball came in, between people at
  /// [xs] (percentages of the width), with its progress set.
  BallHop hopAt(double bt, List<double> xs) {
    final n = xs.length;
    if (n != _people || _hops.isEmpty || bt < _hops.first.start) {
      _people = n;
      _seed = _seed0;
      _hops.clear();
    }
    while (_hops.isEmpty || _hops.last.end <= bt) {
      final prev = _hops.isEmpty ? null : _hops.last;
      final from = prev?.to ?? (_rnd() * n).floor().clamp(0, n - 1);
      var to = from;
      if (n > 1) {
        to = (_rnd() * (n - 1)).floor();
        if (to >= from) to++;
      }
      final dist = (xs[to] - xs[from]).abs(), start = prev?.end ?? 0.0;
      _hops.add(BallHop(from, to, start, start + .8 + dist * .011 + _rnd() * .2, 32 * (.8 + _rnd() * .4) + dist * .18));
      if (_hops.length > 24) _hops.removeAt(0);
    }
    final h = _hops.lastWhere((q) => bt >= q.start, orElse: () => _hops.first);
    h.u = ((bt - h.start) / (h.end - h.start)).clamp(0.0, 1.0);
    return h;
  }
}

// ---------------------------------------------------------------------------
// The disco ball's facets, on the mockups' 40 × 40 grid: a sphere of radius 15
// at (20, 21), cut into 9 bands of 14 facets.

const _bands = [6.0, 6.9, 9.51, 13.5, 18.4, 23.6, 28.5, 32.49, 35.1, 36.0];
const _columns = 14;

double _facetX(double y, int k) {
  final dy = y - 21, half = math.sqrt(math.max(0.0, 225 - dy * dy));
  return 20 - half * math.cos(k * math.pi / _columns);
}

/// Each facet's outline, band by band, left to right.
final List<Path> discoFacets = [
  for (var b = 0; b < _bands.length - 1; b++)
    for (var k = 0; k < _columns; k++)
      Path()
        ..moveTo(_facetX(_bands[b], k), _bands[b])
        ..lineTo(_facetX(_bands[b], k + 1), _bands[b])
        ..lineTo(_facetX(_bands[b + 1], k + 1), _bands[b + 1])
        ..lineTo(_facetX(_bands[b + 1], k), _bands[b + 1])
        ..close(),
];

/// The facets that flash white (the mockups' discoF1–F8), as (band, column).
const discoGlintFacets = [(6, 3), (5, 4), (5, 7), (4, 3), (4, 7), (3, 5), (3, 9), (2, 8)];

/// Mirror tiles that stay white whatever the hue.
const _white = {(1, 9), (2, 4), (3, 6), (4, 11), (6, 5), (7, 10), (0, 7)};

/// Each facet's colour before the hue shift: a rainbow round the ball, lit from the top left.
final List<HSLColor?> _baseFacets = [
  for (var b = 0; b < _bands.length - 1; b++)
    for (var k = 0; k < _columns; k++)
      if (_white.contains((b, k)))
        null
      else
        () {
          final cy = (_bands[b] + _bands[b + 1]) / 2;
          final cx = (_facetX(cy, k) + _facetX(cy, k + 1)) / 2;
          final nx = (cx - 20) / 15, ny = (cy - 21) / 15;
          final nz = math.sqrt(math.max(0.0, 1 - nx * nx - ny * ny));
          final shade = (-.5 * nx - .6 * ny + .62 * nz).clamp(0.0, 1.0);
          return HSLColor.fromAHSL(1, (k * 26 + b * 40) % 360.0, .92, .28 + .42 * shade);
        }(),
];

/// The facets' colours with the hue turned [hue] degrees; white tiles stay white.
List<Color> discoFacetColours(double hue) => [
      for (final c in _baseFacets)
        c == null ? const Color(0xFFFFFFFF) : c.withHue((c.hue + hue) % 360).toColor(),
    ];
