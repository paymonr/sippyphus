import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/hill_scene.dart';

import 'scenes_test.dart' show pumpScene, settings;

HillPainter hillIn(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<HillPainter>().single;

void main() {
  final steps = [for (var i = 0; i < 20; i++) i / 20];

  for (final width in [390.0, 600.0]) {
    test('the pusher\'s feet stand on the slope all the way up ($width px wide)', () {
      final g = HillGeometry(width);
      for (final p in steps) {
        for (final stride in [-2.6, 0.0, 2.6]) {
          final pose = g.pusherAt(p, stride: stride);
          for (final foot in [pose.backFoot, pose.frontFoot]) {
            expect(foot.dy, moreOrLessEquals(g.groundAt(foot.dx), epsilon: .01), reason: 'p $p stride $stride');
          }
        }
      }
    });

    test('the pusher\'s hands are on the back of the boulder and the head stays clear ($width px wide)', () {
      final g = HillGeometry(width);
      for (final p in steps) {
        final pose = g.pusherAt(p), boulder = g.boulderAt(p);
        expect((pose.hands - boulder).distance, moreOrLessEquals(15, epsilon: .5), reason: 'hands at $p');
        expect(pose.hands.dx, lessThan(boulder.dx), reason: 'hands behind at $p');
        // Head (r 3.4) against the boulder (r 15.5): touching at most, never inside.
        expect((pose.head - boulder).distance, greaterThan(15.5 + 3.4 - 1), reason: 'head at $p');
        expect(pose.cheering, isFalse);
      }
    });
  }

  test('the pusher\'s legs are two 7 px bones that never stretch past 14 px', () {
    final g = HillGeometry(390);
    for (final p in steps) {
      final pose = g.pusherAt(p);
      for (final (knee, foot) in [(pose.backKnee, pose.backFoot), (pose.frontKnee, pose.frontFoot)]) {
        final reach = (foot - pose.hip).distance;
        if (reach < 14) {
          expect((knee - pose.hip).distance, moreOrLessEquals(7, epsilon: .01), reason: 'thigh at $p');
          expect((foot - knee).distance, moreOrLessEquals(7, epsilon: .01), reason: 'shin at $p');
        }
        expect(reach, lessThan(16), reason: 'leg at $p');
      }
    }
  });

  test('at the summit the pusher stands beside the boulder with arms up', () {
    final g = HillGeometry(390);
    final pose = g.summitPose(), boulder = g.boulderAt(1);
    expect(pose.cheering, isTrue);
    expect(pose.backFoot.dy, moreOrLessEquals(g.groundAt(pose.backFoot.dx), epsilon: .01));
    expect(pose.head.dx, lessThan(boulder.dx - 15.5 - 3.4));
    expect(pose.hands.dy, lessThan(pose.head.dy));
  });

  test('between drinks: a 2.6 s beat, 5 px shoved up then a slide back', () {
    expect(HillGeometry.struggle(0).creep, 0);
    expect(HillGeometry.struggle(.7 * 2.6).creep, moreOrLessEquals(5, epsilon: .01));
    expect(HillGeometry.struggle(2.6).creep, moreOrLessEquals(0, epsilon: .01));
    for (var t = 0.0; t < 5.2; t += .05) {
      expect(HillGeometry.struggle(t).creep, inInclusiveRange(0, 5));
    }
    expect(HillGeometry.struggle(.6).gait, isNot(0), reason: 'steps while shoving');
    expect(HillGeometry.struggle(.85 * 2.6).gait, 0, reason: 'feet skid while it slips');
  });

  testWidgets('Hill shows someone shoving the boulder a little between drinks', (tester) async {
    await pumpScene(tester, look: Look.hill, fraction: .5, reduced: false);
    await tester.pump(const Duration(milliseconds: 1500)); // the 1.2 s roll is over
    final atStart = hillIn(tester).p;
    await tester.pump(const Duration(milliseconds: 600));
    final shoved = hillIn(tester).p;
    expect(shoved, greaterThan(.5));
    expect(shoved, isNot(atStart));
    expect(hillIn(tester).pose.cheering, isFalse);
    expect(hillIn(tester).pose.hands, isNot(Offset.zero));
  });

  testWidgets('with the Still effect, the boulder and the pusher hold still', (tester) async {
    await pumpScene(tester, look: Look.hill, fraction: .5, reduced: false, s: settings(people: 0, effect: WaterEffect.still));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(hillIn(tester).p, .5);
    await tester.pump(const Duration(milliseconds: 700));
    expect(hillIn(tester).p, .5);
  });

  testWidgets('at the goal the pusher cheers', (tester) async {
    await pumpScene(tester, look: Look.hill, fraction: 1.2, reduced: false);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(hillIn(tester).p, 1);
    expect(hillIn(tester).pose.cheering, isTrue);
  });
}
