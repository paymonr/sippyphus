import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/ui/scene/party.dart';
import 'package:sippyphus/ui/scene/people.dart';

void main() {
  group('when the party starts', () {
    test('below the goal there is no party', () {
      expect(partyCue(after: 0.4), PartyCue.off);
      expect(partyCue(before: 0.2, after: 0.9, drank: true), PartyCue.off);
    });

    test('at or over the goal on open: party, no burst', () {
      expect(partyCue(after: 1), PartyCue.party);
      expect(partyCue(after: 1.4), PartyCue.party);
    });

    test('a drink that crosses the goal bursts', () {
      expect(partyCue(before: 0.9, after: 1, drank: true), PartyCue.burst);
      expect(partyCue(before: 0.5, after: 1.3, drank: true), PartyCue.burst);
    });

    test('crossing without a drink (an edit, a lower goal) parties without a burst', () {
      expect(partyCue(before: 0.9, after: 1.1), PartyCue.party);
    });

    test('another drink once the goal is met keeps the party, no new burst', () {
      expect(partyCue(before: 1.1, after: 1.2, drank: true), PartyCue.party);
    });

    test('undo below the goal ends it', () {
      expect(partyCue(before: 1.1, after: 0.9), PartyCue.off);
    });
  });

  group('Party', () {
    test('off is not on', () {
      expect(Party.off.on, isFalse);
    });

    test('a burst lasts 3.6 s, then the party goes on', () {
      const p = Party(on: true, burstStart: 10);
      expect(p.phaseAt(10), PartyPhase.burst);
      expect(p.phaseAt(13.5), PartyPhase.burst);
      expect(p.phaseAt(13.7), PartyPhase.party);
      expect(p.elapsedAt(12), 2);
    });

    test('a party without a burst is already settled', () {
      const p = Party(on: true);
      expect(p.phaseAt(0), PartyPhase.party);
      expect(p.elapsedAt(0), greaterThanOrEqualTo(partyBurstSeconds));
      expect(p.elapsedAt(5), greaterThan(p.elapsedAt(0)));
    });
  });

  group('guests', () {
    for (final (s, f) in [(0, 0), (3, 3), (8, 0), (0, 8), (8, 8)]) {
      test('everyone is on a pool toy: $s swimmers + $f floaters', () {
        final people = generatePeople(seed: 7, swimmers: s, floaters: f);
        final guests = partyGuests(people, seed: 7, kinds: PartyPlacement.pool.kinds);
        expect(guests.length, s + f);
        expect(guests.where((g) => g.wasSwimmer).length, s);
      });
    }

    test('toys follow the look\'s order and cycle', () {
      final people = generatePeople(seed: 7, swimmers: 8, floaters: 8);
      final kinds = PartyPlacement.pool.kinds;
      final guests = partyGuests(people, seed: 7, kinds: kinds);
      for (final (i, g) in guests.indexed) {
        expect(g.kind, kinds[i % kinds.length]);
      }
    });

    test('the same seed gives the same guests', () {
      final people = generatePeople(seed: 7, swimmers: 3, floaters: 3);
      final a = partyGuests(people, seed: 7, kinds: PartyPlacement.pool.kinds);
      final b = partyGuests(people, seed: 7, kinds: PartyPlacement.pool.kinds);
      expect([for (final g in a) (g.kind, g.suit, g.toy, g.phase)], [for (final g in b) (g.kind, g.suit, g.toy, g.phase)]);
    });
  });

  group('frames', () {
    final everyone = generatePeople(seed: 7, swimmers: 3, floaters: 3);
    PartyFrame frameAt(double elapsed,
            {PartyPlacement placement = PartyPlacement.pool,
            Size size = const Size(390, 700),
            double surface = 400,
            People? people,
            BeachBallRally? rally}) =>
        partyFrame(placement,
            size: size,
            surface: surface,
            guests: partyGuests(people ?? everyone, seed: 7, kinds: placement.kinds),
            elapsed: elapsed,
            rally: rally ?? BeachBallRally(7));

    test('the disco ball comes down from above the top and hangs still', () {
      final start = frameAt(0).disco, end = frameAt(1.2).disco, later = frameAt(30).disco;
      expect(start.rect.bottom, lessThanOrEqualTo(0));
      expect(end.rect.top, PartyPlacement.pool.discoRest);
      expect(later.rect, end.rect);
      expect(frameAt(0.5).disco.rect.top, inExclusiveRange(start.rect.top, end.rect.top));
    });

    test('the disco ball\'s hue cycles over time', () {
      final a = frameAt(5).disco, b = frameAt(6).disco;
      expect(a.hue, isNot(b.hue));
      expect(discoFacetColours(a.hue), isNot(discoFacetColours(b.hue)));
      expect(frameAt(5).disco.hue, closeTo(frameAt(11).disco.hue, 1e-6), reason: 'one cycle every 6 s');
    });

    test('the facets are rainbow coloured, not grey', () {
      final hues = {for (final c in discoFacetColours(0)) (HSVColor.fromColor(c).hue / 60).floor()};
      expect(hues.length, greaterThanOrEqualTo(5));
    });

    test('facet highlights twinkle', () {
      final glints = [for (var t = 4.0; t < 7; t += 0.1) frameAt(t).disco.glints.first];
      expect(glints.reduce((a, b) => a > b ? a : b), greaterThan(0.5));
      expect(glints.reduce((a, b) => a < b ? a : b), 0);
    });

    test('beams and spots radiate from the ball and sweep', () {
      final a = frameAt(5), b = frameAt(6);
      expect(a.beams, hasLength(6));
      expect(a.spots, hasLength(6));
      expect(a.beams.first.from, a.disco.centre);
      expect(a.beams.first.angle, isNot(b.beams.first.angle));
    });

    test('everyone is on a toy once the burst is over; swimmers swim until they jump', () {
      final early = frameAt(0.05), settled = frameAt(4);
      expect(early.guests.where((g) => g.asSwimmer).length, 3);
      expect(settled.guests, hasLength(6));
      expect(settled.guests.where((g) => g.asSwimmer), isEmpty);
    });

    test('a swimmer climbing onto a toy makes a splash', () {
      final splashes = [for (var t = 0.0; t < partyBurstSeconds; t += 0.05) ...frameAt(t).splashes];
      expect(splashes, isNotEmpty);
      expect(frameAt(5).splashes, isEmpty);
    });

    test('guests stay across the look\'s water', () {
      for (final placement in PartyPlacement.all) {
        for (var t = 0.0; t < 40; t += 0.7) {
          for (final g in frameAt(t, placement: placement).guests) {
            expect(g.x, inInclusiveRange(0, 390), reason: '$placement $t');
          }
        }
      }
    });

    test('nobody in the water: no beach ball', () {
      expect(frameAt(5, people: generatePeople(seed: 1, swimmers: 0, floaters: 0)).ball, isNull);
    });

    test('the beach ball comes in after 2.1 s', () {
      expect(frameAt(1).ball, isNull);
      expect(frameAt(3).ball, isNotNull);
    });

    test('the beach ball hops between different people', () {
      final rally = BeachBallRally(7);
      final hitters = {for (var t = 2.2; t < 30; t += 0.1) frameAt(t, rally: rally).hitter};
      expect(hitters.length, greaterThan(2));
    });

    test('whoever hits the beach ball dips', () {
      final rally = BeachBallRally(7);
      for (var t = 5.0; t < 30; t += 0.01) {
        final f = frameAt(t, rally: rally);
        if (f.dip > 0.5) return;
      }
      fail('nobody dipped');
    });

    for (final placement in PartyPlacement.all) {
      test('the beach ball stays within the scene: $placement', () {
        for (final (size, surfaces) in [
          (const Size(390, 760), [80.0, 400.0, 688.0]),
          (const Size(242, 256), [0.0, 120.0, 250.0]),
          (const Size(224, 224), [0.0, 112.0]),
          (const Size(600, 242), [204.0]),
        ]) {
          for (final surface in surfaces) {
            for (final n in [1, 2, 9, 16]) {
              final rally = BeachBallRally(n);
              final people = generatePeople(seed: n, swimmers: n ~/ 2, floaters: n - n ~/ 2);
              for (var t = 2.1; t < 60; t += 0.05) {
                final ball = frameAt(t, placement: placement, size: size, surface: surface, people: people, rally: rally).ball!;
                final box = Offset.zero & size;
                expect(box.contains(ball.rect.topLeft) && box.contains(ball.rect.bottomRight - const Offset(.001, .001)),
                    isTrue, reason: '$size surface $surface n $n t $t ${ball.rect}');
              }
            }
          }
        }
      });
    }
  });
}
