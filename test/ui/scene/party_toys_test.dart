import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/ui/scene/party.dart';
import 'package:sippyphus/ui/scene/party_toys.dart';
import 'package:sippyphus/ui/scene/people.dart';

void main() {
  group('svgPath', () {
    test('absolute lines and close', () {
      expect(svgPath('M0 0 L10 0 L10 10 Z').getBounds(), const Rect.fromLTRB(0, 0, 10, 10));
    });

    test('relative moves and lines, H and V', () {
      expect(svgPath('M2 3 l4 0 l0 5 H1 V2 z').getBounds(), const Rect.fromLTRB(1, 2, 6, 8));
    });

    test('numbers run together as in the mockups', () {
      expect(svgPath('M8 12c4 1 6 4 6.5 8M20 7c-1 3 0 5 3 7').getBounds().right, closeTo(23, 0.01));
      expect(svgPath('M13.5 13.2 l0.9 2.3 l2.3 0.9 l-2.3 0.9').getBounds().right, closeTo(16.7, 0.01));
      expect(svgPath('M1-2L3.5.5').getBounds(), const Rect.fromLTRB(1, -2, 3.5, .5));
    });

    test('quadratic curves, smooth ones (T) and cubics', () {
      final wave = svgPath('M0 7 Q 32.5 14 65 7 T 130 7').getBounds();
      expect(wave.left, 0);
      expect(wave.right, 130);
      expect(wave.top, lessThan(7)); // the T curve mirrors the Q's dip into a crest
      expect(wave.bottom, greaterThan(7));
    });

    test('arcs: a dome over a head', () {
      final dome = svgPath('M10.4 4.2 A2.8 2.8 0 0 1 16 4.2 Z').getBounds();
      expect(dome.left, closeTo(10.4, .01));
      expect(dome.right, closeTo(16, .01));
      expect(dome.top, closeTo(4.2 - 2.8, .05));
    });

    test('rejects what it cannot read', () {
      expect(() => svgPath('M0 0 X 3'), throwsFormatException);
    });
  });

  group('toys', () {
    final someone = partyGuests(generatePeople(seed: 3, swimmers: 1, floaters: 0), seed: 3, kinds: ToyKind.values).single;
    final guests = [
      for (final kind in ToyKind.values)
        PartyGuest(
            wasSwimmer: false, kind: kind, cap: someone.cap, skin: someone.skin, suit: someone.suit, ring: someone.ring,
            mat: someone.mat, toy: someone.toy, hair: someone.hair, phase: 0, speed: 0),
    ];

    for (final outlined in [false, true]) {
      test('every toy paints, outlined: $outlined', () {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        for (final g in guests) {
          final size = toySize(g.kind);
          expect(size.width, greaterThan(0));
          expect(size.height, greaterThan(0));
          paintToy(canvas, g, outlined: outlined);
        }
        paintPartySwimmer(canvas, guests.first, outlined: outlined);
        recorder.endRecording().dispose();
      });
    }

    test('each toy sits in its own box, give or take a stroke', () {
      for (final kind in ToyKind.values) {
        final size = toySize(kind), bounds = toyBounds(kind);
        expect(bounds.left, greaterThanOrEqualTo(-1), reason: '$kind');
        expect(bounds.top, greaterThanOrEqualTo(-1), reason: '$kind');
        expect(bounds.right, lessThanOrEqualTo(size.width + 1), reason: '$kind');
        expect(bounds.bottom, lessThanOrEqualTo(size.height + 1), reason: '$kind');
      }
    });
  });
}
