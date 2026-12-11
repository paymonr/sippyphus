import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/string_lights.dart';

StringLightsPainter painterIn(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(StringLightsBar), matching: find.byType(CustomPaint)))
    .map((c) => c.painter)
    .whereType<StringLightsPainter>()
    .single;

Future<void> pumpBar(WidgetTester tester, StringLights s, Brightness b) => tester.pumpWidget(MediaQuery(
    data: const MediaQueryData(disableAnimations: true),
    child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 390, child: StringLightsBar(setting: s, brightness: b))))));

void main() {
  test('bulbLayout gives 15 bulbs hanging below the wire', () {
    final bulbs = bulbLayout(390);
    expect(bulbs.length, 15);
    final wire = wirePath(390);
    for (final b in bulbs) {
      expect(b.x, inInclusiveRange(-10, 400));
      expect(b.y, inInclusiveRange(1, 24));
      expect(wire.getBounds().inflate(1).contains(Offset(b.x, b.y)), isTrue);
    }
    // The middle bulb of the first swag sits at the swag's lowest point.
    expect(bulbs[2].x, closeTo(60, 0.01));
    expect(bulbs[2].y, closeTo(15.5, 0.01));
  });

  test('bulbLayout scales with the width', () {
    expect(bulbLayout(780)[2].x, closeTo(120, 0.01));
    expect(bulbLayout(780)[2].y, closeTo(15.5, 0.01));
  });

  testWidgets('StringLightsBar is zero height when Off', (tester) async {
    await pumpBar(tester, StringLights.off, Brightness.dark);
    expect(tester.getSize(find.byType(StringLightsBar)).height, 0);
  });

  testWidgets('StringLightsBar is 24 px tall when on', (tester) async {
    await pumpBar(tester, StringLights.warmYellow, Brightness.light);
    expect(tester.getSize(find.byType(StringLightsBar)).height, 24);
  });

  testWidgets('StringLightsBar is unlit in light mode and lit in dark mode', (tester) async {
    await pumpBar(tester, StringLights.colourful, Brightness.light);
    expect(painterIn(tester).lit, isFalse);
    await pumpBar(tester, StringLights.colourful, Brightness.dark);
    expect(painterIn(tester).lit, isTrue);
  });

  testWidgets('warm yellow uses one colour, colourful uses five', (tester) async {
    await pumpBar(tester, StringLights.warmYellow, Brightness.dark);
    expect(painterIn(tester).colours.length, 1);
    await pumpBar(tester, StringLights.colourful, Brightness.dark);
    expect(painterIn(tester).colours.length, 5);
  });

  testWidgets('lights hold still with reduced motion and twinkle without it', (tester) async {
    await pumpBar(tester, StringLights.colourful, Brightness.dark);
    await tester.pump(const Duration(seconds: 1));
    expect(painterIn(tester).t, isNull);
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
                width: 390, child: StringLightsBar(setting: StringLights.colourful, brightness: Brightness.dark)))));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(painterIn(tester).t, greaterThan(0));
  });
}
