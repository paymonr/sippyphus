import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/ui/scene/party.dart';
import 'package:sippyphus/ui/scene/party_layer.dart';
import 'package:sippyphus/ui/scene/people.dart';
import 'package:sippyphus/ui/scene/today_scene.dart';
import 'package:sippyphus/ui/scene/waves.dart';

import '../repaint_test.dart' show boundaryOf;
import 'ocean_scene_test.dart' show positionedAround;
import 'scenes_test.dart' show pumpScene, settings, wavesIn;

Iterable<PartyPainter> partyIn(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<PartyPainter>();

Iterable<PeoplePainter> peopleIn(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<PeoplePainter>();

void main() {
  testWidgets('below the goal: no party', (tester) async {
    await pumpScene(tester, fraction: .9);
    expect(partyIn(tester), isEmpty);
    expect(peopleIn(tester), isNotEmpty);
  });

  for (final look in Look.values) {
    testWidgets('at or over the goal on open: the party, no burst: $look', (tester) async {
      await pumpScene(tester, look: look, fraction: 1.2, reduced: false);
      final party = partyIn(tester).single;
      expect(party.party.burstStart, isNull);
      expect(party.frame.phase, PartyPhase.party);
      expect(peopleIn(tester), isEmpty, reason: 'everyone is on a toy instead');
    });
  }

  testWidgets('a drink that crosses the goal: the burst, then the party', (tester) async {
    await pumpScene(tester, fraction: .9, reduced: false);
    await pumpScene(tester, fraction: 1.05, burstCount: 1, reduced: false);
    expect(partyIn(tester).single.frame.phase, PartyPhase.burst);
    await tester.pump(const Duration(seconds: 2));
    expect(partyIn(tester).single.frame.phase, PartyPhase.burst);
    await tester.pump(const Duration(seconds: 2));
    expect(partyIn(tester).single.frame.phase, PartyPhase.party);
  });

  testWidgets('another drink at the party does not burst again', (tester) async {
    await pumpScene(tester, fraction: .9, reduced: false);
    await pumpScene(tester, fraction: 1.05, burstCount: 1, reduced: false);
    await tester.pump(const Duration(seconds: 5));
    await pumpScene(tester, fraction: 1.2, burstCount: 2, reduced: false);
    expect(partyIn(tester).single.frame.phase, PartyPhase.party);
  });

  testWidgets('undo below the goal: the party is gone', (tester) async {
    await pumpScene(tester, fraction: .9, reduced: false);
    await pumpScene(tester, fraction: 1.05, burstCount: 1, reduced: false);
    await pumpScene(tester, fraction: .9, burstCount: 1, reduced: false);
    expect(partyIn(tester), isEmpty);
    expect(peopleIn(tester), isNotEmpty);
  });

  for (final (look, placement) in [(Look.deep, PartyPlacement.deep), (Look.clear, PartyPlacement.flask), (Look.pool, PartyPlacement.pool), (Look.ocean, PartyPlacement.ocean)]) {
    testWidgets('at the party the water settles to make room for the toys and the ball: $look', (tester) async {
      await pumpScene(tester, look: look, fraction: 1.4);
      expect(placement.partyFill, lessThan(.6));
      expect(wavesIn(tester).level, placement.partyFill);
      await pumpScene(tester, look: look, fraction: .99);
      expect(wavesIn(tester).level, .99);
    });
  }

  testWidgets('at the party Flask\'s percentage moves down to the bottom of the flask', (tester) async {
    await pumpScene(tester, look: Look.clear, fraction: .9);
    final flask = tester.getCenter(find.byType(TodayScene));
    expect(tester.getCenter(find.text('90%')).dy, closeTo(flask.dy, 12));
    await pumpScene(tester, look: Look.clear, fraction: 1.2);
    expect(tester.getCenter(find.text('120%')).dy, greaterThan(flask.dy + 60));
    expect(tester.takeException(), isNull);
  });

  testWidgets('at Ocean\'s party the sailboat stays on the water as it settles', (tester) async {
    await pumpScene(tester, look: Look.ocean, fraction: 1.2);
    final boat = positionedAround(tester, find.byKey(const ValueKey('ocean-boat')));
    expect(boat.bottom,
        moreOrLessEquals(WavesPainter.surfaceHeight(760, PartyPlacement.ocean.partyFill, base: 72, headroom: 80) - 5,
            epsilon: .01));
  });

  testWidgets('Ocean\'s party floats below the horizon, so the lighthouse stays clear', (tester) async {
    await pumpScene(tester, look: Look.ocean, fraction: 1.2);
    final band = tester.getRect(find.byKey(const ValueKey('ocean-horizon')));
    final scene = tester.getRect(find.byType(TodayScene));
    final surface = scene.bottom - WavesPainter.surfaceHeight(760, PartyPlacement.ocean.partyFill, base: 72, headroom: 80);
    expect(surface, greaterThan(band.bottom));
  });

  testWidgets('the guests are the swimmers and floaters', (tester) async {
    await pumpScene(tester, fraction: 1, s: settings(people: 4, fish: 2));
    expect(partyIn(tester).single.frame.guests, hasLength(8));
  });

  testWidgets('the party moves even with Still water and nobody in it', (tester) async {
    await pumpScene(tester, fraction: 1, s: settings(people: 0, effect: WaterEffect.still), reduced: false);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('the disco ball\'s colours cycle on screen', (tester) async {
    await pumpScene(tester, fraction: 1, reduced: false);
    final before = partyIn(tester).single.frame.disco.hue;
    await tester.pump(const Duration(milliseconds: 500));
    expect(partyIn(tester).single.frame.disco.hue, isNot(before));
  });

  group('reduced motion', () {
    testWidgets('no burst: crossing the goal shows the party standing still', (tester) async {
      await pumpScene(tester, fraction: .9);
      await pumpScene(tester, fraction: 1.05, burstCount: 1);
      final party = partyIn(tester).single;
      expect(party.party.burstStart, isNull);
      expect(party.frame.phase, PartyPhase.party);
    });

    testWidgets('no ticker runs at the party in any look', (tester) async {
      for (final look in Look.values) {
        await pumpScene(tester, look: look, fraction: .9);
        await pumpScene(tester, look: look, fraction: 1.05, burstCount: 1);
        await tester.pump(const Duration(seconds: 2));
        expect(tester.binding.hasScheduledFrame, isFalse, reason: '$look');
        expect(partyIn(tester), isNotEmpty, reason: '$look');
      }
    });
  });

  for (final look in Look.values) {
    for (final b in Brightness.values) {
      for (final people in [0, AppSettings.maxPeople]) {
        testWidgets('the party draws without trouble: $look $b $people people', (tester) async {
          await pumpScene(tester, look: look, brightness: b, fraction: .9, s: settings(people: people, fish: people),
              reduced: false);
          await pumpScene(tester, look: look, brightness: b, fraction: 1.3, burstCount: 1,
              s: settings(people: people, fish: people), reduced: false);
          for (var i = 0; i < 12; i++) {
            await tester.pump(const Duration(milliseconds: 400));
          }
          expect(tester.takeException(), isNull);
          expect(partyIn(tester).single.frame.guests, hasLength(people * 2));
        });
      }
    }
  }

  for (final look in Look.values) {
    testWidgets('the party repaints only the scene: $look', (tester) async {
      await pumpScene(tester, look: look, fraction: 1.2);
      final paint = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PartyPainter);
      expect(boundaryOf(tester, paint), tester.getSize(find.byType(TodayScene)));
    });
  }
}
