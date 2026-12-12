import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';

/// Wave pool: a set of swells rolls in from the left, each bigger than the
/// last, hits the far wall throwing spray, and the water sloshes and settles.
/// Ported from the mockups' `wpStart` and `wpH`. Heights are px above the
/// resting surface (up is positive); [t] is seconds since the wave started.
class WavePool {
  WavePool({required this.width, required this.amp, int seed = 0})
      : sigma = width * .15,
        speed = width / 1.5 {
    sigmas = [for (final z in sizes) sigma * (.6 + .4 * z)];
    hit = (width + 2.6 * sigma) / speed;
    hitBig = hit + starts.last;
    seconds = math.max((width + 7 * sigma) / speed + starts.last, hitBig + 3.4);
    spray = _spray(seed);
  }

  /// How long after the drink the wave starts.
  static const delay = 0.4;

  /// The swells' sizes and start times: small first, building.
  static const sizes = [0.25, 0.45, 0.7, 0.98, 1.3];
  static const starts = [0.0, 0.6, 1.25, 1.95, 2.75];

  /// How long the gentle waves take to fade out as it starts and back in after.
  static const fade = .35;

  /// Drink to gentle waves again. The swells cross in 1.5 s at any width, so this is the same at every width.
  static final double totalSeconds = delay + WavePool(width: 100, amp: 1).seconds + fade;

  final double width, amp, sigma, speed;
  late final List<double> sigmas;

  /// When the first swell hits the far wall, and when the biggest does.
  late final double hit, hitBig;

  /// How long the wave lasts; the water is flat again at the end.
  late final double seconds;
  late final List<SprayDrop> spray;

  List<SprayDrop> _spray(int burst) {
    var seed = 7 + burst * 13;
    double rnd() {
      seed = (seed * 16807) % 2147483647;
      return seed / 2147483647;
    }

    final out = <SprayDrop>[];
    for (var k = 0; k < sizes.length; k++) {
      final z = .55 + .45 * sizes[k];
      for (var j = 0, n = (2 + 4 * sizes[k]).round(); j < n; j++) {
        out.add(SprayDrop(
          t0: hit + starts[k] + j * .025,
          x0: width - 4 - rnd() * 8,
          y0: -amp * sizes[k] * (.55 + rnd() * .3),
          vx: -(30 + rnd() * 80) * z,
          vy: -(110 + rnd() * 90) * z,
          radius: (1.3 + rnd() * 1.9) * (.7 + .3 * sizes[k]),
          life: .45 + rnd() * .2,
        ));
      }
    }
    return out;
  }

  static double _smooth(double a, double b, double z) {
    final u = ((z - a) / (b - a)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  /// The water's height at [x] px from the left, [t] s in.
  double heightAt(double x, double t) {
    var h = 0.0;
    for (var k = 0; k < sizes.length; k++) {
      final sg = sigmas[k], c = -2.6 * sg + speed * (t - starts[k]);
      var u = (x - c) / sg;
      u = u > 0 ? u / .8 : u / 1.2; // steep face in front, long back behind
      h += amp * sizes[k] * (1 - u * u) * math.exp(-u * u / 2);
    }
    final ts = t - hitBig; // after the biggest swell hits, the water sloshes, then settles
    if (ts > 0) {
      h -= amp * .24 * math.cos(math.pi * x / width) * math.sin(ts * 4.6) * math.exp(-ts / .95) * _smooth(0, .3, ts);
    }
    h += 2.2 * math.sin(x / 9 - t * 6.5) * _smooth(0, .5, t);
    return h * (1 - _smooth(seconds - .7, seconds, t));
  }

  /// Whether the water is moving at [t] (null when nothing is playing).
  bool playing(double? t) => t != null && t >= 0 && t < seconds;

  /// How much of the gentle waves shows at [t] (null when nothing is playing):
  /// they fade out as the swells start and back in once the water is flat.
  double ambientOpacity(double? t) {
    if (t == null || t <= 0) return 1;
    if (t < seconds) return 1 - (t / fade).clamp(0.0, 1.0);
    return ((t - seconds) / fade).clamp(0.0, 1.0);
  }

  /// The surface's slope at [x], over 12 px.
  double slopeAt(double x, double t) => (heightAt(x + 6, t) - heightAt(x - 6, t)) / 12;

  /// How far someone riding at [x] tips, in radians (clockwise positive).
  double tiltAt(double x, double t) => -math.atan(slopeAt(x, t)) * 26 * math.pi / 180;

  /// The spray in the air at [t]: centres relative to the resting surface at
  /// the left edge (y down), as the canvas draws them.
  Iterable<({Offset centre, double radius, double opacity})> dropsAt(double t) sync* {
    for (final p in spray) {
      final a = t - p.t0;
      if (a < 0 || a > p.life) continue;
      yield (
        centre: Offset(p.x0 + p.vx * a, p.y0 + p.vy * a + 620 * a * a),
        radius: p.radius,
        opacity: 1 - a / p.life,
      );
    }
  }
}

/// One drop of spray thrown back off the far wall.
class SprayDrop {
  const SprayDrop({required this.t0, required this.x0, required this.y0, required this.vx, required this.vy,
      required this.radius, required this.life});
  final double t0, x0, y0, vx, vy, radius, life;
}

/// Plays the wave pool once each time [burstCount] goes up while [effect] is
/// Wave pool, unless the phone asks for less motion. Everything under it that
/// rides the water reads the same clock with [WavePoolPlayer.of].
class WavePoolPlayer extends StatefulWidget {
  const WavePoolPlayer({super.key, required this.burstCount, required this.effect, required this.child});
  final int burstCount;
  final WaterEffect effect;
  final Widget child;

  static final ValueListenable<double?> _resting = ValueNotifier(null);

  /// Seconds into the wave playing here (negative while it waits to start),
  /// or null when the water is resting.
  static ValueListenable<double?> of(BuildContext context) => maybeOf(context) ?? _resting;

  /// The nearest player's clock, or null if there is no player above.
  static ValueListenable<double?>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WaveTime>()?.time;

  @override
  State<WavePoolPlayer> createState() => _WavePoolPlayerState();
}

class _WavePoolPlayerState extends State<WavePoolPlayer> with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<double?>(null);
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(microseconds: (WavePool.totalSeconds * 1e6).round()))
    ..addListener(() => _time.value = _c.isCompleted ? null : _c.value * WavePool.totalSeconds - WavePool.delay);

  @override
  void didUpdateWidget(WavePoolPlayer old) {
    super.didUpdateWidget(old);
    if (widget.burstCount > old.burstCount &&
        widget.effect == WaterEffect.wavePool &&
        !MediaQuery.disableAnimationsOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _WaveTime(time: _time, child: widget.child);
}

class _WaveTime extends InheritedWidget {
  const _WaveTime({required this.time, required super.child});
  final ValueListenable<double?> time;

  @override
  bool updateShouldNotify(_WaveTime old) => old.time != time;
}

/// Rebuilds [builder] on every frame of the wave above, with its time (null when resting).
class WaveTimeBuilder extends StatelessWidget {
  const WaveTimeBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, double? t) builder;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<double?>(valueListenable: WavePoolPlayer.of(context), builder: (c, t, _) => builder(c, t));
}
