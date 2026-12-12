import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../theme/sip_theme.dart';
import 'party.dart';
import 'people.dart';
import 'scene_clock.dart';
import 'waves.dart';

/// Deep: a rounded glass tank that fills from the bottom, with marks at 25, 50 and 75%.
class DeepScene extends StatelessWidget {
  const DeepScene({super.key, required this.fraction, required this.people, required this.effect, required this.burstCount, this.party = Party.off});
  final double fraction;
  final People people;
  final WaterEffect effect;
  final int burstCount;

  /// The goal's been met: the pool party is on.
  final Party party;

  static const width = 242.0, height = 256.0;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final dark = t.isDark;
    const shape = BorderRadius.only(
        topLeft: Radius.circular(28), topRight: Radius.circular(28),
        bottomLeft: Radius.circular(54), bottomRight: Radius.circular(54));
    final level = PartyPlacement.deep.levelFor(fraction.clamp(0.0, 1.0), party);
    return Container(
      width: width + 4,
      height: height + 4,
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(
            width: 2, color: dark ? const Color.fromRGBO(126, 206, 236, .34) : const Color.fromRGBO(3, 82, 104, .34)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color.fromRGBO(13, 35, 58, .85), Color.fromRGBO(7, 22, 38, .96)]
              : const [Color.fromRGBO(235, 244, 255, .85), Color.fromRGBO(226, 239, 255, .96)],
        ),
        boxShadow: [
          BoxShadow(
              offset: const Offset(0, 16),
              blurRadius: 36,
              color: dark ? const Color.fromRGBO(2, 10, 20, .55) : const Color.fromRGBO(16, 42, 64, .16)),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: Stack(children: [
          Positioned.fill(
            child: WaterLayers(level: level, style: WaveStyle.deep, people: people, effect: effect, burstCount: burstCount, party: party, partyPlacement: PartyPlacement.deep),
          ),
          if (effect != WaterEffect.still && level * height > 30)
            Positioned.fill(
              child: SceneTimeBuilder(
                  builder: (context, time) =>
                      CustomPaint(painter: _AmbientBubbles(time, level * height, dark ? t.foam : t.waterStops.first))),
            ),
          // Glass highlights.
          Positioned(
            left: 10, top: 18, bottom: 38, width: 14,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.text.withValues(alpha: .16), t.text.withValues(alpha: .03), t.text.withValues(alpha: 0)],
                  stops: const [0, .65, 1],
                ),
              ),
            ),
          ),
          Positioned(
            right: 10, top: 24, bottom: 50, width: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.foam.withValues(alpha: .1), t.foam.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          for (final (pct, line, alpha) in const [(75, 14.0, .5), (50, 20.0, .65), (25, 14.0, .5)])
            Positioned(
              left: 0,
              top: height * (100 - pct) / 100 - 7,
              child: ExcludeSemantics(
                child: Row(children: [
                  Container(width: line, height: 1.5, color: t.muted.withValues(alpha: alpha)),
                  const SizedBox(width: 5),
                  Text('$pct%',
                      style: t.body(10, weight: FontWeight.w600, color: t.text.withValues(alpha: alpha + .05))
                          .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Three slow bubbles drifting up from the bottom of the tank.
class _AmbientBubbles extends CustomPainter {
  _AmbientBubbles(this.t, this.depth, this.colour);
  final double t, depth;
  final Color colour;

  static const _bubbles = [
    // left, bottom, size, seconds, delay, outlined
    (0.26, 16.0, 5.0, 5.2, 0.0, false),
    (0.68, 10.0, 4.0, 6.8, 2.1, false),
    (0.48, 20.0, 6.0, 7.5, 3.8, true),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (left, bottom, d, seconds, delay, outlined) in _bubbles) {
      if (t < delay) continue;
      final u = ((t - delay) / seconds) % 1;
      final eased = u * u; // ease-in
      final rise = (depth - bottom - 6).clamp(0.0, 110.0) * eased;
      final scale = .7 + .4 * eased;
      final opacity = u < .2 ? .45 * u / .2 : u < .85 ? .45 - .15 * (u - .2) / .65 : .3 * (1 - u) / .15;
      final c = Offset(size.width * left + d / 2, size.height - bottom - d / 2 - rise);
      final paint = Paint()..color = colour.withValues(alpha: opacity.clamp(0.0, 1.0));
      if (outlined) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;
      }
      canvas.drawCircle(c, d / 2 * scale, paint);
    }
  }

  @override
  bool shouldRepaint(_AmbientBubbles old) => old.t != t || old.depth != depth || old.colour != colour;
}
