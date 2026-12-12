import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../theme/sip_theme.dart';
import 'effects.dart';
import 'people.dart';
import 'scene_clock.dart';

/// How a look draws its surface: how many crests fit across the width, the
/// heights of the paler back wave and the front wave, and whether the front
/// wave has a white crest line (Pool).
class WaveStyle {
  const WaveStyle({required this.perWidth, required this.backHeight, required this.frontHeight,
      required this.backOpacity, this.crest = false});
  final int perWidth;
  final double backHeight, frontHeight, backOpacity;
  final bool crest;

  static const deep = WaveStyle(perWidth: 2, backHeight: 16, frontHeight: 14, backOpacity: .48);
  static const clear = WaveStyle(perWidth: 2, backHeight: 14, frontHeight: 12, backOpacity: .68);
  static const hill = WaveStyle(perWidth: 5, backHeight: 14, frontHeight: 12, backOpacity: .62);
  static const pool = WaveStyle(perWidth: 3, backHeight: 18, frontHeight: 15, backOpacity: .72, crest: true);

  /// The mockup's sea: 130 px crests on a 390 px screen, the back wave at .72, a white crest line.
  static const ocean = WaveStyle(perWidth: 3, backHeight: 18, frontHeight: 15, backOpacity: .72, crest: true);
}

/// The water body and its two wave layers. The surface sits [base] px above
/// the bottom when [level] is 0 and [headroom] px below the top when it is 1.
/// The front wave drifts left one width every 7 s, the back right every 11 s.
class WavesPainter extends CustomPainter {
  WavesPainter({required this.level, required this.t, required this.style, required this.stops,
      required this.foam, this.base = 0, this.headroom = 0, this.still = false});
  final double level, t, base, headroom;
  final WaveStyle style;
  final List<Color> stops;
  final Color foam;
  final bool still;

  static double surfaceHeight(double height, double level, {double base = 0, double headroom = 0}) =>
      base + level.clamp(0.0, 1.0) * (height - base - headroom);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final waterTop = size.height - surfaceHeight(size.height, level, base: base, headroom: headroom);
    final body = Rect.fromLTRB(0, waterTop, w, size.height);
    if (body.height > 0) {
      canvas.drawRect(
          body,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: stops,
              stops: stops.length == 3 ? const [0, .52, 1] : null,
            ).createShader(body));
    }
    final period = w / style.perWidth;
    final frontShift = still ? 0.0 : -((t / 7) % 1) * w;
    final backShift = still ? -w : (-w + ((t / 11) % 1) * w);
    _wave(canvas, w, waterTop, style.backHeight, period, backShift, up: true,
        fill: foam.withValues(alpha: foam.a * style.backOpacity));
    _wave(canvas, w, waterTop, style.frontHeight, period, frontShift, up: false, fill: stops.first,
        crest: style.crest ? const Color.fromRGBO(255, 255, 255, .55) : null);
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
      old.level != level || old.t != t || old.still != still || old.stops != stops || old.foam != foam || old.style != style;
}

/// Water, waves, swimmers and floaters, and the add-a-drink effect, filling
/// the space it is given. The level glides to a new value over 0.85 s.
/// The water level as it glides to [level] after a drink (instantly under
/// reduced motion). Anything riding the water uses this so it moves with it.
class GlidingLevel extends StatelessWidget {
  const GlidingLevel({super.key, required this.level, required this.builder});
  final double level;
  final Widget Function(BuildContext context, double shown) builder;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: level.clamp(0.0, 1.0)),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 850),
      curve: const Cubic(.2, .8, .2, 1),
      builder: (context, shown, _) => builder(context, shown),
    );
  }
}

class WaterLayers extends StatelessWidget {
  const WaterLayers({super.key, required this.level, required this.style, required this.people,
      required this.effect, required this.burstCount, this.base = 0, this.headroom = 0,
      this.laneStart = 0.08, this.laneEnd = 0.92, this.floor});
  final double level, base, headroom, laneStart, laneEnd;

  /// Drawn on the bottom of the water, under the fish and people, and cut off
  /// at the surface (Ocean's seabed). It fills the water's box: bottom to surface.
  final Widget? floor;
  final WaveStyle style;
  final People people;
  final WaterEffect effect;
  final int burstCount;

  @override
  Widget build(BuildContext context) {
    final theme = SipTheme.of(context);
    final still = effect == WaterEffect.still;
    return GlidingLevel(
      level: level,
      builder: (context, shown) => LayoutBuilder(builder: (context, box) {
        final h = box.maxHeight;
        final surface = WavesPainter.surfaceHeight(h, shown, base: base, headroom: headroom);
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: SceneTimeBuilder(
              builder: (context, t) => CustomPaint(
                painter: WavesPainter(
                    level: shown, t: t, style: style, stops: theme.waterStops, foam: theme.foam,
                    base: base, headroom: headroom, still: still),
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
              child: SceneTimeBuilder(builder: (context, t) => CustomPaint(painter: FishPainter(people.fish, t))),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: h - surface,
            child: SceneTimeBuilder(
              builder: (context, t) => CustomPaint(
                painter: PeoplePainter(people, t, theme.waterStops.first, laneStart: laneStart, laneEnd: laneEnd),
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
