import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sippyphus/ui/scene/ocean_scene.dart';
import 'package:sippyphus/ui/scene/waves.dart';

import 'scenes_test.dart' show pumpScene, settings, wavesIn;

/// The mark's label text and the little tick beside it.
Text mark(WidgetTester tester, String label) => tester.widget<Text>(find.text(label));

Positioned positionedAround(WidgetTester tester, Finder f) =>
    tester.widget<Positioned>(find.ancestor(of: f, matching: find.byType(Positioned)).first);

void main() {
  const h = 760.0;

  testWidgets('the sea fills from 72 px up at nothing to 80 px from the top at high tide', (tester) async {
    await pumpScene(tester, look: Look.ocean, fraction: 0);
    final w = wavesIn(tester);
    expect(w.base, OceanScene.base);
    expect(w.headroom, OceanScene.headroom);
    expect(OceanScene.base, 72);
    expect(OceanScene.headroom, 80);
    await pumpScene(tester, look: Look.ocean, fraction: .999);
    expect(wavesIn(tester).level, .999);
    // Over the goal the pool party is on and the sea settles to make room for it.
    await pumpScene(tester, look: Look.ocean, fraction: 1.4);
    expect(wavesIn(tester).level, lessThan(1.0));
  });

  testWidgets('the sea has a pale back wave and a front wave with a white crest', (tester) async {
    await pumpScene(tester, look: Look.ocean);
    final style = wavesIn(tester).style;
    expect(style, WaveStyle.ocean);
    expect(style.crest, isTrue);
    expect(style.backOpacity, .72);
    expect(wavesIn(tester).stops, const [Color(0xFF0E8A9A), Color(0xFF095D7A), Color(0xFF062D4F)]);
    expect(wavesIn(tester).foam, const Color(0xFF5FC9D1));
  });

  testWidgets('depth marks stand at the right edge, pale under the water and dark above it', (tester) async {
    await pumpScene(tester, look: Look.ocean, fraction: .5);
    for (final label in ['0.5L', '1.0L']) {
      expect(mark(tester, label).style!.color, OceanScene.markUnder, reason: label);
      expect(mark(tester, label).style!.shadows, isNotEmpty, reason: label);
    }
    for (final label in ['1.5L', '2.0L']) {
      expect(mark(tester, label).style!.color, OceanScene.markAbove, reason: label);
    }
    expect(OceanScene.markUnder, const Color(0xFFD8F1F2));
    expect(OceanScene.markAbove, const Color(0xFF244F5E));
    final p = positionedAround(tester, find.text('1.0L'));
    expect(p.right, 14);
    expect(p.bottom, moreOrLessEquals(WavesPainter.surfaceHeight(h, 1000 / 2500, base: 72, headroom: 80)));
  });

  testWidgets('the marks follow the unit', (tester) async {
    await pumpScene(tester, look: Look.ocean, unit: VolumeUnit.flOz);
    expect(find.text('16 oz'), findsOneWidget);
  });

  testWidgets('at night the marks above the water are light', (tester) async {
    await pumpScene(tester, look: Look.ocean, brightness: Brightness.dark, fraction: .1);
    final above = mark(tester, '2.0L').style!.color!;
    expect(above.computeLuminance(), greaterThan(.5));
  });

  testWidgets('the scene has no percentage of its own: the buoy is pinned under the card', (tester) async {
    await pumpScene(tester, look: Look.ocean, fraction: .6);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('a lighthouse, three gulls, a sailboat and a seabed', (tester) async {
    await pumpScene(tester, look: Look.ocean);
    expect(find.byKey(const ValueKey('ocean-lighthouse')), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('ocean-gull-$i')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('ocean-boat')), findsOneWidget);
    expect(find.byKey(const ValueKey('ocean-seabed')), findsOneWidget);
  });

  testWidgets('the lighthouse stands at the right edge, in the band of distant sea', (tester) async {
    await pumpScene(tester, look: Look.ocean);
    final lighthouse = tester.getRect(find.byKey(const ValueKey('ocean-lighthouse')));
    final band = tester.getRect(find.byKey(const ValueKey('ocean-horizon')));
    expect(lighthouse.size, const Size(100, 80));
    expect(tester.getRect(find.byType(OceanScene)).right - lighthouse.right, 8);
    expect(lighthouse.bottom, greaterThan(band.top));
    expect(lighthouse.bottom, lessThan(band.bottom));
  });

  testWidgets('the sailboat rides the surface 54 px from the left while the level glides', (tester) async {
    final s = settings(people: 0, effect: WaterEffect.still);
    await pumpScene(tester, look: Look.ocean, fraction: .3, reduced: false, s: s);
    await tester.pump(const Duration(seconds: 1));
    await pumpScene(tester, look: Look.ocean, fraction: .6, reduced: false, s: s);
    await tester.pump(const Duration(milliseconds: 150));
    final shown = wavesIn(tester).level;
    expect(shown, inExclusiveRange(.3, .6));
    final boat = positionedAround(tester, find.byKey(const ValueKey('ocean-boat')));
    expect(boat.left, 54);
    expect(boat.bottom, moreOrLessEquals(WavesPainter.surfaceHeight(h, shown, base: 72, headroom: 80) - 5, epsilon: .01));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the seabed lies under the water, cut off at the surface', (tester) async {
    await pumpScene(tester, look: Look.ocean, fraction: .25);
    final bed = tester.getRect(find.byKey(const ValueKey('ocean-seabed')));
    final scene = tester.getRect(find.byType(OceanScene));
    expect(bed.bottom, scene.bottom);
    expect(bed.height, moreOrLessEquals(WavesPainter.surfaceHeight(h, .25, base: 72, headroom: 80)));
  });

  testWidgets('a sun by day and a moon by night', (tester) async {
    await pumpScene(tester, look: Look.ocean);
    expect(find.byKey(const ValueKey('ocean-sun')), findsOneWidget);
    expect(find.byKey(const ValueKey('ocean-moon')), findsNothing);
    await pumpScene(tester, look: Look.ocean, brightness: Brightness.dark);
    expect(find.byKey(const ValueKey('ocean-moon')), findsOneWidget);
    expect(find.byKey(const ValueKey('ocean-sun')), findsNothing);
  });

  test('the beacon glows brighter at night', () {
    expect(OceanColours.night.beacon.a, greaterThan(OceanColours.day.beacon.a));
    expect(OceanColours.night.beaconRadius, greaterThan(OceanColours.day.beaconRadius));
  });

  test('the beacon pulses between .35 and .85 opacity every 3.4 s', () {
    expect(oceanBeaconPulse(0).opacity, moreOrLessEquals(.35));
    expect(oceanBeaconPulse(1.7).opacity, moreOrLessEquals(.85));
    expect(oceanBeaconPulse(1.7).scale, moreOrLessEquals(1.08));
    expect(oceanBeaconPulse(3.4).scale, moreOrLessEquals(.94));
  });
}
