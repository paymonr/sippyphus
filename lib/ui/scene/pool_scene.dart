import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../../domain/marks.dart';
import '../../domain/units.dart';
import '../theme/sip_theme.dart';
import 'party.dart';
import 'people.dart';
import 'scene_clock.dart';
import 'wave_pool.dart';
import 'waves.dart';

/// Pool: the whole screen is a tiled pool that fills from the bottom. Marks on
/// the left follow the goal and unit; a float with the percentage bobs at the surface.
/// It fills whatever space it is given; Today puts its cards on top.
class PoolScene extends StatelessWidget {
  const PoolScene({super.key, required this.fraction, required this.goalMl, required this.unit,
      required this.people, required this.effect, required this.burstCount, this.party = Party.off});
  final double fraction;
  final int goalMl;
  final VolumeUnit unit;
  final People people;
  final WaterEffect effect;
  final int burstCount;

  /// The goal's been met: the pool party is on.
  final Party party;

  /// The water never drops below [base] px or rises above [headroom] px from the top.
  static const base = 72.0, headroom = 80.0;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final dark = t.isDark;
    final level = PartyPlacement.pool.levelFor(fraction.clamp(0.0, 1.0), party);
    final still = effect == WaterEffect.still;
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      double surfaceFor(double l) => WavesPainter.surfaceHeight(h, l, base: base, headroom: headroom);
      final markColour = (dark ? const Color(0xFF7FA6BC) : const Color(0xFF5D8AA0)).withValues(alpha: .75);
      final pool = WaveStyle.pool.wavePool(box.maxWidth, burstCount);
      // The float's middle, for riding the wave pool.
      final floatX = box.maxWidth - 26 - _Float.width / 2;
      return ClipRect(
        child: WavePoolPlayer(
          burstCount: burstCount,
          effect: effect,
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _TilesPainter(dark))),
            for (final ml in poolMarksMl(goalMl, unit))
              Positioned(
                left: 8,
                bottom: surfaceFor(ml / goalMl),
                child: ExcludeSemantics(
                  child: Text(markLabel(ml, unit),
                      style: t.body(10, weight: FontWeight.w700, color: markColour)
                          .copyWith(letterSpacing: .4, fontFeatures: const [FontFeature.tabularFigures()])),
                ),
              ),
            Positioned.fill(
              child: WaterLayers(
                level: level,
                base: base,
                headroom: headroom,
                style: WaveStyle.pool,
                people: people,
                effect: effect,
                burstCount: burstCount,
                party: party,
                partyPlacement: PartyPlacement.pool,
                laneStart: .06,
                laneEnd: .94,
              ),
            ),
            GlidingLevel(level: level, effect: effect, builder: (context, shown) => Positioned(
              right: 26,
              bottom: surfaceFor(shown) - 15,
              child: WaveTimeBuilder(builder: (context, wt) {
                final ride = pool.playing(wt);
                return Transform(
                  key: const ValueKey('pool-float-ride'),
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.translationValues(0, ride ? -pool.heightAt(floatX, wt!) : 0, 0)
                    ..rotateZ(ride ? pool.tiltAt(floatX, wt!) : 0),
                  child: SceneTimeBuilder(builder: (context, time) {
                    final wave = still ? 0.0 : (1 - math.cos(time / 3.2 * 2 * math.pi)) / 2;
                    return Transform.translate(
                      offset: Offset(0, -5 * wave),
                      child: Transform.rotate(angle: (-2.5 + 5 * wave) * math.pi / 180, child: _Float(fraction: fraction)),
                    );
                  }),
                );
              }),
            )),
          ]),
        ),
      );
    });
  }
}

class _Float extends StatelessWidget {
  const _Float({required this.fraction});
  final double fraction;

  /// About how wide it is with a two-digit percentage.
  static const width = 60.0;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return ExcludeSemantics(
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: t.text, width: 2),
          color: t.card,
          boxShadow: [BoxShadow(offset: const Offset(0, 3), color: t.text.withValues(alpha: .35))],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            colors: [t.highlight, t.highlight, t.highlight.withValues(alpha: 0), t.highlight.withValues(alpha: 0), t.highlight, t.highlight],
            stops: const [0, .08, .08, .92, .92, 1],
          ),
        ),
        child: Text('${(fraction * 100).round()}%',
            style: t.display(14, weight: FontWeight.w800).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
      ),
    );
  }
}

class _TilesPainter extends CustomPainter {
  _TilesPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = dark ? const Color(0xFF14343E) : const Color(0xFFC2E1EC);
    for (var y = 0.0; y < size.height; y += 30) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
    for (var x = 0.0; x < size.width; x += 30) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), line);
    }
  }

  @override
  bool shouldRepaint(_TilesPainter old) => old.dark != dark;
}

