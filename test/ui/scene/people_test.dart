import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/ui/scene/people.dart';

const skin = [0xFFF6D7B8, 0xFFE9B98F, 0xFFD49A6A, 0xFFA86B45, 0xFF7A4A2A, 0xFF5A3520];
const bright = [0xFFE5484D, 0xFFFFD23F, 0xFFFFFFFF, 0xFF2F6BFF, 0xFF14B8A6, 0xFFFF7AB6, 0xFFFF8A00, 0xFF7C3AED, 0xFF22C55E, 0xFF111827];
const ring = [0xFFFF5A5F, 0xFFFFD23F, 0xFF2F6BFF, 0xFF14B8A6, 0xFFFF7AB6, 0xFFFF8A00, 0xFF7C3AED, 0xFFFFFFFF, 0xFF22C55E];
const mat = [0xFFFF7AB6, 0xFF14B8A6, 0xFFFFD23F, 0xFF60A5FA, 0xFFA78BFA, 0xFFFB923C, 0xFFF87171];
const arm = [0xFFFF8A00, 0xFFFF5A5F, 0xFFFFD23F, 0xFF22C55E, 0xFF3B82F6, 0xFFEC4899];
const hair = [0xFF2B1B10, 0xFF7A4A1E, 0xFFC9A227, 0xFF1A1A1A, 0xFFB5532A, 0xFFE8D8B0];

int argb(Color c) => c.toARGB32();

void main() {
  test('generatePeople makes the asked counts and clamps to 0..8', () {
    final p = generatePeople(seed: 1, swimmers: 2, floaters: 5);
    expect(p.swimmers.length, 2);
    expect(p.floaters.length, 5);
    final big = generatePeople(seed: 1, swimmers: 20, floaters: -3);
    expect(big.swimmers.length, 8);
    expect(big.floaters, isEmpty);
  });

  test('same seed gives the same people', () {
    final a = generatePeople(seed: 42, swimmers: 3, floaters: 3);
    final b = generatePeople(seed: 42, swimmers: 3, floaters: 3);
    expect([for (final s in a.swimmers) argb(s.cap)], [for (final s in b.swimmers) argb(s.cap)]);
    expect([for (final f in a.floaters) f.waypoints], [for (final f in b.floaters) f.waypoints]);
  });

  test('different seeds give different colours', () {
    String colours(int seed) {
      final p = generatePeople(seed: seed, swimmers: 3, floaters: 3);
      return [...p.swimmers.map((s) => argb(s.cap)), ...p.floaters.map((f) => argb(f.suit))].join(',');
    }
    expect({for (var s = 0; s < 10; s++) colours(s)}.length, greaterThan(5));
  });

  test('fastest floater is slower than the slowest swimmer across 300 seeds', () {
    var maxFloat = 0.0, minSwim = double.infinity;
    for (var seed = 0; seed < 300; seed++) {
      final p = generatePeople(seed: seed, swimmers: 3, floaters: 3);
      for (final s in p.swimmers) {
        minSwim = minSwim < 2 / s.lapSeconds ? minSwim : 2 / s.lapSeconds;
        expect(swimmerAt(s, 0).x, inInclusiveRange(0, 1));
      }
      for (final f in p.floaters) {
        var prev = floaterAt(f, 0).x;
        for (var t = 0.05; t < f.seconds; t += 0.05) {
          final x = floaterAt(f, t).x;
          final speed = (x - prev).abs() / 0.05;
          if (speed > maxFloat) maxFloat = speed;
          prev = x;
        }
      }
    }
    expect(maxFloat, lessThan(minSwim));
  });

  test('floaters face the way they move', () {
    for (var seed = 0; seed < 20; seed++) {
      for (final f in generatePeople(seed: seed, swimmers: 0, floaters: 4).floaters) {
        for (var t = 0.5; t < f.seconds; t += 0.5) {
          final a = floaterAt(f, t - 0.05), b = floaterAt(f, t);
          // Within one leg (no turn between the samples) the figure faces the way it moves.
          if (a.facingRight == b.facingRight && (b.x - a.x).abs() > 1e-4) {
            expect(b.facingRight, b.x > a.x, reason: 'seed $seed t $t');
          }
        }
      }
    }
  });

  test('swimmers go there and back, facing the way they swim', () {
    final s = generatePeople(seed: 3, swimmers: 1, floaters: 0).swimmers.single;
    final a = swimmerAt(s, 1), b = swimmerAt(s, 1.1);
    expect(b.facingRight, b.x > a.x);
  });

  test('colours come from the mockup palettes', () {
    for (var seed = 0; seed < 50; seed++) {
      final p = generatePeople(seed: seed, swimmers: 4, floaters: 4);
      for (final s in p.swimmers) {
        expect(bright, contains(argb(s.cap)));
        expect(skin, contains(argb(s.skin)));
      }
      for (final f in p.floaters) {
        expect(skin, contains(argb(f.skin)));
        expect(bright, contains(argb(f.suit)));
        expect(ring, contains(argb(f.ring)));
        expect(mat, contains(argb(f.mat)));
        expect(arm, contains(argb(f.arm)));
        expect(hair, contains(argb(f.hair)));
        expect(f.waypoints.length, 5);
        expect(f.waypoints.every((w) => w >= 0 && w <= 1), isTrue);
      }
    }
  });

  test('kinds follow the 45/27/28 weights', () {
    final counts = {for (final k in FloaterKind.values) k: 0};
    for (var seed = 0; seed < 400; seed++) {
      for (final f in generatePeople(seed: seed, swimmers: 0, floaters: 5).floaters) {
        counts[f.kind] = counts[f.kind]! + 1;
      }
    }
    expect(counts[FloaterKind.ring]! / 2000, closeTo(0.45, 0.05));
    expect(counts[FloaterKind.lounger]! / 2000, closeTo(0.27, 0.05));
    expect(counts[FloaterKind.kid]! / 2000, closeTo(0.28, 0.05));
  });

  testWidgets('PeoplePainter paints without error', (tester) async {
    final p = generatePeople(seed: 7, swimmers: 3, floaters: 3);
    await tester.pumpWidget(Center(
        child: SizedBox(
            width: 360,
            height: 60,
            child: CustomPaint(painter: PeoplePainter(p, 12.3, const Color(0xFF29AEE0))))));
    expect(tester.takeException(), isNull);
  });
}
