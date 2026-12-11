import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import 'people.dart' show cssEaseInOut;

/// A strand of party lights across the top of a screen, ported from the mockups.
/// The wire is drawn on a 390-wide design and stretched to the real width.

const _designWidth = 390.0;
const _swags = [(-10.0, 130.0), (130.0, 260.0), (260.0, 400.0)];
const _stops = [0.14, 0.32, 0.5, 0.68, 0.86];
const _top = 1.0, _sag = 30.0;

/// One bulb's glass, inner glow and outer halo.
typedef BulbColour = ({Color bulb, Color glow, Color halo});

const colourfulBulbs = <BulbColour>[
  (bulb: Color(0xFFFFD25E), glow: Color.fromRGBO(255, 205, 90, .85), halo: Color.fromRGBO(255, 190, 70, .20)),
  (bulb: Color(0xFFFF7A66), glow: Color.fromRGBO(255, 120, 100, .8), halo: Color.fromRGBO(255, 100, 80, .18)),
  (bulb: Color(0xFF7EE6D3), glow: Color.fromRGBO(126, 230, 211, .8), halo: Color.fromRGBO(110, 220, 200, .18)),
  (bulb: Color(0xFF8DB5FF), glow: Color.fromRGBO(141, 181, 255, .8), halo: Color.fromRGBO(120, 160, 255, .18)),
  (bulb: Color(0xFFFF9ACB), glow: Color.fromRGBO(255, 154, 203, .8), halo: Color.fromRGBO(255, 140, 190, .18)),
];
const warmBulbs = <BulbColour>[
  (bulb: Color(0xFFFFC94D), glow: Color.fromRGBO(255, 196, 70, .9), halo: Color.fromRGBO(255, 176, 50, .24)),
];

class Bulb {
  const Bulb({required this.x, required this.y, required this.colourIndex, required this.twinkleSeconds, required this.phase});
  final double x, y;
  final int colourIndex;
  final double twinkleSeconds;

  /// Where in its twinkle the bulb starts, 0–1.
  final double phase;
}

double _q(double a, double c, double b, double t) => (1 - t) * (1 - t) * a + 2 * (1 - t) * t * c + t * t * b;

List<Bulb> bulbLayout(double width) {
  final k = width / _designWidth;
  final bulbs = <Bulb>[];
  var i = 0;
  for (final (a, b) in _swags) {
    for (final t in _stops) {
      final seconds = 2.2 + ((i * 7) % 5) * 0.45;
      final delay = ((i * 13) % 17) * 0.23;
      bulbs.add(Bulb(
        x: _q(a, (a + b) / 2, b, t) * k,
        y: _q(_top, _sag, _top, t),
        colourIndex: i,
        twinkleSeconds: seconds,
        phase: (delay / seconds) % 1,
      ));
      i++;
    }
  }
  return bulbs;
}

Path wirePath(double width) {
  final k = width / _designWidth;
  final p = Path()..moveTo(_swags.first.$1 * k, _top);
  for (final (a, b) in _swags) {
    p.quadraticBezierTo((a + b) / 2 * k, _sag, b * k, _top);
  }
  return p;
}

/// The mockups' twinkle: 1 → .55 at 40% → .95 at 52% → .8 at 70% → 1.
double twinkleOpacity(double u) {
  const keys = [(0.0, 1.0), (0.4, 0.55), (0.52, 0.95), (0.7, 0.8), (1.0, 1.0)];
  for (var j = 0; j < keys.length - 1; j++) {
    final (t0, v0) = keys[j];
    final (t1, v1) = keys[j + 1];
    if (u <= t1) return v0 + (v1 - v0) * cssEaseInOut((u - t0) / (t1 - t0));
  }
  return 1;
}

class StringLightsBar extends StatefulWidget {
  const StringLightsBar({super.key, required this.setting, required this.brightness});
  final StringLights setting;
  final Brightness brightness;

  static const height = 24.0;

  @override
  State<StringLightsBar> createState() => _StringLightsBarState();
}

class _StringLightsBarState extends State<StringLightsBar> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((d) => setState(() => _t = d.inMicroseconds / 1e6));
  double _t = 0;

  bool get _lit => widget.brightness == Brightness.dark;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(StringLightsBar old) {
    super.didUpdateWidget(old);
    _sync();
  }

  /// Twinkle only when lit and the phone allows motion.
  void _sync() {
    final move = _lit && widget.setting != StringLights.off && !MediaQuery.disableAnimationsOf(context);
    if (move && !_ticker.isActive) _ticker.start();
    if (!move && _ticker.isActive) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.setting == StringLights.off) return const SizedBox(height: 0, width: double.infinity);
    // Its own layer, so twinkling doesn't repaint the screen below.
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
        height: StringLightsBar.height,
        width: double.infinity,
        child: CustomPaint(
          painter: StringLightsPainter(
            lit: _lit,
            colours: widget.setting == StringLights.warmYellow ? warmBulbs : colourfulBulbs,
            t: _ticker.isActive ? _t : null,
          ),
        ),
      ),
      ),
    );
  }
}

class StringLightsPainter extends CustomPainter {
  StringLightsPainter({required this.lit, required this.colours, this.t});
  final bool lit;
  final List<BulbColour> colours;

  /// Seconds since twinkling began; null means hold still.
  final double? t;

  @override
  void paint(Canvas canvas, Size size) {
    final wire = lit ? const Color(0xFF3E444B) : const Color(0xFF8C939B);
    final socket = lit ? const Color(0xFF2A2F35) : const Color(0xFF737A82);
    final hi = lit ? const Color(0xFFFFFFFF) : const Color.fromRGBO(255, 255, 255, .95);
    canvas.drawPath(
        wirePath(size.width),
        Paint()
          ..color = wire
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round);
    for (final b in bulbLayout(size.width)) {
      final c = colours[b.colourIndex % colours.length];
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(b.x - 2.5, b.y - 1, 5, 4), const Radius.circular(1)), Paint()..color = socket);
      final glass = Rect.fromLTWH(b.x - 3.5, b.y + 2.5, 7, 10);
      final time = t;
      final opacity = lit && time != null ? twinkleOpacity((time / b.twinkleSeconds + b.phase) % 1) : 1.0;
      final colour = lit ? c.bulb : c.bulb.withValues(alpha: 0.4);
      final glow = lit ? c.glow : const Color.fromRGBO(40, 50, 60, .10);
      Color fade(Color x) => x.withValues(alpha: x.a * opacity);
      if (lit) {
        canvas.drawOval(
            glass.inflate(6).shift(const Offset(0, 2)),
            Paint()
              ..color = fade(c.halo)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
      }
      canvas.drawOval(
          glass.inflate(1),
          Paint()
            ..color = fade(glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));
      canvas.drawOval(
          glass,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.16, -0.32),
              radius: 0.6,
              colors: [fade(hi), fade(hi), fade(colour)],
              stops: const [0, 0.16, 1],
            ).createShader(glass));
    }
  }

  @override
  bool shouldRepaint(StringLightsPainter old) =>
      old.lit != lit || old.t != t || !identical(old.colours, colours) || old.colours.length != colours.length;
}
