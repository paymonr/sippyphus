import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/effects.dart';
import 'package:sippyphus/ui/scene/wave_pool.dart';

const water = Color(0xFF29AEE0), foam = Color(0xFFA8EEF9);

List<Particle> make(WaterEffect e, {double depth = 200, int seed = 1}) =>
    burst(e, width: 360, depth: depth, scale: 1, seed: seed, water: water, foam: foam);

EffectPainter? painterIn(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(EffectLayer), matching: find.byType(CustomPaint)))
    .map((c) => c.painter)
    .whereType<EffectPainter>()
    .firstOrNull;

/// The effects drawn as particles; Wave pool moves the surface itself.
final particleEffects = WaterEffect.values.where((e) => e != WaterEffect.still && e != WaterEffect.wavePool);

Widget layer(int count, {bool reduced = false, WaterEffect effect = WaterEffect.splash}) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: SizedBox(
        width: 360,
        height: 300,
        child: EffectLayer(burstCount: count, effect: effect, surface: 150, water: water, foam: foam)));

void main() {
  test('still makes no particles', () {
    expect(make(WaterEffect.still), isEmpty);
  });

  test('wave pool makes no particles: it moves the surface itself', () {
    expect(make(WaterEffect.wavePool), isEmpty);
  });

  test('each effect runs for its own time: particles 2.2 s, the wave pool until the water is flat', () {
    for (final e in particleEffects) {
      expect(effectSeconds(e), 2.2, reason: '$e');
    }
    expect(effectSeconds(WaterEffect.wavePool), WavePool.totalSeconds);
    expect(WavePool.totalSeconds, greaterThan(5));
  });

  test('each particle effect makes particles that finish within 2.2 s', () {
    for (final e in particleEffects) {
      final ps = make(e);
      expect(ps, isNotEmpty, reason: '$e');
      for (final p in ps) {
        expect(p.delay + p.duration, lessThanOrEqualTo(2.2), reason: '$e ${p.shape}');
      }
    }
  });

  test('each effect uses its own shapes', () {
    Set<ParticleShape> shapes(WaterEffect e) => make(e).map((p) => p.shape).toSet();
    expect(shapes(WaterEffect.tide), {ParticleShape.swell, ParticleShape.sheen, ParticleShape.fizz});
    expect(shapes(WaterEffect.ripple), {ParticleShape.plink, ParticleShape.wavelet, ParticleShape.ring});
    expect(shapes(WaterEffect.bubbles), {ParticleShape.bubble});
    expect(shapes(WaterEffect.splash),
        {ParticleShape.drop, ParticleShape.crown, ParticleShape.drip, ParticleShape.jet, ParticleShape.jetDrop, ParticleShape.ring});
  });

  test('bubbles stay below the surface', () {
    for (final depth in [10.0, 40.0, 200.0]) {
      for (final p in make(WaterEffect.bubbles, depth: depth)) {
        for (var t = 0.0; t <= 2.2; t += 0.02) {
          final f = frameOf(p, t);
          // start.dy and the shift are measured from the surface; up is positive.
          final centre = p.start.dy - f.shift.dy + p.size.height / 2;
          expect(centre, lessThanOrEqualTo(0.001), reason: 'depth $depth t $t');
        }
      }
    }
  });

  test('splash drips start invisible', () {
    final drips = make(WaterEffect.splash).where((p) => p.shape == ParticleShape.drip);
    expect(drips.length, 10);
    for (final p in drips) {
      expect(frameOf(p, 0).opacity, 0);
    }
  });

  test('everything has faded out by the end', () {
    for (final e in WaterEffect.values) {
      for (final p in make(e)) {
        expect(frameOf(p, 2.2).opacity, lessThanOrEqualTo(0.001), reason: '$e ${p.shape}');
      }
    }
  });

  test('the ripple lands somewhere new on each burst', () {
    double x(int seed) => make(WaterEffect.ripple, seed: seed).first.start.dx;
    expect({for (var s = 0; s < 5; s++) x(s)}.length, 5);
  });

  testWidgets('EffectLayer plays when burstCount goes up and not on rebuild with the same count', (tester) async {
    await tester.pumpWidget(layer(0));
    expect(painterIn(tester), isNull);
    await tester.pumpWidget(layer(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painterIn(tester)!.particles, isNotEmpty);
    await tester.pump(const Duration(milliseconds: 2300));
    expect(painterIn(tester), isNull);
    await tester.pumpWidget(layer(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painterIn(tester), isNull);
  });

  testWidgets('EffectLayer leaves the wave pool to the water', (tester) async {
    await tester.pumpWidget(layer(0, effect: WaterEffect.wavePool));
    await tester.pumpWidget(layer(1, effect: WaterEffect.wavePool));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painterIn(tester), isNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('EffectLayer stays still with reduced motion', (tester) async {
    await tester.pumpWidget(layer(0, reduced: true));
    await tester.pumpWidget(layer(1, reduced: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painterIn(tester), isNull);
  });

  testWidgets('every effect paints through its whole burst', (tester) async {
    for (final e in WaterEffect.values) {
      for (final t in [0.0, 0.3, 0.6, 1.0, 1.5, 2.0]) {
        await tester.pumpWidget(SizedBox(
            width: 360, height: 300, child: CustomPaint(painter: EffectPainter(make(e, depth: 150), t, surface: 150))));
        expect(tester.takeException(), isNull, reason: '$e at $t');
      }
    }
  });
}
