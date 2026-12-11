import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/waves.dart';
import 'package:sippyphus/ui/sound_effects_screen.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';

int bursts(WidgetTester tester) => tester.widget<WaterLayers>(find.byType(WaterLayers)).burstCount;

void main() {
  testWidgets('effect previews rest while the app is in the background', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: SipTheme.resolve(Look.deep, Brightness.dark).toThemeData(),
      home: const Scaffold(body: Center(child: EffectPreview(effect: WaterEffect.ripple))),
    ));
    await tester.pump(const Duration(milliseconds: 2700));
    expect(bursts(tester), 1);

    // As a phone does it: one step at a time.
    for (final st in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(st);
    }
    await tester.pump(const Duration(seconds: 8));
    expect(bursts(tester), 1);

    for (final st in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(st);
    }
    await tester.pump(const Duration(milliseconds: 2700));
    expect(bursts(tester), 2);
    await tester.pumpWidget(const SizedBox());
  });
}
