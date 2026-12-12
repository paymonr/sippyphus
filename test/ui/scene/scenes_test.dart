import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sippyphus/ui/scene/hill_scene.dart';
import 'package:sippyphus/ui/scene/people.dart';
import 'package:sippyphus/ui/scene/today_scene.dart';
import 'package:sippyphus/ui/scene/pool_scene.dart';
import 'package:sippyphus/ui/scene/waves.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';

AppSettings settings({int people = 3, int fish = 0, WaterEffect effect = WaterEffect.ripple}) =>
    AppSettings.defaults().copyWith(swimmers: people, floaters: people, fish: fish, waterEffect: effect);

Future<void> pumpScene(WidgetTester tester,
    {Look look = Look.deep,
    Brightness brightness = Brightness.light,
    double fraction = 0.4,
    int goalMl = 2500,
    VolumeUnit unit = VolumeUnit.ml,
    AppSettings? s,
    int burstCount = 0,
    bool reduced = true}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MediaQuery(
    data: MediaQueryData(size: const Size(390, 844), disableAnimations: reduced),
    child: MaterialApp(
      theme: SipTheme.resolve(look, brightness).toThemeData(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 390,
            height: look == Look.pool || look == Look.ocean ? 760 : 300,
            child: TodayScene(
                fraction: fraction, goalMl: goalMl, unit: unit, settings: s ?? settings(), burstCount: burstCount, seed: 5),
          ),
        ),
      ),
    ),
  ));
  // Let MaterialApp's theme change finish.
  await tester.pump(const Duration(milliseconds: 300));
}

WavesPainter wavesIn(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<WavesPainter>().first;

Iterable<FishPainter> fishIn(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<FishPainter>();

void main() {
  for (final look in Look.values) {
    testWidgets('every look has the chosen number of fish under the surface: $look', (tester) async {
      await pumpScene(tester, look: look, s: settings(fish: 6));
      expect(fishIn(tester).single.fish.length, 6);
      await pumpScene(tester, look: look, s: settings(fish: 0));
      expect(fishIn(tester), isEmpty);
    });
  }

  for (final look in Look.values) {
    for (final b in Brightness.values) {
      for (final people in [0, 9]) {
        testWidgets('each look renders in light and dark with 0 and 9 people: $look $b $people', (tester) async {
          await pumpScene(tester, look: look, brightness: b, s: settings(people: people));
          expect(tester.takeException(), isNull);
          expect(find.byType(TodayScene), findsOneWidget);
        });
      }
    }
  }

  for (final look in [Look.deep, Look.clear, Look.pool]) {
    testWidgets('just under the goal fills to the top; over it, no overflow: $look', (tester) async {
      await pumpScene(tester, look: look, fraction: .999);
      expect(wavesIn(tester).level, .999);
      // Over the goal the pool party is on and the water settles to make room for it.
      await pumpScene(tester, look: look, fraction: 1.6);
      expect(tester.takeException(), isNull);
      expect(wavesIn(tester).level, lessThan(1.0));
    });
  }

  testWidgets('over the goal fills to the top without overflow: Look.ocean', (tester) async {
    await pumpScene(tester, look: Look.ocean, fraction: 1.6);
    expect(tester.takeException(), isNull);
    expect(wavesIn(tester).level, 1.0);
  });

  testWidgets('Hill over the goal puts the boulder at the top', (tester) async {
    await pumpScene(tester, look: Look.hill, fraction: 1.6);
    expect(tester.takeException(), isNull);
    expect(tester.widget<HillProgress>(find.byType(HillProgress)).progress, 1.0);
  });

  testWidgets('Hill flag shows the goal in the user\'s unit', (tester) async {
    await pumpScene(tester, look: Look.hill);
    expect(find.text(formatVolume(2500, VolumeUnit.ml)), findsOneWidget);
    await pumpScene(tester, look: Look.hill, unit: VolumeUnit.flOz);
    expect(find.text('84.5 fl oz'), findsOneWidget);
  });

  // The old "light under the surface" was evenly spaced blurred bars, which read as squares in the water.
  for (final look in Look.values) {
    for (final b in Brightness.values) {
      testWidgets('no blurred square stripes under the surface: $look $b', (tester) async {
        await pumpScene(tester, look: look, brightness: b);
        expect(find.byType(ImageFiltered), findsNothing);
      });
    }
  }

  testWidgets('Pool shows marks from poolMarksMl', (tester) async {
    await pumpScene(tester, look: Look.pool);
    for (final label in ['0.5L', '1.0L', '1.5L', '2.0L']) {
      expect(find.text(label), findsOneWidget);
    }
    await pumpScene(tester, look: Look.pool, unit: VolumeUnit.flOz);
    expect(find.text('16 oz'), findsOneWidget);
  });

  testWidgets('Clear shows the percentage, even over the goal', (tester) async {
    await pumpScene(tester, look: Look.clear, fraction: 1.2);
    expect(find.text('120%'), findsOneWidget);
  });

  testWidgets('Hill at night shows the moon', (tester) async {
    await pumpScene(tester, look: Look.hill, brightness: Brightness.dark);
    expect(find.byKey(const ValueKey('hill-moon')), findsOneWidget);
    await pumpScene(tester, look: Look.hill, brightness: Brightness.light);
    expect(find.byKey(const ValueKey('hill-sun')), findsOneWidget);
  });

  testWidgets('with animations disabled nothing is scheduled', (tester) async {
    for (final look in Look.values) {
      await pumpScene(tester, look: look, reduced: true);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.hasScheduledFrame, isFalse, reason: '$look');
    }
  });

  testWidgets('Still with nobody in the water holds everything still', (tester) async {
    await pumpScene(tester, s: settings(people: 0, effect: WaterEffect.still), reduced: false);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('the clock stops when the app is paused', (tester) async {
    await pumpScene(tester, reduced: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Pool\'s float rides the water while the level glides', (tester) async {
    await pumpScene(tester, look: Look.pool, fraction: .3, reduced: false, s: settings(people: 0, effect: WaterEffect.still));
    await tester.pump(const Duration(seconds: 1));
    await pumpScene(tester, look: Look.pool, fraction: .6, reduced: false, s: settings(people: 0, effect: WaterEffect.still));
    await tester.pump(const Duration(milliseconds: 150));
    final waves = tester.widget<CustomPaint>(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is WavesPainter).first);
    final shown = (waves.painter! as WavesPainter).level;
    expect(shown, inExclusiveRange(.3, .6));
    final float = tester.widget<Positioned>(find.ancestor(of: find.text('60%'), matching: find.byType(Positioned)).first);
    expect(float.bottom,
        moreOrLessEquals(WavesPainter.surfaceHeight(760, shown, base: PoolScene.base, headroom: PoolScene.headroom) - 15,
            epsilon: .01));
    await tester.pump(const Duration(seconds: 1));
  });

  test('the hill\'s dashed contour is laid out once, 5 px dashes every 10 px', () {
    final g = HillGeometry(390);
    expect(identical(g.dashedContour, g.dashedContour), isTrue);
    final length = g.contour.computeMetrics().fold<double>(0, (s, m) => s + m.length);
    final dashes = g.dashedContour.computeMetrics().toList();
    expect(dashes.length, (length / 10).ceil());
    for (final d in dashes.take(dashes.length - 1)) {
      expect(d.length, moreOrLessEquals(5, epsilon: .01));
    }
  });
}
