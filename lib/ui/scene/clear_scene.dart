import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../theme/sip_theme.dart';
import 'party.dart';
import 'people.dart';
import 'waves.dart';

/// Flask: a round glass flask with a neck, filling from the bottom, the
/// percentage on a pill in the middle.
class ClearScene extends StatelessWidget {
  const ClearScene({super.key, required this.fraction, required this.people, required this.effect, required this.burstCount, this.party = Party.off});
  final double fraction;
  final People people;
  final WaterEffect effect;
  final int burstCount;

  /// The goal's been met: the pool party is on.
  final Party party;

  static const outer = 236.0, inner = 224.0;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final dark = t.isDark;
    final met = fraction >= 1;
    final pct = '${(fraction * 100).round()}%';
    final glass = dark ? const Color(0xFF132A3B) : const Color(0xFFFFFFFF);
    return Semantics(
      label: '$pct of today’s goal',
      child: ExcludeSemantics(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Stopper and neck.
          Container(
            width: 68,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? const [Color(0xFF132A3B), Color(0xFF0E191D)]
                    : const [Color(0xFFFFFFFF), Color(0xFFE7F4F9)],
              ),
              boxShadow: [
                BoxShadow(
                    offset: const Offset(0, 3),
                    blurRadius: 8,
                    color: dark ? const Color.fromRGBO(0, 0, 0, .3) : const Color.fromRGBO(10, 34, 51, .10)),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -2),
            child: Container(
              width: 52,
              height: 15,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4), bottom: Radius.circular(2)),
                gradient: LinearGradient(
                  colors: dark
                      ? const [Color(0xFF101A1D), Color(0xFF132A3B), Color(0xFF132A3B), Color(0xFF07171C)]
                      : const [Color(0xFFEAF6FA), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFDCEEF5)],
                  stops: const [0, .36, .64, 1],
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -8),
            child: Container(
              width: outer,
              height: outer,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: glass, width: 6),
                gradient: RadialGradient(
                  center: const Alignment(-.32, -.48),
                  radius: .9,
                  colors: dark
                      ? const [Color(0xFF132A3B), Color(0xFF131B1E), Color(0xFF07191F)]
                      : const [Color(0xFFFFFFFF), Color(0xFFEFF9FD), Color(0xFFDEF2FA)],
                  stops: const [0, .62, 1],
                ),
                boxShadow: [
                  BoxShadow(
                      offset: const Offset(0, 18),
                      blurRadius: met ? 44 : 40,
                      color: dark
                          ? Color.fromRGBO(0, 0, 0, met ? .6 : .43)
                          : Color.fromRGBO(6, 106, 142, met ? .24 : .16)),
                  if (met) BoxShadow(spreadRadius: 4, color: t.foam.withValues(alpha: .45)),
                ],
              ),
              child: ClipOval(
                child: Stack(children: [
                  Positioned.fill(
                    child: WaterLayers(
                      level: PartyPlacement.flask.levelFor(fraction, party),
                      style: WaveStyle.clear,
                      people: people,
                      effect: effect,
                      burstCount: burstCount, party: party, partyPlacement: PartyPlacement.flask,
                      laneStart: .22,
                      laneEnd: .78,
                    ),
                  ),
                  Positioned.fill(child: CustomPaint(painter: _GlassPainter(dark))),
                  // The pill shrinks to fit the flask when the phone's text is large. At the
                  // party it sits smaller at the bottom, so the floats on the water show.
                  Padding(
                    padding: party.on ? const EdgeInsets.fromLTRB(40, 24, 40, 18) : const EdgeInsets.all(24),
                    child: Align(
                    alignment: party.on ? Alignment.bottomCenter : Alignment.center,
                    child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: party.on
                          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
                          : const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: dark ? const Color.fromRGBO(19, 42, 59, .84) : const Color.fromRGBO(255, 255, 255, .84),
                        boxShadow: const [BoxShadow(offset: Offset(0, 6), blurRadius: 20, color: Color.fromRGBO(6, 106, 142, .12))],
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(pct,
                            style: t.display(party.on ? 32 : 46, weight: FontWeight.w800)
                                .copyWith(height: 1, letterSpacing: party.on ? -1 : -1.5, fontFeatures: const [FontFeature.tabularFigures()])),
                        const SizedBox(height: 2),
                        Text("of today's goal", style: t.body(party.on ? 11 : 12, weight: FontWeight.w600, color: t.muted)),
                      ]),
                    ),
                  ),
                  ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The glint on the glass and the level ticks on the right.
class _GlassPainter extends CustomPainter {
  _GlassPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / ClearScene.inner;
    canvas.scale(k);
    final glint = Paint()
      ..color = dark ? const Color.fromRGBO(255, 255, 255, .22) : const Color.fromRGBO(255, 255, 255, .78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
        Path()
          ..moveTo(36, 74)
          ..arcToPoint(const Offset(88, 28), radius: const Radius.circular(86)),
        glint);
    canvas.drawCircle(const Offset(28, 94), 2.8,
        Paint()..color = dark ? const Color.fromRGBO(255, 255, 255, .2) : const Color.fromRGBO(255, 255, 255, .72));
    final tick = dark ? const Color(0xFFE6F3FA) : const Color(0xFF0A2233);
    for (final (y, x0, x1, a, w) in const [(56.0, 201.0, 210.0, .22, 1.5), (112.0, 204.0, 215.0, .26, 1.8), (168.0, 201.0, 210.0, .22, 1.5)]) {
      canvas.drawLine(
          Offset(x0, y),
          Offset(x1, y),
          Paint()
            ..color = tick.withValues(alpha: a)
            ..strokeWidth = w
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.dark != dark;
}
