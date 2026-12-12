import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/waves.dart';

import 'helpers.dart';

/// With animations on: what moves, and that it stops when it can't be seen.
double waterTime(WidgetTester tester) => (tester
        .widget<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is WavesPainter).first)
        .painter! as WavesPainter)
    .t;

Future<void> openTab(WidgetTester tester, String tab) async {
  await tester.tap(find.text(tab).last);
  // Past the tap's ink ripple (about a second).
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearPlatformBrightnessTestValue());

  testWidgets('with animations on, Today\'s water moves', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h, motion: true);
    final before = waterTime(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(waterTime(tester), greaterThan(before));
  });

  testWidgets('leaving Today stops its water; unlit lights don\'t tick', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    final h = await Harness.create();
    await pumpApp(tester, h, motion: true);
    expect(tester.binding.hasScheduledFrame, isTrue);
    await openTab(tester, 'Stats');
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('lit lights keep ticking on other tabs in dark mode', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final h = await Harness.create();
    await pumpApp(tester, h, motion: true);
    await openTab(tester, 'Stats');
    expect(tester.binding.hasScheduledFrame, isTrue);
    await h.state.updateSettings(h.state.settings.copyWith(stringLights: StringLights.off));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Still with nobody in the water holds Today still', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    final h = await Harness.create();
    await h.state.updateSettings(
        h.state.settings.copyWith(waterEffect: WaterEffect.still, swimmers: 0, floaters: 0, fish: 0));
    await pumpApp(tester, h, motion: true);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
