import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../theme/sip_theme.dart';
import 'effects.dart';
import 'party.dart';
import 'party_layer.dart';
import 'people.dart';
import 'scene_clock.dart';
import 'wave_pool.dart';

/// How a look draws its surface: how many crests fit across the width, the
/// heights of the paler back wave and the front wave, and whether the front
/// wave has a white crest line (Pool). [wavePoolAmp] is how tall the Wave pool's
/// swells are, in px: the biggest is 1.3 times it.
class WaveStyle {
  const WaveStyle({required this.perWidth, required this.backHeight, required this.frontHeight,
      required this.backOpacity, required this.wavePoolAmp, this.crest = false});
  final int perWidth;
  final double backHeight, frontHeight, backOpacity, wavePoolAmp;
  final bool crest;

  static const deep = WaveStyle(perWidth: 2, backHeight: 16, frontHeight: 14, backOpacity: .48, wavePoolAmp: 30);
  static const clear = WaveStyle(perWidth: 2, backHeight: 14, frontHeight: 12, backOpacity: .68, wavePoolAmp: 24);
  static const hill = WaveStyle(perWidth: 5, backHeight: 14, frontHeight: 12, backOpacity: .62, wavePoolAmp: 18);
  static const pool =
      WaveStyle(perWidth: 3, backHeight: 18, frontHeight: 15, backOpacity: .72, wavePoolAmp: 33, crest: true);

  /// The mockup's sea: 130 px crests on a 390 px screen, the back wave at .72, a white crest line.
  static const ocean =
      WaveStyle(perWidth: 3, backHeight: 18, frontHeight: 15, backOpacity: .72, wavePoolAmp: 33, crest: true);

  /// This look's wave pool across water [width] px wide, for drink number [burst].
  WavePool wavePool(double width, int burst) => WavePool(width: width, amp: wavePoolAmp, seed: burst);
}

/// The water body and its two wave layers. The surface sits [base] px above
/// the bottom when [level] is 0 and [headroom] px below the top when it is 1.
/// The front wave drifts left one width every 7 s, the back right every 11 s.
/// While a [wave] plays ([waveT] s in), the surface follows it instead: the
/// gentle waves fade away, foam caps the big swells and spray flies off the far wall.
class WavesPainter extends CustomPainter {
  WavesPainter({required this.level, required this.t, required this.style, required this.stops,
      required this.foam, this.base = 0, this.headroom = 0, this.still = false, this.wave, this.waveT});
  final double level, t, base, headroom;
  final WaveStyle style;
  final List<Color> stops;
  final Color foam;
  final bool still;
  final WavePool? wave;
  final double? waveT;

  /// How much of the gentle waves shows.
  double get ambientOpacity => wave?.ambientOpacity(waveT) ?? 1;

  bool get _live => wave?.playing(waveT) ?? false;

  static const _samples = 72;

  static double surfaceHeight(double height, double level, {double base = 0, double headroom = 0}) =>
      base + level.clamp(0.0, 1.0) * (height - base - headroom);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final waterTop = size.height - surfaceHeight(size.height, level, base: base, headroom: headroom);
    final body = Rect.fromLTRB(0, waterTop, w, size.height);
    Paint water(Rect r) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: stops,
        stops: stops.length == 3 ? const [0, .52, 1] : null,
      ).createShader(r);
    final live = _live;
    final heights = live ? [for (var i = 0; i <= _samples; i++) wave!.heightAt(i / _samples * w, waveT!)] : const <double>[];
    if (live) {
      // The body follows the moving surface; above the resting line it is the top colour.
      final surface = Path()..moveTo(0, size.height);
      for (var i = 0; i <= _samples; i++) {
        surface.lineTo(i / _samples * w, waterTop - heights[i]);
      }
      surface
        ..lineTo(w, size.height)
        ..close();
      canvas.drawPath(surface, water(body.height > 0 ? body : Rect.fromLTWH(0, waterTop - 1, w, 1)));
    } else if (body.height > 0) {
      canvas.drawRect(body, water(body));
    }
    final ambient = ambientOpacity;
    if (ambient > 0) {
      Color fade(Color c) => c.withValues(alpha: c.a * ambient);
      final period = w / style.perWidth;
      final frontShift = still ? 0.0 : -((t / 7) % 1) * w;
      final backShift = still ? -w : (-w + ((t / 11) % 1) * w);
      _wave(canvas, w, waterTop, style.backHeight, period, backShift, up: true,
          fill: fade(foam.withValues(alpha: foam.a * style.backOpacity)));
      _wave(canvas, w, waterTop, style.frontHeight, period, frontShift, up: false, fill: fade(stops.first),
          crest: style.crest ? fade(const Color.fromRGBO(255, 255, 255, .55)) : null);
    }
    if (live) _waveTop(canvas, w, waterTop, heights);
  }

  /// The wave pool's pale surface line, its foam caps and its spray.
  void _waveTop(Canvas canvas, double w, double waterTop, List<double> heights) {
    final pool = wave!;
    final line = Path(), caps = Path();
    var capping = false;
    for (var i = 0; i <= _samples; i++) {
      final x = i / _samples * w, y = waterTop - heights[i];
      i == 0 ? line.moveTo(x, y) : line.lineTo(x, y);
      if (heights[i] > pool.amp * .45) {
        capping ? caps.lineTo(x, y + 1.2) : caps.moveTo(x, y + 1.2);
        capping = true;
      } else {
        capping = false;
      }
    }
    canvas.drawPath(
        line,
        Paint()
          ..color = Color.lerp(stops.first, const Color(0xFFFFFFFF), .62)!.withValues(alpha: .75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round);
    canvas.drawPath(
        caps,
        Paint()
          ..color = const Color.fromRGBO(255, 255, 255, .95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    for (final d in pool.dropsAt(waveT!)) {
      canvas.drawCircle(d.centre.translate(0, waterTop), d.radius,
          Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: d.opacity));
    }
  }

  /// A strip two widths wide, bottom one pixel into the water, crests every [period].
  void _wave(Canvas c, double w, double waterTop, double h, double period, double shift,
      {required bool up, required Color fill, Color? crest}) {
    final top = waterTop + 1 - h, mid = top + h / 2, control = up ? top : top + h;
    final line = Path()..moveTo(shift, mid);
    for (var x = 0.0; x < 2 * w + 0.01; x += period) {
      final x0 = shift + x;
      // Each period is two quarter-curves: out to the control, then mirrored back.
      line
        ..quadraticBezierTo(x0 + period / 4, control, x0 + period / 2, mid)
        ..quadraticBezierTo(x0 + period * 3 / 4, 2 * mid - control, x0 + period, mid);
    }
    final shape = Path.from(line)
      ..lineTo(shift + 2 * w + period, top + h)
      ..lineTo(shift, top + h)
      ..close();
    c.drawPath(shape, Paint()..color = fill);
    if (crest != null) {
      c.drawPath(
          line,
          Paint()
            ..color = crest
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(WavesPainter old) =>
      old.level != level || old.t != t || old.still != still || old.stops != stops || old.foam != foam || old.style != style ||
      old.wave != wave || old.waveT != waveT;
}

/// Water, waves, swimmers and floaters, and the add-a-drink effect, filling
/// the space it is given. The level glides to a new value over 0.85 s.
/// The water level as it glides to [level] after a drink (instantly under
/// reduced motion). Anything riding the water uses this so it moves with it.
/// Under Wave pool ([effect]) the rise takes 0.4 s, so it is done before the swells come.
class GlidingLevel extends StatelessWidget {
  const GlidingLevel({super.key, required this.level, required this.builder, this.effect});
  final double level;
  final WaterEffect? effect;
  final Widget Function(BuildContext context, double shown) builder;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: level.clamp(0.0, 1.0)),
      duration: reduced
          ? Duration.zero
          : Duration(milliseconds: effect == WaterEffect.wavePool ? 400 : 850),
      curve: const Cubic(.2, .8, .2, 1),
      builder: (context, shown, _) => builder(context, shown),
    );
  }
}

class WaterLayers extends StatelessWidget {
  const WaterLayers({super.key, required this.level, required this.style, required this.people,
      required this.effect, required this.burstCount, this.base = 0, this.headroom = 0,
      this.laneStart = 0.08, this.laneEnd = 0.92, this.floor, this.party = Party.off, this.partyPlacement});
  final double level, base, headroom, laneStart, laneEnd;

  /// Drawn on the bottom of the water, under the fish and people, and cut off
  /// at the surface (Ocean's seabed). It fills the water's box: bottom to surface.
  final Widget? floor;
  final WaveStyle style;
  final People people;
  final WaterEffect effect;
  final int burstCount;

  /// While the [party] is on, everyone rides a toy where [partyPlacement] says.
  final Party party;
  final PartyPlacement? partyPlacement;

  @override
  Widget build(BuildContext context) {
    // Plays the wave pool here unless the scene already does (Pool's float rides it too).
    if (WavePoolPlayer.maybeOf(context) == null) {
      return WavePoolPlayer(burstCount: burstCount, effect: effect, child: Builder(builder: _layers));
    }
    return _layers(context);
  }

  Widget _layers(BuildContext context) {
    final theme = SipTheme.of(context);
    final still = effect == WaterEffect.still;
    return GlidingLevel(
      level: level,
      effect: effect,
      builder: (context, shown) => LayoutBuilder(builder: (context, box) {
        final h = box.maxHeight;
        final surface = WavesPainter.surfaceHeight(h, shown, base: base, headroom: headroom);
        final pool = style.wavePool(box.maxWidth, burstCount);
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: SceneTimeBuilder(
              builder: (context, t) => WaveTimeBuilder(
                builder: (context, wt) => CustomPaint(
                  painter: WavesPainter(
                      level: shown, t: t, style: style, stops: theme.waterStops, foam: theme.foam,
                      base: base, headroom: headroom, still: still, wave: pool, waveT: wt),
                ),
              ),
            ),
          ),
          if (floor != null)
            Positioned(left: 0, right: 0, bottom: 0, height: surface, child: ClipRect(child: floor)),
          if (people.fish.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: surface,
              child: SceneTimeBuilder(
                  builder: (context, t) => WaveTimeBuilder(
                      builder: (context, wt) => CustomPaint(painter: FishPainter(people.fish, t, wave: pool, waveT: wt)))),
            ),
          if (party.on && partyPlacement != null)
            Positioned.fill(
              child: PartyLayer(
                  party: party, placement: partyPlacement!, people: people, surface: h - surface, wave: pool),
            )
          else
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: h - surface,
              child: SceneTimeBuilder(
                builder: (context, t) => WaveTimeBuilder(
                  builder: (context, wt) => CustomPaint(
                    painter: PeoplePainter(people, t, theme.waterStops.first,
                        laneStart: laneStart, laneEnd: laneEnd, wave: pool, waveT: wt),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: EffectLayer(
                burstCount: burstCount, effect: effect, surface: surface, water: theme.waterStops.first, foam: theme.foam),
          ),
        ]);
      }),
    );
  }
}
