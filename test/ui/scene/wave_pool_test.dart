import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/ui/scene/wave_pool.dart';

/// Beaker's water is 242 px wide and its swells are 30 px.
WavePool beaker({int seed = 1}) => WavePool(width: 242, amp: 30, seed: seed);

/// The highest the water gets at [x] while swell [k] passes.
double peakOf(WavePool wp, int k, double x) {
  final passes = WavePool.starts[k] + (x + 2.6 * wp.sigmas[k]) / wp.speed;
  var best = double.negativeInfinity;
  for (var d = -0.25; d <= 0.25; d += 0.01) {
    best = math.max(best, wp.heightAt(x, passes + d));
  }
  return best;
}

void main() {
  test('five swells, each bigger than the last: Beaker\'s peak mid-pool at about 6, 15, 22, 27 and 36 px', () {
    final wp = beaker();
    final peaks = [for (var k = 0; k < 5; k++) peakOf(wp, k, 121)];
    for (var k = 1; k < 5; k++) {
      expect(peaks[k], greaterThan(peaks[k - 1]), reason: 'swell ${k + 1}');
    }
    for (final (k, want) in [6.0, 15.0, 22.0, 27.0, 36.0].indexed) {
      expect(peaks[k], closeTo(want, 3), reason: 'swell ${k + 1}');
    }
  });

  test('the water is flat at the start and at the end', () {
    final wp = beaker();
    for (var x = 0.0; x <= 242; x += 11) {
      expect(wp.heightAt(x, 0).abs(), lessThan(0.5), reason: 'x $x at 0');
      expect(wp.heightAt(x, wp.seconds).abs(), lessThan(1e-9), reason: 'x $x at the end');
    }
  });

  test('it lasts until the slosh after the biggest swell has settled', () {
    final wp = beaker();
    expect(wp.seconds, closeTo(math.max((242 + 7 * 242 * .15) / (242 / 1.5) + 2.75, wp.hitBig + 3.4), 1e-9));
    expect(wp.hitBig, closeTo((242 + 2.6 * 242 * .15) / (242 / 1.5) + 2.75, 1e-9));
    // The same at every width: the swells cross in 1.5 s whatever the size.
    expect(WavePool(width: 56, amp: 9).seconds, closeTo(wp.seconds, 1e-9));
    // Then the gentle waves take .35 s to come back.
    expect(WavePool.totalSeconds, closeTo(WavePool.delay + wp.seconds + .35, 1e-9));
  });

  test('the gentle waves fade out as the wave pool starts and back in after it', () {
    final wp = beaker();
    expect(wp.ambientOpacity(null), 1);
    expect(wp.ambientOpacity(-.2), 1);
    expect(wp.ambientOpacity(0), 1);
    expect(wp.ambientOpacity(.35), 0);
    expect(wp.ambientOpacity(4), 0);
    expect(wp.ambientOpacity(wp.seconds + .175), closeTo(.5, 1e-9));
    expect(wp.ambientOpacity(wp.seconds + .35), closeTo(1, 1e-9));
  });

  test('the amplitude scales the swells', () {
    final small = WavePool(width: 242, amp: 15), big = beaker();
    expect(big.heightAt(121, 4.1) - 2.2 * math.sin(121 / 9 - 4.1 * 6.5),
        closeTo(2 * (small.heightAt(121, 4.1) - 2.2 * math.sin(121 / 9 - 4.1 * 6.5)), 1e-9));
  });

  test('riders tip against the slope, 26 degrees per radian', () {
    final wp = beaker();
    for (final (x, t) in [(60.0, 2.0), (121.0, 3.3), (200.0, 4.0)]) {
      final slope = (wp.heightAt(x + 6, t) - wp.heightAt(x - 6, t)) / 12;
      expect(wp.slopeAt(x, t), closeTo(slope, 1e-12));
      expect(wp.tiltAt(x, t), closeTo(-math.atan(slope) * 26 * math.pi / 180, 1e-12));
    }
  });

  test('spray comes off the far wall as each swell hits, more for bigger swells', () {
    final wp = beaker();
    expect(wp.spray.length, [0.25, 0.45, 0.7, 0.98, 1.3].fold<int>(0, (n, z) => n + (2 + 4 * z).round()));
    expect(wp.spray.first.t0, closeTo(wp.hit, 1e-9));
    expect(wp.spray.last.t0, greaterThan(wp.hitBig));
    expect(wp.dropsAt(wp.hit - 0.01), isEmpty);
    expect(wp.dropsAt(wp.hit + 0.05), isNotEmpty);
    expect(wp.dropsAt(wp.seconds), isEmpty);
  });

  test('spray stays inside the water\'s width and falls under gravity', () {
    for (final seed in [0, 1, 7, 42]) {
      final wp = WavePool(width: 242, amp: 30, seed: seed);
      for (var t = 0.0; t <= wp.seconds; t += 0.01) {
        for (final d in wp.dropsAt(t)) {
          expect(d.centre.dx - d.radius, greaterThanOrEqualTo(0), reason: 'seed $seed t $t');
          expect(d.centre.dx + d.radius, lessThanOrEqualTo(242), reason: 'seed $seed t $t');
          expect(d.opacity, inInclusiveRange(0, 1));
          // Never more than a swell and its throw above the resting surface.
          expect(d.centre.dy, greaterThan(-30 * 1.3 - 60));
        }
      }
    }
  });

  test('each burst throws its own spray', () {
    expect(beaker(seed: 1).spray.first.x0, isNot(beaker(seed: 2).spray.first.x0));
    expect(beaker(seed: 3).spray.first.x0, beaker(seed: 3).spray.first.x0);
  });
}
