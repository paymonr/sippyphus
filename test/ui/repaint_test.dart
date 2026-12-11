import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/string_lights.dart';
import 'package:sippyphus/ui/scene/today_scene.dart';
import 'package:sippyphus/ui/scene/waves.dart';

import 'helpers.dart';

/// The size of the nearest repaint boundary at or above [f]'s render object.
Size boundaryOf(WidgetTester tester, Finder f) {
  RenderObject? r = tester.renderObject(f);
  while (r != null && !r.isRepaintBoundary) {
    r = r.parent;
  }
  return (r! as RenderBox).size;
}

void main() {
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearPlatformBrightnessTestValue());

  testWidgets('the lit lights repaint only their own strip', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final h = await Harness.create();
    await pumpApp(tester, h);
    final paint = find.descendant(of: find.byType(StringLightsBar), matching: find.byType(CustomPaint)).first;
    expect(boundaryOf(tester, paint).height, 24);
  });

  for (final look in Look.values) {
    testWidgets('the moving water repaints only the scene: $look', (tester) async {
      final h = await Harness.create();
      await h.state.updateSettings(h.state.settings.copyWith(look: look));
      await pumpApp(tester, h);
      final waves = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is WavesPainter).first;
      expect(boundaryOf(tester, waves), tester.getSize(find.byType(TodayScene)));
    });
  }
}
