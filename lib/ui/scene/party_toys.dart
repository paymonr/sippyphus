import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'party.dart';

/// The pool toys everyone rides at the party, ported shape for shape from
/// the Pool party mockup's SVGs, in the mockup's own units.
enum ToyKind {
  doughnut, flamingo, pizza, crocodile, twinLounger, watermelon, boat, unicorn, turtle,
  clamshell, pineapple, starfish, swan, duck, whale, tube, lounger,
}

/// An SVG path's `d`, as the mockups write it: M L H V Q T C A Z, absolute
/// or relative, numbers with or without separators.
Path svgPath(String d) {
  final tokens = RegExp(r'[MmLlHhVvQqTtCcAaZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?').allMatches(d).toList();
  final rest = d.replaceAll(RegExp(r'[MmLlHhVvQqTtCcAaZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?|[\s,]'), '');
  if (rest.isNotEmpty) throw FormatException('Unreadable SVG path', d);
  final path = Path();
  var i = 0, cmd = '';
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  double? qx, qy; // the last quadratic control point, for T
  bool isCommand(int j) => j < tokens.length && RegExp(r'^[A-Za-z]$').hasMatch(tokens[j][0]!);
  double n() {
    if (i >= tokens.length || isCommand(i)) throw FormatException('Missing number in SVG path', d);
    return double.parse(tokens[i++][0]!);
  }

  while (i < tokens.length) {
    if (isCommand(i)) {
      cmd = tokens[i++][0]!;
    } else if (cmd.isEmpty) {
      throw FormatException('SVG path starts without a command', d);
    }
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    var quad = false;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + n();
        y = oy + n();
        path.moveTo(x, y);
        startX = x;
        startY = y;
        cmd = rel ? 'l' : 'L'; // further pairs are lines
      case 'L':
        x = ox + n();
        y = oy + n();
        path.lineTo(x, y);
      case 'H':
        x = ox + n();
        path.lineTo(x, y);
      case 'V':
        y = (rel ? y : 0.0) + n();
        path.lineTo(x, y);
      case 'Q':
        final cx = ox + n(), cy = oy + n();
        x = ox + n();
        y = oy + n();
        path.quadraticBezierTo(cx, cy, x, y);
        (qx, qy, quad) = (cx, cy, true);
      case 'T':
        final cx = qx == null ? x : 2 * x - qx, cy = qy == null ? y : 2 * y - qy;
        x = ox + n();
        y = oy + n();
        path.quadraticBezierTo(cx, cy, x, y);
        (qx, qy, quad) = (cx, cy, true);
      case 'C':
        final x1 = ox + n(), y1 = oy + n(), x2 = ox + n(), y2 = oy + n();
        x = ox + n();
        y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
      case 'A':
        final rx = n(), ry = n(), rotation = n(), large = n() != 0, sweep = n() != 0;
        x = ox + n();
        y = oy + n();
        path.arcToPoint(Offset(x, y),
            radius: Radius.elliptical(rx, ry), rotation: rotation, largeArc: large, clockwise: sweep);
      case 'Z':
        path.close();
        x = startX;
        y = startY;
      default:
        throw FormatException('Unknown SVG path command $cmd', d);
    }
    if (!quad) qx = qy = null;
    if (cmd.toUpperCase() == 'Z' && i < tokens.length && !isCommand(i)) {
      throw FormatException('Numbers after Z in SVG path', d);
    }
  }
  return path;
}

Path _oval(double cx, double cy, double rx, double ry) =>
    Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2));

Path _rect(double x, double y, double w, double h, double r) =>
    Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));

/// SVG's rotate(degrees cx cy).
Path _turn(Path p, double degrees, double cx, double cy) => p.transform((Matrix4.identity()
      ..translateByDouble(cx, cy, 0, 1)
      ..rotateZ(degrees * math.pi / 180)
      ..translateByDouble(-cx, -cy, 0, 1))
    .storage);

/// The guest's own colours, filled in per person, and Pool's dark outline,
/// which the other looks leave off.
enum _Slot { cap, skin, suit, hair, ring, mat, toy, outline }

const _outline = _Slot.outline;

class _Part {
  _Part(this.path, {this.fill, this.stroke, this.width = 1, this.opacity, this.round = false});
  final Path path;

  /// A [Color] or a [_Slot].
  final Object? fill, stroke;
  final double width;
  final double? opacity;
  final bool round;
}

class _Toy {
  _Toy(this.width, this.height, this.parts);
  final double width, height;
  final List<_Part> parts;
}

/// A toy's box in mockup units; it is drawn at the look's toy scale.
Size toySize(ToyKind kind) => Size(_toys[kind]!.width, _toys[kind]!.height);

/// Everything the toy paints, outlines included, measured along each outline
/// (a path's own bounds also take in curves' control points).
Rect toyBounds(ToyKind kind) {
  Rect? all;
  for (final p in _toys[kind]!.parts) {
    for (final m in p.path.computeMetrics()) {
      for (var d = 0.0; d <= m.length; d += .25) {
        final at = m.getTangentForOffset(d)!.position;
        final r = Rect.fromCircle(center: at, radius: p.stroke == null ? 0 : p.width / 2);
        all = all == null ? r : all.expandToInclude(r);
      }
    }
  }
  return all!;
}

Color _ink(Object c, PartyGuest g) => switch (c) {
      final Color colour => colour,
      _Slot.cap => g.cap,
      _Slot.skin => g.skin,
      _Slot.suit => g.suit,
      _Slot.hair => g.hair,
      _Slot.ring => g.ring,
      _Slot.mat => g.mat,
      _Slot.toy => g.toy,
      _Slot.outline => const Color(0xFF0B1B33),
      _ => throw ArgumentError.value(c),
    };

void _paintParts(Canvas canvas, List<_Part> parts, PartyGuest g, bool outlined) {
  for (final p in parts) {
    final alpha = p.opacity ?? 1;
    if (p.fill case final fill?) {
      final c = _ink(fill, g);
      canvas.drawPath(p.path, Paint()..color = c.withValues(alpha: c.a * alpha));
    }
    if (p.stroke case final stroke?) {
      if (stroke == _outline && !outlined) continue;
      final c = _ink(stroke, g);
      canvas.drawPath(
          p.path,
          Paint()
            ..color = c.withValues(alpha: c.a * alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = p.width
            ..strokeCap = p.round ? StrokeCap.round : StrokeCap.butt
            ..strokeJoin = StrokeJoin.round);
    }
  }
}

/// Paints [g]'s toy, with them on it, in the toy's own units from (0, 0).
void paintToy(Canvas canvas, PartyGuest g, {required bool outlined}) =>
    _paintParts(canvas, _toys[g.kind]!.parts, g, outlined);

/// A swimmer just before they leap onto their toy, in a 20 × 14 box.
void paintPartySwimmer(Canvas canvas, PartyGuest g, {required bool outlined}) =>
    _paintParts(canvas, _swimmer, g, outlined);

const partySwimmerSize = Size(20, 14);

final _swimmer = [
  _Part(svgPath('M4 9 L12 7 L16 11'), stroke: _Slot.skin, width: 2, round: true),
  _Part(_oval(13, 4.5, 2.7, 2.7), fill: _Slot.skin, stroke: _outline, width: 1),
  _Part(svgPath('M10.3 4.2 A2.7 2.7 0 0 1 15.7 4.2 Z'), fill: _Slot.cap),
];

// Generated from PoolTodayParty.dc.html's party toys (docs/design/themes).
final Map<ToyKind, _Toy> _toys = {
  ToyKind.tube: _Toy(30.0, 20.0, [
    _Part(_oval(15.0, 14.5, 11.5, 4.8), fill: _Slot.ring, stroke: _outline, width: 1.5),
    _Part(svgPath('M5 13 Q15 9 25 13'), stroke: Color.fromRGBO(255, 255, 255, .75), width: 1.2, round: true),
    _Part(_oval(15.0, 14.0, 5.2, 1.8), fill: Color(0xFF0B1B33), opacity: 0.3),
    _Part(_turn(_rect(11.4, 6.8, 6.0, 7.4, 2.6), -14.0, 14.0, 10.0), fill: _Slot.suit, stroke: _outline, width: 1.2),
    _Part(_oval(13.2, 4.8, 2.8, 2.8), fill: _Slot.skin, stroke: _outline, width: 1.2),
    _Part(svgPath('M10.4 4.2 A2.8 2.8 0 0 1 16 4.2 Z'), fill: _Slot.hair),
  ]),
  ToyKind.lounger: _Toy(40.0, 14.0, [
    _Part(_rect(2.0, 7.5, 34.0, 4.8, 2.4), fill: _Slot.mat, stroke: _outline, width: 1.5),
    _Part(_rect(29.5, 5.8, 6.5, 3.0, 1.5), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.1),
    _Part(_rect(12.0, 4.8, 18.0, 3.2, 1.6), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(32.6, 4.4, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M30 4 A2.6 2.6 0 0 1 35.2 4 Z'), fill: _Slot.hair),
  ]),
  ToyKind.duck: _Toy(34.0, 23.0, [
    _Part(svgPath('M6 16.5 Q6 10.5 15.5 11.5 Q24 11.5 26 15.5 Q27 19.5 15.5 19.5 Q6 19.5 6 16.5 Z'), fill: _Slot.toy, stroke: _outline, width: 1.5),
    _Part(svgPath('M4 13.5 L8 14.5 L6 16.5 Z'), fill: _Slot.toy, stroke: _outline, width: 1.2),
    _Part(_oval(24.5, 9.8, 4.3, 4.3), fill: _Slot.toy, stroke: _outline, width: 1.5),
    _Part(svgPath('M28.4 9 L32.2 10.2 L28.4 11.6 Z'), fill: Color(0xFFFF8A00), stroke: _outline, width: 1.1),
    _Part(_oval(25.8, 8.8, 0.9, 0.9), fill: Color(0xFF0B1B33)),
    _Part(_rect(12.5, 7.8, 5.4, 6.0, 2.2), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(15.2, 5.4, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M12.6 4.8 A2.6 2.6 0 0 1 17.8 4.8 Z'), fill: _Slot.hair),
  ]),
  ToyKind.whale: _Toy(36.0, 22.0, [
    _Part(svgPath('M7 15.5 C7 9.5 14 8.5 23 9.5 C28 10 30 13 30 15.5 C30 18.5 24 19.5 17 19.5 C10 19.5 7 18 7 15.5 Z'), fill: _Slot.toy, stroke: _outline, width: 1.5),
    _Part(svgPath('M8 14.5 L2.5 11 L4.5 15.5 L2 18.5 L8 16.5 Z'), fill: _Slot.toy, stroke: _outline, width: 1.3),
    _Part(_oval(25.5, 13.5, 1.0, 1.0), fill: Color(0xFF0B1B33)),
    _Part(svgPath('M24 8.5 Q23.5 5.5 21.5 5.2 M24.8 8.5 Q25.8 5.5 27.6 5.6'), stroke: Color(0xFFFFFFFF), width: 1.4, round: true),
    _Part(_rect(13.5, 6.4, 5.4, 5.8, 2.2), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(16.2, 4.4, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M13.6 3.8 A2.6 2.6 0 0 1 18.8 3.8 Z'), fill: _Slot.hair),
  ]),
  ToyKind.doughnut: _Toy(30.0, 20.0, [
    _Part(_oval(15.0, 14.2, 12.0, 4.8), fill: Color(0xFFF2BE7E), stroke: _outline, width: 1.4),
    _Part(svgPath('M4.2 13.5 C5 10 10 9.4 15 9.4 C20 9.4 25 10 25.8 13.5 C24 14.8 21.5 13.8 19.5 14.8 C17.5 15.6 12.5 15.6 10.5 14.8 C8.5 13.8 6 14.8 4.2 13.5 Z'), fill: Color(0xFFFF7AB6), stroke: _outline, width: 0.9),
    _Part(_oval(15.0, 13.2, 5.2, 1.9), fill: Color(0xFF0B1B33), opacity: 0.32),
    _Part(svgPath('M7.5 12 L9.2 11.4 M10.5 15 L12.2 14.6 M19 15 L20.8 14.4 M22 12.2 L23.6 12.8'), stroke: Color(0xFFFFD23F), width: 1.3, round: true),
    _Part(svgPath('M8.5 13.8 L10 13.3 M20.6 11.4 L22.2 11'), stroke: Color(0xFF14B8A6), width: 1.3, round: true),
    _Part(svgPath('M12.2 10.5 L13.8 10.3 M17.5 10.8 L19 10.4'), stroke: Color(0xFFFFFFFF), width: 1.2, round: true),
    _Part(_rect(12.2, 6.8, 5.6, 6.8, 2.4), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(15.0, 4.8, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M12.4 4.2 A2.6 2.6 0 0 1 17.6 4.2 Z'), fill: _Slot.hair),
  ]),
  ToyKind.flamingo: _Toy(34.0, 26.0, [
    _Part(svgPath('M4.5 18.5 L1.5 15.2 L7 16.5 Z'), fill: Color(0xFFFF6B9D), stroke: _outline, width: 1.3),
    _Part(_oval(14.0, 19.5, 10.0, 4.7), fill: Color(0xFFFF6B9D), stroke: _outline, width: 1.5),
    _Part(svgPath('M9 18.4 Q14 16.2 19 18.8'), stroke: Color.fromRGBO(255, 255, 255, .75), width: 1.2, round: true),
    _Part(svgPath('M22.2 18.5 C24.8 14.8 22 9 25 6.4 C26.4 5.2 28.2 5.6 28.6 7'), stroke: _outline, width: 5.2, round: true),
    _Part(svgPath('M22.2 18.5 C24.8 14.8 22 9 25 6.4 C26.4 5.2 28.2 5.6 28.6 7'), stroke: Color(0xFFFF6B9D), width: 2.8, round: true),
    _Part(_oval(27.4, 6.8, 2.6, 2.6), fill: Color(0xFFFF6B9D), stroke: _outline, width: 1.3),
    _Part(svgPath('M29.6 6.8 Q32.6 7 32.2 10.2 L30 9.1 Z'), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.0),
    _Part(svgPath('M31.2 8.2 Q32.6 8.6 32.2 10.4 L30.6 9.5 Z'), fill: Color(0xFF0B1B33)),
    _Part(_oval(27.9, 6.2, 0.8, 0.8), fill: Color(0xFF0B1B33)),
    _Part(_rect(11.2, 10.2, 5.4, 6.2, 2.3), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(13.9, 8.0, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M11.3 7.4 A2.6 2.6 0 0 1 16.5 7.4 Z'), fill: _Slot.hair),
  ]),
  ToyKind.swan: _Toy(34.0, 25.0, [
    _Part(svgPath('M5.5 18 L2 13 L8.5 15.5 Z'), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.3),
    _Part(svgPath('M5 19 Q5 13.5 14 14.5 Q22 14.5 24 18.5 Q25 22.5 14.5 22.5 Q5 22.5 5 19 Z'), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.5),
    _Part(svgPath('M8.5 18.5 Q14 15.6 19.5 18.5'), stroke: Color(0xFF82AEFA), width: 1.2, round: true),
    _Part(svgPath('M22 17.5 C24.5 13.5 22.5 8 25.5 6 C27 5 28.5 5.5 28.8 7'), stroke: _outline, width: 5.2, round: true),
    _Part(svgPath('M22 17.5 C24.5 13.5 22.5 8 25.5 6 C27 5 28.5 5.5 28.8 7'), stroke: Color(0xFFFFFFFF), width: 2.9, round: true),
    _Part(_oval(27.4, 6.8, 2.5, 2.5), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.3),
    _Part(svgPath('M29.6 6.6 L33 7.8 L29.6 8.8 Z'), fill: Color(0xFFFF8A00), stroke: _outline, width: 1.0),
    _Part(_oval(29.5, 7.2, 0.8, 0.8), fill: Color(0xFF0B1B33)),
    _Part(_oval(27.8, 6.2, 0.8, 0.8), fill: Color(0xFF0B1B33)),
    _Part(_rect(11.2, 9.8, 5.4, 6.2, 2.3), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(13.9, 7.6, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M11.3 7 A2.6 2.6 0 0 1 16.5 7 Z'), fill: _Slot.hair),
  ]),
  ToyKind.watermelon: _Toy(36.0, 19.0, [
    _Part(svgPath('M2 13.5 Q18 20.5 34 13.5 L32 10.5 Q18 16.5 4 10.5 Z'), fill: Color(0xFF22C55E), stroke: _outline, width: 1.4),
    _Part(svgPath('M4.2 11.2 Q18 17 31.8 11.2'), stroke: Color(0xFFFFFFFF), width: 1.6, round: true),
    _Part(svgPath('M4.5 10.6 L18 5.5 L31.5 10.6 Q18 16 4.5 10.6 Z'), fill: Color(0xFFFF5A5F), stroke: _outline, width: 1.3),
    _Part(_oval(11.5, 10.8, 1.0, 1.0), fill: Color(0xFF0B1B33)),
    _Part(_oval(16.5, 9.5, 1.0, 1.0), fill: Color(0xFF0B1B33)),
    _Part(_oval(21.5, 9.8, 1.0, 1.0), fill: Color(0xFF0B1B33)),
    _Part(_oval(25.5, 10.8, 1.0, 1.0), fill: Color(0xFF0B1B33)),
    _Part(svgPath('M15.5 9.8 L9 10.6'), stroke: _Slot.skin, width: 1.8, round: true),
    _Part(_rect(15.0, 5.5, 5.4, 5.8, 2.2), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(17.7, 3.6, 2.5, 2.5), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M15.2 3.1 A2.5 2.5 0 0 1 20.2 3.1 Z'), fill: _Slot.hair),
  ]),
  ToyKind.pizza: _Toy(38.0, 18.0, [
    _Part(svgPath('M3 12.5 L31.5 8.2 L30.5 15.8 Z'), fill: Color(0xFFFFD23F), stroke: _outline, width: 1.4),
    _Part(_turn(_rect(30.0, 7.5, 5.5, 8.5, 2.6), 10.0, 32.5, 11.5), fill: Color(0xFFFF8A00), stroke: _outline, width: 1.4),
    _Part(_oval(12.0, 12.2, 1.6, 1.6), fill: Color(0xFFFF5A5F), stroke: _outline, width: 0.8),
    _Part(_oval(19.5, 11.2, 1.7, 1.7), fill: Color(0xFFFF5A5F), stroke: _outline, width: 0.8),
    _Part(_oval(25.5, 12.8, 1.6, 1.6), fill: Color(0xFFFF5A5F), stroke: _outline, width: 0.8),
    _Part(svgPath('M16.5 8.2 L9.5 9.6'), stroke: _Slot.skin, width: 1.8, round: true),
    _Part(_rect(16.0, 6.2, 11.0, 3.2, 1.6), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(28.8, 5.8, 2.5, 2.5), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M26.3 5.3 A2.5 2.5 0 0 1 31.3 5.3 Z'), fill: _Slot.hair),
  ]),
  ToyKind.turtle: _Toy(34.0, 21.0, [
    _Part(_oval(9.0, 17.5, 4.2, 1.8), fill: Color(0xFF4ADE80), stroke: _outline, width: 1.2),
    _Part(_oval(22.0, 17.5, 4.2, 1.8), fill: Color(0xFF4ADE80), stroke: _outline, width: 1.2),
    _Part(svgPath('M24.5 14.5 Q29 12.5 30.5 13.5 C32 14.5 31.5 16.8 29 17 L24.5 16.5 Z'), fill: Color(0xFF4ADE80), stroke: _outline, width: 1.3),
    _Part(svgPath('M6 16.5 C6 10 11 8.5 16 8.5 C21 8.5 25.5 10.5 25.5 16.5 Z'), fill: Color(0xFF22C55E), stroke: _outline, width: 1.5),
    _Part(svgPath('M11 11 L16 10 L21 11 M16 10 L16 16 M10.5 14 L21.5 14'), stroke: Color(0xFF0B1B33), width: 1.0, round: true),
    _Part(_oval(29.5, 14.4, 0.9, 0.9), fill: Color(0xFF0B1B33)),
    _Part(_rect(13.0, 5.6, 5.2, 5.8, 2.2), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(15.6, 3.6, 2.5, 2.5), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M13.1 3.1 A2.5 2.5 0 0 1 18.1 3.1 Z'), fill: _Slot.hair),
  ]),
  ToyKind.crocodile: _Toy(40.0, 19.0, [
    _Part(svgPath('M2 15.5 L7 12.5 L24 12 C26.5 12 28 10.5 30.5 11.5 L38 13 C39 13.4 39 15.2 37.5 15.5 L31 16 L8 16.5 Z'), fill: Color(0xFF22C55E), stroke: _outline, width: 1.4),
    _Part(svgPath('M8 15.5 H36'), stroke: Color(0xFFBBF7D0), width: 1.3, round: true),
    _Part(svgPath('M8 12.5 L10 10.2 L12 12.3 L14.5 10.1 L16.5 12.2 L19 10.2 L21 12.2'), stroke: Color(0xFF0B1B33), width: 1.4, round: true),
    _Part(_oval(29.5, 11.2, 1.9, 1.9), fill: Color(0xFF22C55E), stroke: _outline, width: 1.2),
    _Part(_oval(29.8, 11.0, 0.9, 0.9), fill: Color(0xFF0B1B33)),
    _Part(_oval(36.5, 13.5, 0.7, 0.7), fill: Color(0xFF0B1B33)),
    _Part(svgPath('M31.5 15.2 L33 14.2 L34.5 15.2 L36 14.2'), stroke: Color(0xFFFFFFFF), width: 1.0),
    _Part(_rect(14.5, 6.2, 5.4, 6.2, 2.2), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(17.2, 4.2, 2.5, 2.5), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M14.7 3.7 A2.5 2.5 0 0 1 19.7 3.7 Z'), fill: _Slot.hair),
  ]),
  ToyKind.pineapple: _Toy(38.0, 18.0, [
    _Part(svgPath('M9 11 L2 7.5 L7 11.5 L1.5 12 L7.5 13 L3 16 L10 13.5 Z'), fill: Color(0xFF22C55E), stroke: _outline, width: 1.2),
    _Part(_oval(22.5, 12.2, 13.5, 4.6), fill: Color(0xFFFFD23F), stroke: _outline, width: 1.4),
    _Part(svgPath('M14 9 L19 15 M19 8.5 L24 15.5 M24 8.5 L29 15 M14 15 L19 9 M19 15.5 L24 8.5 M24 15 L29 9'), stroke: Color(0xFF0B1B33), width: 0.85, opacity: 0.45),
    _Part(svgPath('M15.5 8 L9.5 9.2'), stroke: _Slot.skin, width: 1.8, round: true),
    _Part(_rect(15.0, 6.2, 11.5, 3.2, 1.6), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(28.8, 5.8, 2.5, 2.5), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M26.3 5.3 A2.5 2.5 0 0 1 31.3 5.3 Z'), fill: _Slot.hair),
  ]),
  ToyKind.starfish: _Toy(34.0, 20.0, [
    _Part(svgPath('M17 8.5 L21.5 11.5 L31 11.8 L24 14.8 L26.5 18.5 L17 16 L7.5 18.5 L10 14.8 L3 11.8 L12.5 11.5 Z'), fill: Color(0xFFFF8A00), stroke: _outline, width: 1.4),
    _Part(_oval(17.0, 10.5, 1.0, 1.0), fill: Color(0xFFFFD23F)),
    _Part(_oval(24.5, 12.8, 1.0, 1.0), fill: Color(0xFFFFD23F)),
    _Part(_oval(9.5, 12.8, 1.0, 1.0), fill: Color(0xFFFFD23F)),
    _Part(_oval(22.0, 16.2, 1.0, 1.0), fill: Color(0xFFFFD23F)),
    _Part(_oval(12.0, 16.2, 1.0, 1.0), fill: Color(0xFFFFD23F)),
    _Part(_rect(14.3, 6.8, 5.4, 6.4, 2.3), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(17.0, 4.6, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M14.4 4 A2.6 2.6 0 0 1 19.6 4 Z'), fill: _Slot.hair),
  ]),
  ToyKind.clamshell: _Toy(32.0, 23.0, [
    _Part(svgPath('M6 15.5 C5 8 10 4 16 4 C22 4 27 8 26 15.5 Z'), fill: Color(0xFFFF9ACB), stroke: _outline, width: 1.4),
    _Part(svgPath('M16 15.5 L10 6.5 M16 15.5 L16 4.5 M16 15.5 L22 6.5'), stroke: Color(0xFFFFFFFF), width: 1.2, round: true),
    _Part(_oval(16.0, 17.0, 12.0, 4.2), fill: Color(0xFFFF5A8A), stroke: _outline, width: 1.4),
    _Part(_oval(24.5, 15.2, 1.7, 1.7), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.0),
    _Part(_rect(13.2, 10.2, 5.6, 6.4, 2.4), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(16.0, 8.0, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M13.4 7.4 A2.6 2.6 0 0 1 18.6 7.4 Z'), fill: _Slot.hair),
  ]),
  ToyKind.unicorn: _Toy(36.0, 26.0, [
    _Part(svgPath('M5 18.5 Q1.5 16 2.5 19.5 Q1 21 5 21 Z'), fill: Color(0xFFA78BFA), stroke: _outline, width: 1.2),
    _Part(_oval(15.0, 19.5, 10.5, 4.8), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.5),
    _Part(svgPath('M22.5 18.5 L24.5 9.5 Q25.5 7 28 8 L31.5 9.8 Q32.5 11 31 12.2 L27.5 12.5 L26 19 Z'), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.4),
    _Part(svgPath('M23.6 10.4 L21 11.4'), stroke: Color(0xFFFF5A5F), width: 2.1, round: true),
    _Part(svgPath('M23.1 12.5 L20.6 13.5'), stroke: Color(0xFFFFD23F), width: 2.1, round: true),
    _Part(svgPath('M22.6 14.6 L20.3 15.6'), stroke: Color(0xFF14B8A6), width: 2.1, round: true),
    _Part(svgPath('M27.2 7.6 L30.8 3.2 L29 8.5 Z'), fill: Color(0xFFFFD23F), stroke: _outline, width: 1.1),
    _Part(_oval(28.0, 10.0, 0.9, 0.9), fill: Color(0xFF0B1B33)),
    _Part(_rect(11.5, 10.5, 5.4, 6.2, 2.3), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(14.2, 8.2, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M11.6 7.6 A2.6 2.6 0 0 1 16.8 7.6 Z'), fill: _Slot.hair),
  ]),
  ToyKind.boat: _Toy(36.0, 20.0, [
    _Part(svgPath('M3 13 C3 10.5 7 10 18 10 C29 10 33 10.5 33 13 C33 16.5 28 18 18 18 C8 18 3 16.5 3 13 Z'), fill: Color(0xFFFF5A5F), stroke: _outline, width: 1.5),
    _Part(_oval(18.0, 11.8, 9.5, 2.2), fill: Color(0xFF0B1B33), opacity: 0.35),
    _Part(svgPath('M5 14.2 Q18 16 31 14.2'), stroke: Color(0xFFFFD23F), width: 2.0, round: true),
    _Part(_rect(13.5, 6.2, 5.6, 6.0, 2.3), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(16.3, 4.2, 2.6, 2.6), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M13.7 3.6 A2.6 2.6 0 0 1 18.9 3.6 Z'), fill: _Slot.hair),
    _Part(svgPath('M15 11.4 L27 16.8'), stroke: Color(0xFFFFFFFF), width: 1.5, round: true),
    _Part(_turn(_oval(28.2, 17.3, 2.4, 1.1), 22.0, 28.2, 17.3), fill: Color(0xFFFFD23F), stroke: _outline, width: 1.0),
  ]),
  ToyKind.twinLounger: _Toy(44.0, 17.0, [
    _Part(_rect(2.0, 9.0, 40.0, 5.6, 2.8), fill: Color(0xFF14B8A6), stroke: _outline, width: 1.5),
    _Part(svgPath('M5 11.8 H39'), stroke: Color.fromRGBO(255, 255, 255, .7), width: 1.1, round: true),
    _Part(_rect(33.5, 6.6, 6.5, 3.2, 1.5), fill: Color(0xFFFFFFFF), stroke: _outline, width: 1.1),
    _Part(_rect(31.0, 8.4, 6.5, 3.0, 1.5), fill: Color(0xFFE9F1FF), stroke: _outline, width: 1.1),
    _Part(_oval(9.5, 9.2, 1.9, 1.9), fill: Color(0xFF0B1B33)),
    _Part(_rect(8.5, 6.6, 2.2, 2.8, 0.5), fill: Color(0xFFFFD23F), stroke: _outline, width: 0.7),
    _Part(_oval(15.5, 9.2, 1.9, 1.9), fill: Color(0xFF0B1B33)),
    _Part(_rect(14.5, 6.6, 2.2, 2.8, 0.5), fill: Color(0xFFFF5A5F), stroke: _outline, width: 0.7),
    _Part(svgPath('M18.5 8.2 L12 8.8'), stroke: _Slot.skin, width: 1.7, round: true),
    _Part(_rect(18.0, 6.4, 13.0, 3.2, 1.6), fill: _Slot.suit, stroke: _outline, width: 1.1),
    _Part(_oval(34.0, 5.8, 2.5, 2.5), fill: _Slot.skin, stroke: _outline, width: 1.1),
    _Part(svgPath('M31.5 5.3 A2.5 2.5 0 0 1 36.5 5.3 Z'), fill: _Slot.hair),
  ]),
};
