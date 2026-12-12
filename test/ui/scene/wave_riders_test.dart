import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/people.dart';
import 'package:sippyphus/ui/scene/wave_pool.dart';
import 'package:sippyphus/ui/scene/waves.dart';
import 'package:sippyphus/ui/theme/palettes.dart';

/// Records where circles and ovals land on screen, following translate, scale and rotate.
class TrackingCanvas extends TestRecordingCanvas {
  final _stack = <Matrix4>[Matrix4.identity()];
  final circles = <Offset>[];
  final ovals = <Rect>[];

  Matrix4 get _m => _stack.last;
  Offset _map(Offset p) {
    return MatrixUtils.transformPoint(_m, p);
  }

  @override
  void save() {
    _stack.add(_m.clone());
    super.save();
  }

  @override
  void restore() {
    _stack.removeLast();
    super.restore();
  }

  @override
  void translate(double dx, double dy) {
    _m.translateByDouble(dx, dy, 0, 1);
    super.translate(dx, dy);
  }

  @override
  void scale(double sx, [double? sy]) {
    _m.scaleByDouble(sx, sy ?? sx, 1, 1);
    super.scale(sx, sy);
  }

  @override
  void rotate(double radians) {
    _m.rotateZ(radians);
    super.rotate(radians);
  }

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    circles.add(_map(c));
    super.drawCircle(c, radius, paint);
  }

  @override
  void drawOval(Rect rect, Paint paint) {
    ovals.add(Rect.fromPoints(_map(rect.topLeft), _map(rect.bottomRight)));
    super.drawOval(rect, paint);
  }
}

const swimmer = Swimmer(
    skin: Color(0xFFF6D7B8), cap: Color(0xFFE5484D), lapSeconds: 20, phase: .1, strokeSeconds: 1.2,
    strokePhase: 0, bobSeconds: 1.2);

/// Where the swimmer's head is drawn at [t], riding [wave] at [waveT] if given.
Offset headAt(double t, {WavePool? wave, double? waveT}) {
  final c = TrackingCanvas();
  PeoplePainter(const People(swimmers: [swimmer], floaters: []), t, const Color(0xFF29AEE0), wave: wave, waveT: waveT)
      .paint(c, const Size(242, 100));
  return c.circles.last; // the head is drawn last
}

void main() {
  test('a swimmer rides the wave: lifted by its height where they are and tipped with its slope', () {
    final wp = WavePool(width: 242, amp: 30);
    const t = 3.0;
    for (final waveT in [2.0, 3.3, 4.1, 5.5]) {
      final rest = headAt(t);
      final riding = headAt(t, wave: wp, waveT: waveT);
      // The swimmer's box is 20 × 12 with its bottom on the surface; the head is right of centre facing right.
      final p = swimmerAt(swimmer, t);
      expect(p.facingRight, isTrue);
      final left = 242 * .08 + p.x * (242 * .84 - 20);
      final pivot = Offset(left + 10, rest.dy - 7.6 + 12);
      final h = wp.heightAt(pivot.dx, waveT), tilt = wp.tiltAt(pivot.dx, waveT);
      final d = rest - pivot;
      final want = pivot +
          Offset(d.dx * math.cos(tilt) - d.dy * math.sin(tilt), d.dx * math.sin(tilt) + d.dy * math.cos(tilt)) +
          Offset(0, -h);
      expect(riding.dx, closeTo(want.dx, .01), reason: 'x at $waveT');
      expect(riding.dy, closeTo(want.dy, .01), reason: 'y at $waveT');
      expect(h.abs(), greaterThan(.5), reason: 'the wave is moving at $waveT');
    }
  });

  test('nobody moves before the wave starts or after it ends', () {
    final wp = WavePool(width: 242, amp: 30);
    expect(headAt(1, wave: wp, waveT: -.2), headAt(1));
    expect(headAt(1, wave: wp, waveT: wp.seconds + .1), headAt(1));
    expect(headAt(1, wave: wp), headAt(1));
  });

  test('fish stay under the moving surface', () {
    const fish = Fish(
        tail: Color(0xFFF4C96B), body: Color(0xFFF6D587), depth: 0, seconds: 20, phase: .5, facingRight: true,
        scale: 1, wiggleSeconds: 1.2, opacity: .9);
    final wp = WavePool(width: 242, amp: 30);
    var pushed = false;
    for (var waveT = 0.0; waveT < wp.seconds; waveT += .05) {
      final c = TrackingCanvas();
      FishPainter(const [fish], 0, wave: wp, waveT: waveT).paint(c, const Size(242, 120));
      final body = c.ovals.single;
      final surface = -wp.heightAt(fishAt(fish, 0, width: 242) + Fish.width / 2, waveT);
      expect(body.top, greaterThan(surface), reason: 'at $waveT');
      if (surface > 0) pushed = true;
    }
    expect(pushed, isTrue, reason: 'a trough passed over the fish');
  });

  test('the water draws the moving surface, foam on the big swells and spray off the far wall', () {
    final wp = WavePool(width: 242, amp: 30);
    final beaker = palette(Look.deep, Brightness.dark);
    WavesPainter painter(double? waveT) => WavesPainter(
        level: .5, t: 1, style: WaveStyle.deep, stops: beaker.waterStops, foam: beaker.foam,
        wave: wp, waveT: waveT);
    // At the biggest swell's hit the far wall throws spray.
    final c = TrackingCanvas();
    painter(wp.hitBig + .1).paint(c, const Size(242, 256));
    expect(c.circles, isNotEmpty);
    for (final d in c.circles) {
      expect(d.dx, inInclusiveRange(0, 242));
    }
    expect(painter(4).ambientOpacity, 0);
    expect(painter(null).ambientOpacity, 1);
  });
}
