import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/party.dart';
import 'package:sippyphus/ui/scene/party_layer.dart';
import 'package:sippyphus/ui/scene/party_toys.dart';
import 'package:sippyphus/ui/scene/people.dart';
import 'package:sippyphus/ui/scene/wave_pool.dart';

import 'scenes_test.dart' show pumpScene, settings;
import 'wave_pool_scene_test.dart' show finish, paintersOf, wavesIn;
import 'wave_riders_test.dart' show TrackingCanvas;

/// [TrackingCanvas] that also keeps its place across saveLayer, which the party's glow uses.
/// and records where each path's top-left corner lands.
class _LayerTrackingCanvas extends TrackingCanvas {
  Matrix4 _now = Matrix4.identity();
  final _layers = <Matrix4>[];
  final corners = <Offset>[];

  @override
  void saveLayer(Rect? bounds, Paint paint) {
    save();
  }

  @override
  void save() {
    _layers.add(_now.clone());
    super.save();
  }

  @override
  void restore() {
    _now = _layers.removeLast();
    super.restore();
  }

  @override
  void translate(double dx, double dy) {
    _now.translateByDouble(dx, dy, 0, 1);
    super.translate(dx, dy);
  }

  @override
  void scale(double sx, [double? sy]) {
    _now.scaleByDouble(sx, sy ?? sx, 1, 1);
    super.scale(sx, sy);
  }

  @override
  void rotate(double radians) {
    _now.rotateZ(radians);
    super.rotate(radians);
  }

  @override
  void drawPath(Path path, Paint paint) {
    corners.add(MatrixUtils.transformPoint(_now, path.getBounds().topLeft));
    super.drawPath(path, paint);
  }
}

void main() {
  test('party riders ride the wave pool: lifted by its height where they are and tipped with its slope', () {
    const size = Size(390, 600), surface = 300.0;
    final guests = partyGuests(generatePeople(seed: 4, swimmers: 0, floaters: 1), seed: 4, kinds: [ToyKind.tube]);
    final frame = partyFrame(PartyPlacement.pool,
        size: size, surface: surface, guests: guests, elapsed: 10, rally: BeachBallRally(4));
    final g = frame.guests.single;
    final wave = WavePool(width: size.width, amp: 30);
    const wt = 3.0;
    expect(wave.heightAt(g.x, wt).abs(), greaterThan(1), reason: 'a moment when the water there is moving');

    List<Offset> corners({WavePool? wave, double? waveT}) {
      final c = _LayerTrackingCanvas();
      PartyPainter(const Party(on: true), frame, PartyPlacement.pool, const Color(0xFF000000), wave: wave, waveT: waveT)
          .paint(c, size);
      return c.corners;
    }

    // Find the tube's ring, the first path near the guest, and compare where it lands.
    final still = corners(), riding = corners(wave: wave, waveT: wt);
    expect(riding.length, still.length);
    final pivot = Offset(g.x, g.bottom), tilt = wave.tiltAt(g.x, wt), lift = wave.heightAt(g.x, wt);
    final i = still.indexWhere((p) => (p.dx - g.x).abs() < 30 && (p.dy - g.bottom).abs() < 20);
    expect(i, isNonNegative);
    final expected = MatrixUtils.transformPoint(
        Matrix4.identity()
          ..translateByDouble(pivot.dx, pivot.dy - lift, 0, 1)
          ..rotateZ(tilt)
          ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1),
        still[i]);
    expect(riding[i].dx, closeTo(expected.dx, .01));
    expect(riding[i].dy, closeTo(expected.dy, .01));
  });

  testWidgets('at the party, everyone on a toy rides the same wave as the water', (tester) async {
    final s = settings(people: 3, effect: WaterEffect.wavePool);
    await pumpScene(tester, look: Look.deep, fraction: 1.2, s: s, reduced: false);
    await pumpScene(tester, look: Look.deep, fraction: 1.3, s: s, burstCount: 1, reduced: false);
    await tester.pump(const Duration(milliseconds: 2400));
    final w = wavesIn(tester);
    final party = paintersOf<PartyPainter>(tester).single;
    expect(w.waveT, isNotNull);
    expect(party.wave, same(w.wave));
    expect(party.waveT, w.waveT);
    await finish(tester);
  });
}
