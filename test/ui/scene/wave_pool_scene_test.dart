import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sippyphus/ui/scene/people.dart';
import 'package:sippyphus/ui/scene/today_scene.dart';
import 'package:sippyphus/ui/scene/wave_pool.dart';
import 'package:sippyphus/ui/scene/waves.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';

AppSettings settings({WaterEffect effect = WaterEffect.wavePool, int people = 3, int fish = 3}) =>
    AppSettings.defaults().copyWith(swimmers: people, floaters: people, fish: fish, waterEffect: effect);

Widget scene(Look look, int bursts,
        {Brightness brightness = Brightness.light, AppSettings? s, bool reduced = false, double fraction = .4}) =>
    MediaQuery(
      data: MediaQueryData(size: const Size(390, 844), disableAnimations: reduced),
      child: MaterialApp(
        theme: SipTheme.resolve(look, brightness).toThemeData(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 390,
              height: look == Look.pool ? 760 : 300,
              child: TodayScene(
                  fraction: fraction, goalMl: 2500, unit: VolumeUnit.ml, settings: s ?? settings(), burstCount: bursts, seed: 5),
            ),
          ),
        ),
      ),
    );

Future<void> pumpScene(WidgetTester tester, Look look, int bursts,
    {Brightness brightness = Brightness.light, AppSettings? s, bool reduced = false, double fraction = .4}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(scene(look, bursts, brightness: brightness, s: s, reduced: reduced, fraction: fraction));
}

Iterable<T> paintersOf<T>(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<T>();

WavesPainter wavesIn(WidgetTester tester) => paintersOf<WavesPainter>(tester).first;

/// Settles the theme, then logs a drink.
Future<void> drink(WidgetTester tester, Look look, {AppSettings? s, bool reduced = false, Brightness b = Brightness.light}) async {
  await pumpScene(tester, look, 0, s: s, reduced: reduced, brightness: b);
  await tester.pump(const Duration(milliseconds: 300));
  await pumpScene(tester, look, 1, s: s, reduced: reduced, brightness: b);
}

Future<void> finish(WidgetTester tester) async {
  await tester.pump(Duration(milliseconds: (WavePool.totalSeconds * 1000).ceil() + 50));
  await tester.pumpWidget(const SizedBox());
}

void main() {
  test('each look sets how big its swells are', () {
    expect(WaveStyle.deep.wavePoolAmp, 30);
    expect(WaveStyle.hill.wavePoolAmp, 18);
    expect(WaveStyle.clear.wavePoolAmp, 24);
    expect(WaveStyle.pool.wavePoolAmp, 33);
    expect(WaveStyle.ocean.wavePoolAmp, 33);
  });

  for (final look in Look.values) {
    testWidgets('a drink sets the water rolling 0.4 s later, then it settles: $look', (tester) async {
      await drink(tester, look);
      await tester.pump(const Duration(milliseconds: 300));
      expect(wavesIn(tester).waveT, lessThan(0), reason: 'still waiting');
      await tester.pump(const Duration(milliseconds: 1600));
      final w = wavesIn(tester);
      expect(w.wave, isNotNull);
      expect(w.waveT, closeTo(1.5, .05));
      expect(w.wave!.amp, switch (look) { Look.deep => 30, Look.hill => 18, Look.clear => 24, Look.pool => 33, Look.ocean => 33 });
      expect(w.ambientOpacity, 0, reason: 'the gentle waves hide while it plays');
      expect(tester.takeException(), isNull);
      await tester.pump(Duration(milliseconds: (WavePool.totalSeconds * 1000).ceil() - 1900 + 50));
      expect(wavesIn(tester).waveT, isNull);
      expect(wavesIn(tester).ambientOpacity, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('the wave plays only for Wave pool', (tester) async {
    await drink(tester, Look.deep, s: settings(effect: WaterEffect.ripple));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      expect(wavesIn(tester).waveT, isNull);
    }
    await finish(tester);
  });

  testWidgets('the wave doesn\'t play under reduced motion', (tester) async {
    await drink(tester, Look.deep, reduced: true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(wavesIn(tester).waveT, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(wavesIn(tester).waveT, isNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a rebuild with the same count doesn\'t start it again', (tester) async {
    await drink(tester, Look.deep);
    await finish(tester);
    await pumpScene(tester, Look.deep, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(wavesIn(tester).waveT, isNull);
  });

  testWidgets('swimmers, floaters and fish all ride the same wave as the water', (tester) async {
    await drink(tester, Look.deep);
    await tester.pump(const Duration(milliseconds: 2400));
    final w = wavesIn(tester);
    final people = paintersOf<PeoplePainter>(tester).single, fish = paintersOf<FishPainter>(tester).single;
    expect(people.wave, same(w.wave));
    expect(people.waveT, w.waveT);
    expect(fish.wave, same(w.wave));
    expect(fish.waveT, w.waveT);
    await finish(tester);
  });

  testWidgets('the level rises in 0.4 s under Wave pool', (tester) async {
    await pumpScene(tester, Look.deep, 0, fraction: .3);
    await tester.pump(const Duration(milliseconds: 300));
    await pumpScene(tester, Look.deep, 1, fraction: .6);
    await tester.pump(const Duration(milliseconds: 450));
    expect(wavesIn(tester).level, .6);
    await finish(tester);
  });

  testWidgets('Pool\'s float rides the wave', (tester) async {
    await drink(tester, Look.pool);
    await tester.pump(const Duration(milliseconds: 4400));
    final w = wavesIn(tester);
    final ride = tester.widget<Transform>(find.byKey(const ValueKey('pool-float-ride')));
    final x = 390 - 26 - 30.0;
    expect(ride.transform.getTranslation().y, closeTo(-w.wave!.heightAt(x, w.waveT!), .01));
    await finish(tester);
  });

  testWidgets('Ocean\'s sailboat rides the wave, as in the mockup', (tester) async {
    await drink(tester, Look.ocean);
    await tester.pump(const Duration(milliseconds: 4400));
    final w = wavesIn(tester);
    final ride = tester.widget<Transform>(find.byKey(const ValueKey('ocean-boat-ride')));
    const x = 54 + 26.0;
    expect(w.wave!.heightAt(x, w.waveT!).abs(), greaterThan(1), reason: 'a moment when the water there is moving');
    expect(ride.transform.getTranslation().y, closeTo(-w.wave!.heightAt(x, w.waveT!), .01));
    await finish(tester);
  });

  for (final look in Look.values) {
    for (final b in Brightness.values) {
      testWidgets('plays through without errors: $look $b', (tester) async {
        await drink(tester, look, b: b, s: settings(people: 9, fish: 9));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 450));
          expect(tester.takeException(), isNull, reason: 'at ${i * .45} s');
        }
        await finish(tester);
      });
    }
  }
}
